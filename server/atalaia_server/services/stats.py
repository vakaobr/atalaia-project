# SPDX-FileCopyrightText: 2026 The Atalaia contributors
# SPDX-License-Identifier: AGPL-3.0-or-later
"""The player's lifetime stats and achievements, counted from recorded games only (increment 11 of RFC 0000; PRF-1,
PRF-22, PRF-23, PRF-25, STS-*).

**Recorded data only.** The one source here is ``game_events``: the events a field's controller synced for an *ended*
game, which name the field's pseudonymous player ids (``field_player_ids`` links them to accounts). Nothing the player
noted down on the phone (self-reported hits, notes) is read, stored here or reachable from here: no import of the
personal-session tables, no argument that could carry one. ``tests/test_stats.py`` checks it.

**Counting** (``count_game``) runs whenever a batch for an ended game arrives (``sync._events``, ``sync._games``):

1. the game's events of the counted types are read and a *contribution* is made per player id and joined per account:
   games played (a ``player.checkin``), win, loss or draw (the team of the latest check-in against the game's winner,
   ``history.winner``, the rule ``game_results`` uses), time played (the game's ``duration_ms``), respawns,
   heals received, tags lost and recovered (``kill.confirmed`` / ``kill.denied`` naming the player as the tag's
   owner), VIP extractions, money collected and deposited, chrono passes;
2. the ledger ``player_stat_games`` holds what the game added last time; only the **difference** goes to the counters,
   so a re-sync adds nothing and a late event changes the counters by exactly what it brings. A game is counted once
   per account;
3. achievements are evaluated for the accounts whose contribution changed.

A game that ended before the player's reset (``player_stats.reset_at``) is never counted for them. The counters carry no
game id and no event: they stay until the account is erased or reset (the answer of 2026-12-10); the ledger goes with
its game at the 90-day history purge, after which the game cannot be recounted.
"""

from __future__ import annotations

import uuid
from datetime import datetime, timezone
from typing import Any, Mapping, Optional

from sqlalchemy import delete, func, select
from sqlalchemy.dialects.postgresql import insert
from sqlalchemy.ext.asyncio import AsyncSession

from .. import achievements
from ..models import FieldPlayerId, Game, GameEvent
from ..stats_models import COUNTERS, PlayerAchievement, PlayerStatGame, PlayerStats
from . import history, leaderboards, notifications

# The only event types counted: everything below is recorded by a controller or a box.
CHECKIN = "player.checkin"
COUNTED = (CHECKIN, "player.respawn", "medic.heal", "kill.confirmed", "kill.denied", "vip.extracted",
           "money.collected", "money.deposited", "chrono.checkin")
RESPAWN_MODE = "org.atalaia.respawn"
PER_EVENT = {"player.respawn": "respawns", "medic.heal": "heals_received", "kill.confirmed": "tags_lost",
             "kill.denied": "tags_recovered", "vip.extracted": "vip_extractions", "chrono.checkin": "chrono_passes"}
AMOUNTS = {"money.collected": "money_collected", "money.deposited": "money_deposited"}
MAX_AMOUNT = 1_000_000  # one event's money, so a wrong amount cannot push a counter past its column


def _empty() -> dict[str, Any]:
    return {**{name: 0 for name in COUNTERS}, "respawn_game": False}


def _player(data: Any) -> Optional[str]:
    value = data.get("player") if isinstance(data, dict) else None
    return value if isinstance(value, str) and value else None


def _amount(data: Any) -> int:
    value = data.get("amount") if isinstance(data, dict) else None
    if isinstance(value, bool) or not isinstance(value, int):
        return 0
    return max(0, min(value, MAX_AMOUNT))


def contributions(game: Game, rows: list[Any], winner: Optional[str]) -> dict[str, dict[str, Any]]:
    """What the game's events add for each player id that checked in. ``rows`` are ``(game_time_ms, id, type, team,
    data)`` in game-time order. Pure: the counting's rule, testable from fixtures."""
    team_of: dict[str, Optional[str]] = {}
    out: dict[str, dict[str, Any]] = {}
    for _t, _id, etype, team, data in rows:
        pid = _player(data)
        if pid is not None and etype == CHECKIN:
            team_of[pid] = team or (data.get("team") if isinstance(data.get("team"), str) else None)  # the latest wins
            out.setdefault(pid, _empty())
    respawn_game = game.mode_id == RESPAWN_MODE or any(r[2] == "player.respawn" for r in rows)
    for _t, _id, etype, _team, data in rows:
        pid = _player(data)
        if pid is None or pid not in out:
            continue  # an event for a player who never checked in counts for no one
        if etype in PER_EVENT:
            out[pid][PER_EVENT[etype]] += 1
        elif etype in AMOUNTS:
            out[pid][AMOUNTS[etype]] += _amount(data)
    for pid, c in out.items():
        c["games_played"] = 1
        c["time_played_ms"] = max(0, int(game.duration_ms or 0))
        c["respawn_game"] = respawn_game
        team = team_of.get(pid)
        if team is None:
            continue  # no team known: played, but neither won nor lost
        if winner is None:
            c["draws"] = 1
        elif team == winner:
            c["wins"] = 1
        else:
            c["losses"] = 1
    return out


def join(parts: list[dict[str, Any]]) -> dict[str, Any]:
    """One account's contribution from the contributions of its player ids in one game (normally one id)."""
    first = parts[0]
    out = _empty()
    for p in parts:
        for name in COUNTERS:
            out[name] += p[name]
    for name in ("games_played", "time_played_ms", "wins", "losses", "draws"):
        out[name] = first[name]  # a game and its result count once per account, however many ids it played under
    out["respawn_game"] = first["respawn_game"]
    return out


def _game_time(game: Game) -> datetime:
    return game.ended_at or game.started_at or game.controller_created_at


async def count_game(db: AsyncSession, game_id: uuid.UUID) -> int:
    """Counts (or counts again) an ended game for the accounts that played it; returns how many accounts changed. In the
    caller's transaction, the caller commits. A game that is not ended, or no longer there, counts for no one."""
    game = await db.scalar(select(Game).where(Game.id == game_id).with_for_update()
                         .execution_options(populate_existing=True))  # one count of a game at a time
    if game is None or game.state != "ended":
        return 0
    rows = [tuple(r) for r in await db.execute(
        select(GameEvent.game_time_ms, GameEvent.id, GameEvent.event_type, GameEvent.team, GameEvent.data)
        .where(GameEvent.game == game.id, GameEvent.event_type.in_(COUNTED))
        .order_by(GameEvent.game_time_ms, GameEvent.id))]
    old = {r.user_id: r.contribution for r in await db.scalars(select(PlayerStatGame).where(PlayerStatGame.game == game.id))}
    if not rows and not old:
        return 0
    winner = history.winner(await history.totals_until(db, game, None)) if rows else None
    per_pid = contributions(game, rows, winner)
    users: dict[uuid.UUID, list[dict[str, Any]]] = {}
    if per_pid:
        for user_id, pid in await db.execute(select(FieldPlayerId.user_id, FieldPlayerId.player_id).where(
                FieldPlayerId.field_id == game.field_id, FieldPlayerId.player_id.in_(list(per_pid)))):
            users.setdefault(user_id, []).append(per_pid[pid])
    new = {user_id: join(parts) for user_id, parts in users.items()}
    resets = dict(list(await db.execute(select(PlayerStats.user_id, PlayerStats.reset_at).where(
        PlayerStats.user_id.in_(set(new) | set(old))))))
    when = _game_time(game)
    changed = 0
    for user_id in set(new) | set(old):
        after, before = new.get(user_id), old.get(user_id)
        if after is not None and resets.get(user_id) is not None and when <= resets[user_id]:
            after = None  # the player reset their stats after this game ended: it is not counted again
        if after == before:
            continue
        await _apply(db, game, user_id, before, after, when)
        changed += 1
    await db.flush()
    if changed:
        await leaderboards.refresh_for_game(db, game)  # the field's live event boards that hold this game (PRF-24)
    return changed


async def _apply(db: AsyncSession, game: Game, user_id: uuid.UUID, before: Optional[Mapping[str, Any]],
                 after: Optional[Mapping[str, Any]], when: datetime) -> None:
    diff = {name: int((after or {}).get(name, 0)) - int((before or {}).get(name, 0)) for name in COUNTERS}
    stmt = insert(PlayerStats).values(user_id=user_id, **{n: max(0, d) for n, d in diff.items()},
                                      first_game_at=when if after else None, last_game_at=when if after else None)
    update: dict[str, Any] = {n: func.greatest(0, getattr(PlayerStats, n) + d) for n, d in diff.items()}
    update["updated_at"] = func.now()
    if after:
        update["first_game_at"] = func.least(PlayerStats.first_game_at, when)  # LEAST/GREATEST skip a NULL
        update["last_game_at"] = func.greatest(PlayerStats.last_game_at, when)
    await db.execute(stmt.on_conflict_do_update(index_elements=["user_id"], set_=update))
    if after is None:
        await db.execute(delete(PlayerStatGame).where(PlayerStatGame.user_id == user_id, PlayerStatGame.game == game.id))
    else:
        ledger = insert(PlayerStatGame).values(user_id=user_id, game=game.id, contribution=dict(after))
        await db.execute(ledger.on_conflict_do_update(index_elements=["user_id", "game"],
                                                      set_={"contribution": ledger.excluded.contribution,
                                                            "updated_at": func.now()}))
    await _achievements(db, game, user_id, after)


async def _achievements(db: AsyncSession, game: Game, user_id: uuid.UUID, contribution: Optional[Mapping[str, Any]]) -> None:
    """Earns what the counters and this game's contribution now satisfy; withdraws the game rules this very game no
    longer satisfies (a late respawn)."""
    stats = await db.scalar(select(PlayerStats).where(PlayerStats.user_id == user_id))
    values = {name: getattr(stats, name) for name in COUNTERS} if stats is not None else {}
    for a in achievements.GAME_RULES:
        if not a.met(values, contribution):
            await db.execute(delete(PlayerAchievement).where(
                PlayerAchievement.user_id == user_id, PlayerAchievement.achievement_id == a.id,
                PlayerAchievement.game == game.id))
    earned = achievements.earned_by(values, contribution)
    if earned:
        stmt = insert(PlayerAchievement).values([{"user_id": user_id, "achievement_id": a.id, "game": game.id}
                                                 for a in earned])
        new = await db.execute(stmt.on_conflict_do_nothing(index_elements=["user_id", "achievement_id"])
                               .returning(PlayerAchievement.achievement_id))
        for (achievement_id,) in new.all():  # only what is new goes to the inbox (a re-sync adds nothing)
            notifications.notify(db, user_id, "achievement_earned", {"achievement_id": achievement_id,
                                                                    "game": str(game.id)})


# --- reading and resetting --------------------------------------------------------------------------------


def _iso(value: Optional[datetime]) -> Optional[str]:
    return value.isoformat() if value else None


async def stats_json(db: AsyncSession, user_id: uuid.UUID) -> dict[str, Any]:
    """The account's own counters (zeros for one that never played: no row is made by a read)."""
    row = await db.scalar(select(PlayerStats).where(PlayerStats.user_id == user_id))
    out: dict[str, Any] = {name: getattr(row, name) if row else 0 for name in COUNTERS}
    out.update(first_game_at=_iso(row.first_game_at) if row else None, last_game_at=_iso(row.last_game_at) if row else None,
               reset_at=_iso(row.reset_at) if row else None)
    return out


async def reset(db: AsyncSession, user_id: uuid.UUID) -> dict[str, Any]:
    """The player resets their counters (PRF-23): zero, with the time it happened; the ledger goes, so no game is
    counted again, and the games that ended before the reset never are. Achievements stay (they are kept until erasure)."""
    now = datetime.now(timezone.utc)
    stmt = insert(PlayerStats).values(user_id=user_id, reset_at=now)
    zero = {name: 0 for name in COUNTERS}
    await db.execute(stmt.on_conflict_do_update(index_elements=["user_id"], set_={
        **zero, "first_game_at": None, "last_game_at": None, "reset_at": now, "updated_at": func.now()}))
    await db.execute(delete(PlayerStatGame).where(PlayerStatGame.user_id == user_id))
    await db.flush()
    return await stats_json(db, user_id)


async def achievements_json(db: AsyncSession, user_id: uuid.UUID, lang: Optional[str], hidden: list[str],
                            own: bool) -> dict[str, Any]:
    """The catalogue with what the account earned. ``own``: every achievement, with progress and whether the player hides
    it; otherwise (another signed-in account looking) only the earned ones the player does not hide."""
    code = achievements.language(lang)
    stats = await stats_json(db, user_id)
    earned = {r.achievement_id: r for r in await db.scalars(select(PlayerAchievement).where(PlayerAchievement.user_id == user_id))}
    items = []
    for a in achievements.CATALOGUE:
        got = earned.get(a.id)
        if got is None and not own:
            continue
        if not own and a.id in hidden:
            continue
        name, description = achievements.text(a, code)
        item: dict[str, Any] = {"id": a.id, "tier": a.tier, "name": name, "description": description,
                                "earned": got is not None, "earned_at": _iso(got.earned_at) if got else None}
        if own:
            item.update(hidden=a.id in hidden, progress=a.progress(stats))
        items.append(item)
    return {"language": code, "achievements": items}


async def export_json(db: AsyncSession, user_id: uuid.UUID) -> dict[str, Any]:
    """What the personal-data access and export give: the counters, the per-game ledger still held and the achievements."""
    ledger = [{"game": str(r.game), "contribution": dict(r.contribution), "updated_at": _iso(r.updated_at)}
              for r in await db.scalars(select(PlayerStatGame).where(PlayerStatGame.user_id == user_id)
                                        .order_by(PlayerStatGame.updated_at, PlayerStatGame.game))]
    earned = [{"achievement_id": r.achievement_id, "earned_at": _iso(r.earned_at), "game": _id(r.game)}
              for r in await db.scalars(select(PlayerAchievement).where(PlayerAchievement.user_id == user_id)
                                        .order_by(PlayerAchievement.earned_at, PlayerAchievement.achievement_id))]
    return {"stats": {**await stats_json(db, user_id), "per_game": ledger}, "achievements": earned}


def _id(value: Optional[uuid.UUID]) -> Optional[str]:
    return str(value) if value else None


async def merge(db: AsyncSession, keep: uuid.UUID, drop: uuid.UUID) -> None:
    """An account merge (``api/account_merge.py``): ``drop``'s counters, ledger and achievements go into ``keep``'s. A
    game both accounts were counted in (the two had different player ids in it) keeps one games-played, result and time
    played, and adds the event counts."""
    b_stats = await db.scalar(select(PlayerStats).where(PlayerStats.user_id == drop))
    mine = {r.game: r for r in await db.scalars(select(PlayerStatGame).where(PlayerStatGame.user_id == keep))}
    for row in list(await db.scalars(select(PlayerStatGame).where(PlayerStatGame.user_id == drop))):
        a = mine.get(row.game)
        if a is None:
            row.user_id = keep
            continue
        extra = {name: int(row.contribution.get(name, 0)) for name in COUNTERS
                 if name not in ("games_played", "wins", "losses", "draws", "time_played_ms")}
        a.contribution = {**a.contribution, **{n: int(a.contribution.get(n, 0)) + v for n, v in extra.items()}}
        if b_stats is not None:  # the shared game's games played, result and time are already in keep's counters
            for name in ("games_played", "wins", "losses", "draws", "time_played_ms"):
                setattr(b_stats, name, max(0, getattr(b_stats, name) - int(row.contribution.get(name, 0))))
        await db.delete(row)
    await db.flush()
    if b_stats is not None:
        a_stats = await db.scalar(select(PlayerStats).where(PlayerStats.user_id == keep))
        if a_stats is None:
            b_stats.user_id = keep
        else:
            for name in COUNTERS:
                setattr(a_stats, name, getattr(a_stats, name) + getattr(b_stats, name))
            a_stats.first_game_at = min((d for d in (a_stats.first_game_at, b_stats.first_game_at) if d), default=None)
            a_stats.last_game_at = max((d for d in (a_stats.last_game_at, b_stats.last_game_at) if d), default=None)
            await db.delete(b_stats)
    kept = set(await db.scalars(select(PlayerAchievement.achievement_id).where(PlayerAchievement.user_id == keep)))
    for ach in list(await db.scalars(select(PlayerAchievement).where(PlayerAchievement.user_id == drop))):
        if ach.achievement_id in kept:
            await db.delete(ach)
        else:
            ach.user_id = keep
    await db.flush()
