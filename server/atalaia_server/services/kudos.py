# SPDX-FileCopyrightText: 2026 The Atalaia contributors
# SPDX-License-Identifier: AGPL-3.0-or-later
"""Kudos between accounts that played the same recorded game (increment 12 of RFC 0000; PRF-27, KUD-*).

**Rules** (RFC section 7):

- a kudos goes from one account to another that **played the same game**: both hold a player id the game's events name
  (``player``, ``owner`` or ``holder``, the rule that matches an uploaded session to its game);
- only once the game has **ended**, and only **within 7 days after it** (``KUDOS_WINDOW_DAYS``): 410
  ``kudos_window_closed`` after that;
- **once per giver, receiver and game** (409 ``kudos_given``; the table's unique key decides a race);
- **no text**, nothing to moderate; shown to the receiver with the giver's call sign;
- the giver needs a call sign and kudos switched on for giving; the receiver needs a call sign and kudos switched on for
  receiving; the field may switch kudos off (``field_profile_settings.kudos_enabled``, 404 ``kudos_disabled``).

**Privacy of players without an account.** The candidates list names accounts only, never a player id, and only the
accounts that show a call sign and accept kudos. A player id nobody claimed, an account without a call sign and one
that turned kudos off are indistinguishable from "did not play": the one answer is 403 ``not_in_game``, so the server
never reveals that a player id belongs to an account (RFC section 7).

Kudos are kept 365 days (``personal_data.purge``) and go with either account at erasure. Self-reported entries are not
read here.
"""

from __future__ import annotations

import uuid
from datetime import datetime, timedelta, timezone
from typing import Any, Optional

from sqlalchemy import and_, delete, exists, func, or_, select, update
from sqlalchemy.dialects.postgresql import insert
from sqlalchemy.ext.asyncio import AsyncSession

from ..kudos_models import KUDOS_WINDOW_DAYS, Kudos
from ..models import FieldPlayerId, Game, GameEvent
from ..profile_models import FieldProfileSettings, PlayerProfile
from ..stats_models import PlayerAchievement
from . import notifications

WINDOW = timedelta(days=KUDOS_WINDOW_DAYS)


class KudosError(Exception):
    """A refusal with its HTTP status and code."""

    def __init__(self, status: int, code: str) -> None:
        super().__init__(code)
        self.status, self.code = status, code


def _iso(value: Optional[datetime]) -> Optional[str]:
    return value.isoformat() if value else None


def played_by(game: Game) -> Any:
    """``SELECT user_id`` of the accounts that played ``game`` (a player id named by one of its events)."""
    named = exists().where(GameEvent.game == game.id, or_(
        GameEvent.data["player"].astext == FieldPlayerId.player_id,
        GameEvent.data["owner"].astext == FieldPlayerId.player_id,
        GameEvent.data["holder"].astext == FieldPlayerId.player_id))
    return select(FieldPlayerId.user_id).where(FieldPlayerId.field_id == game.field_id, named)


def game_over_at(game: Game) -> datetime:
    return game.ended_at or game.updated_at or game.controller_created_at


def window_end(game: Game) -> Optional[datetime]:
    return game_over_at(game) + WINDOW if game.state == "ended" else None


async def _enabled(db: AsyncSession, field_id: uuid.UUID) -> bool:
    flag = await db.scalar(select(FieldProfileSettings.kudos_enabled).where(FieldProfileSettings.field_id == field_id))
    return True if flag is None else bool(flag)


async def _game_for(db: AsyncSession, game_id: uuid.UUID, user_id: uuid.UUID) -> Game:
    """The game, only for an account that played it: an unknown game and one the caller did not play are the same
    403, so the call cannot be used to probe for games."""
    game = await db.get(Game, game_id)
    if game is None or user_id not in set(await db.scalars(played_by(game))):
        raise KudosError(403, "not_in_game")
    if not await _enabled(db, game.field_id):
        raise KudosError(404, "kudos_disabled")
    return game


async def candidates_json(db: AsyncSession, game_id: uuid.UUID, user_id: uuid.UUID) -> dict[str, Any]:
    """The accounts the caller may give kudos for this game: they played it, show a call sign and accept kudos."""
    game = await _game_for(db, game_id, user_id)
    me = await db.get(PlayerProfile, user_id)
    can_give = me is not None and me.kudos_give and me.call_sign is not None
    ends = window_end(game)
    open_ = ends is not None and datetime.now(timezone.utc) <= ends
    given = set(await db.scalars(select(Kudos.receiver).where(Kudos.giver == user_id, Kudos.game == game.id)))
    rows = (await db.execute(
        select(PlayerProfile.user_id, PlayerProfile.call_sign).where(
            PlayerProfile.user_id.in_(played_by(game)), PlayerProfile.user_id != user_id,
            PlayerProfile.call_sign.is_not(None), PlayerProfile.kudos_receive.is_(True))
        .order_by(PlayerProfile.call_sign_key))).all()
    return {"game": str(game.id), "open": open_, "window_ends_at": _iso(ends), "can_give": bool(can_give),
            "candidates": [{"user_id": str(uid), "call_sign": cs, "given": uid in given} for uid, cs in rows]}


async def give(db: AsyncSession, game_id: uuid.UUID, giver: uuid.UUID, receiver: uuid.UUID) -> dict[str, Any]:
    game = await _game_for(db, game_id, giver)
    me = await db.get(PlayerProfile, giver)
    if me is None or me.call_sign is None:
        raise KudosError(403, "call_sign_required")
    if not me.kudos_give:
        raise KudosError(403, "kudos_give_off")
    if receiver == giver:
        raise KudosError(422, "kudos_self")
    target = await db.get(PlayerProfile, receiver)
    if (target is None or target.call_sign is None or not target.kudos_receive
            or receiver not in set(await db.scalars(played_by(game)))):
        raise KudosError(403, "not_in_game")  # the same answer as for a player who is no account or did not play
    ends = window_end(game)
    if ends is None:
        raise KudosError(409, "game_not_ended")
    if datetime.now(timezone.utc) > ends:
        raise KudosError(410, "kudos_window_closed")
    stmt = insert(Kudos).values(giver=giver, receiver=receiver, game=game.id, game_radio_id=game.game_id)
    row = (await db.execute(stmt.on_conflict_do_nothing(constraint="uq_kudos_giver_receiver_game")
                            .returning(Kudos.id, Kudos.created_at))).first()
    if row is None:
        raise KudosError(409, "kudos_given")
    notifications.notify(db, receiver, "kudos_received", {"kudos": str(row[0]), "game": str(game.id)})
    await _first_kudos(db, receiver, game.id)
    await db.flush()
    return {"id": str(row[0]), "receiver": str(receiver), "call_sign": target.call_sign, "created_at": _iso(row[1])}


async def _first_kudos(db: AsyncSession, user_id: uuid.UUID, game_id: uuid.UUID) -> None:
    got = (await db.execute(insert(PlayerAchievement).values(
        user_id=user_id, achievement_id="first_kudos", game=game_id)
        .on_conflict_do_nothing(index_elements=["user_id", "achievement_id"]).returning(PlayerAchievement.user_id))).first()
    if got is not None:
        notifications.notify(db, user_id, "achievement_earned", {"achievement_id": "first_kudos", "game": str(game_id)})


async def _game_card(db: AsyncSession, game_id: Optional[uuid.UUID]) -> Optional[dict[str, str]]:
    if game_id is None:
        return None
    name = await db.scalar(select(Game.name).where(Game.id == game_id))
    return {"id": str(game_id), "name": name} if name is not None else None


async def mine_json(db: AsyncSession, user_id: uuid.UUID) -> dict[str, Any]:
    """The kudos the account received and gave, with the other side's *current* call sign (None when they have none)."""
    received, given = [], []
    rec = (await db.execute(select(Kudos, PlayerProfile.call_sign).outerjoin(PlayerProfile, PlayerProfile.user_id == Kudos.giver)
                            .where(Kudos.receiver == user_id).order_by(Kudos.created_at.desc()))).all()
    for k, cs in rec:
        received.append({"id": str(k.id), "from_call_sign": cs, "game": await _game_card(db, k.game),
                         "created_at": _iso(k.created_at), "seen": k.seen_at is not None})
    giv = (await db.execute(select(Kudos, PlayerProfile.call_sign).outerjoin(PlayerProfile, PlayerProfile.user_id == Kudos.receiver)
                            .where(Kudos.giver == user_id).order_by(Kudos.created_at.desc()))).all()
    for k, cs in giv:
        given.append({"id": str(k.id), "to_call_sign": cs, "game": await _game_card(db, k.game),
                      "created_at": _iso(k.created_at)})
    return {"received": received, "given": given}


async def export_json(db: AsyncSession, user_id: uuid.UUID) -> dict[str, Any]:
    """What the personal-data access and export give: both directions, with call signs, and the inbox."""
    from ..kudos_models import Notification  # noqa: PLC0415

    notes = [{"id": str(n.id), "kind": n.kind, "payload": n.payload, "created_at": _iso(n.created_at),
              "read_at": _iso(n.read_at)}
             for n in await db.scalars(select(Notification).where(Notification.user_id == user_id)
                                       .order_by(Notification.created_at, Notification.id))]
    return {"kudos": await mine_json(db, user_id), "notifications": notes}


async def erase(db: AsyncSession, user_id: uuid.UUID) -> None:
    """Erasure: kudos in both directions and the inbox go."""
    from ..kudos_models import Notification  # noqa: PLC0415

    await db.execute(delete(Kudos).where(or_(Kudos.giver == user_id, Kudos.receiver == user_id)))
    await db.execute(delete(Notification).where(Notification.user_id == user_id))


async def purge(db: AsyncSession, now: datetime) -> dict[str, int]:
    """Kudos after 365 days, the inbox after 90."""
    from ..kudos_models import KUDOS_RETENTION_DAYS, NOTIFICATION_RETENTION_DAYS, Notification  # noqa: PLC0415

    k = await db.execute(delete(Kudos).where(Kudos.created_at < now - timedelta(days=KUDOS_RETENTION_DAYS)))
    n = await db.execute(delete(Notification).where(
        Notification.created_at < now - timedelta(days=NOTIFICATION_RETENTION_DAYS)))
    return {"kudos": k.rowcount or 0, "notifications": n.rowcount or 0}


async def merge(db: AsyncSession, keep: uuid.UUID, drop: uuid.UUID) -> None:
    """An account merge: ``drop``'s kudos and inbox move to ``keep``; kudos between the two vanish (no kudos to oneself)
    and a kudos both would hold for the same giver, receiver and game is kept once."""
    from ..kudos_models import Notification  # noqa: PLC0415

    await db.execute(delete(Kudos).where(or_(and_(Kudos.giver == keep, Kudos.receiver == drop),
                                             and_(Kudos.giver == drop, Kudos.receiver == keep))))
    for mine, other in ((Kudos.giver, Kudos.receiver), (Kudos.receiver, Kudos.giver)):
        twin = Kudos.__table__.alias("twin")
        await db.execute(delete(Kudos).where(mine == drop, exists().where(and_(
            getattr(twin.c, mine.key) == keep, getattr(twin.c, other.key) == other, twin.c.game == Kudos.game))))
        await db.execute(update(Kudos).where(mine == drop).values({mine.key: keep}))
    await db.execute(update(Notification).where(Notification.user_id == drop).values(user_id=keep))
    await db.flush()


async def count_received(db: AsyncSession, user_id: uuid.UUID) -> int:
    return int(await db.scalar(select(func.count()).select_from(Kudos).where(Kudos.receiver == user_id)) or 0)
