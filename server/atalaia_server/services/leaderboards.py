# SPDX-FileCopyrightText: 2026 The Atalaia contributors
# SPDX-License-Identifier: AGPL-3.0-or-later
"""Event leaderboards from recorded counts only (increment 12 of RFC 0000; PRF-1, PRF-24, KUD-*).

**Where the numbers come from.** The only source is ``player_stat_games``, the ledger of what each *ended, synced* game
added for each account (counted from the controllers' events, ``services/stats.py``), and the ``kudos`` table for the
``kudos_received`` metric. Nothing a player noted down is read: this module imports no table of personal sessions and
no argument can carry an entry (``tests/test_leaderboards.py`` checks both). A board's metrics are the stats counters
plus ``kudos_received``, one to four of them.

**Who appears.** Only accounts that opted in (``player_profiles.leaderboard_opt_in``, off by default) *and* show a
call sign. Everyone else, and every player without an account, is counted in no rank and named nowhere; the board says
how many accounts "chose not to appear" (``hidden_count``, accounts that played in the period, never a player id).
Public boards show call signs only, never a photo (there is no photo in any board answer).

**Life of a board.** The rows are recomputed from the ledger whenever a game of the field in the board's period is
counted again, a kudos arrives or a player changes the opt-in or the call sign. Ranks (competition ranking: equal values
share a rank, the first metric first) are computed on read while the board is live. At the history purge, *before* the
games go, a board with a game about to be purged is **frozen**: its rows are recomputed one last time, the ranks are
stored and ``frozen_at`` is set; it is kept 365 days after that. A frozen board is never recomputed. When a player
withdraws the opt-in, clears the call sign or erases the account, their rows leave every board at once, frozen ones too.
"""

from __future__ import annotations

import uuid
from datetime import datetime, timedelta
from typing import Any, Optional, Sequence

from sqlalchemy import and_, delete, exists, func, select, update
from sqlalchemy.dialects.postgresql import insert
from sqlalchemy.ext.asyncio import AsyncSession

from ..kudos_models import BOARD_RETENTION_DAYS, EventLeaderboard, EventLeaderboardRow, Kudos
from ..models import Game, ScheduledGame
from ..profile_models import FieldProfileSettings, PlayerProfile
from ..stats_models import COUNTERS, PlayerStatGame
from . import history, notifications

METRICS = (*COUNTERS, "kudos_received")
MAX_METRICS = 4
MAX_PERIOD = timedelta(days=366)
MAX_BOARDS_PER_FIELD = 200


class BoardError(Exception):
    def __init__(self, status: int, code: str) -> None:
        super().__init__(code)
        self.status, self.code = status, code


def _iso(value: Optional[datetime]) -> Optional[str]:
    return value.isoformat() if value else None


def game_time() -> Any:
    """The game's time as stats counts it: its end, else its start, else when the controller made it."""
    return func.coalesce(Game.ended_at, Game.started_at, Game.controller_created_at)


def check_metrics(value: Sequence[str]) -> list[str]:
    seen: list[str] = []
    for item in value:
        if item not in METRICS:
            raise BoardError(422, "bad_metric")
        if item not in seen:
            seen.append(item)
    if not 1 <= len(seen) <= MAX_METRICS:
        raise BoardError(422, "bad_metrics")
    return seen


def check_period(starts: datetime, ends: datetime) -> None:
    if ends <= starts or ends - starts > MAX_PERIOD:
        raise BoardError(422, "bad_period")


async def settings_enabled(db: AsyncSession, field_id: uuid.UUID) -> bool:
    flag = await db.scalar(select(FieldProfileSettings.leaderboards_enabled).where(
        FieldProfileSettings.field_id == field_id))
    return True if flag is None else bool(flag)


async def scheduled_period(db: AsyncSession, field_id: uuid.UUID, scheduled_id: uuid.UUID) -> tuple[datetime, datetime]:
    row = (await db.execute(select(ScheduledGame.starts_at, ScheduledGame.ends_at).where(
        ScheduledGame.id == scheduled_id, ScheduledGame.field_id == field_id))).first()
    if row is None:
        raise BoardError(404, "scheduled_game_not_found")
    return row[0], row[1]


# --- computing -------------------------------------------------------------------------------------------------


def _opted_in() -> Any:
    return and_(PlayerProfile.leaderboard_opt_in.is_(True), PlayerProfile.call_sign.is_not(None))


def rank_rows(rows: dict[uuid.UUID, dict[str, int]], metrics: Sequence[str]) -> dict[uuid.UUID, int]:
    """Competition ranking: sorted by the first metric, then the next, highest first; equal values share a rank."""
    def key(user_id: uuid.UUID) -> tuple[int, ...]:
        return tuple(-int(rows[user_id].get(m, 0)) for m in metrics)

    ordered = sorted(rows, key=key)
    out: dict[uuid.UUID, int] = {}
    for index, user_id in enumerate(ordered):
        out[user_id] = out[ordered[index - 1]] if index and key(user_id) == key(ordered[index - 1]) else index + 1
    return out


async def compute(db: AsyncSession, board: EventLeaderboard) -> tuple[dict[uuid.UUID, dict[str, int]], int]:
    """``({user: {metric: value}}, hidden)``: the opted-in accounts that played in the period with their metric values
    from the ledger and the kudos table, and how many other accounts played in it."""
    metrics = list(board.metrics)
    in_period = and_(Game.field_id == board.field_id, game_time() >= board.starts_at, game_time() < board.ends_at)
    ledger = (await db.execute(
        select(PlayerStatGame.user_id, PlayerStatGame.contribution, _opted_in().label("shown"))
        .join(Game, Game.id == PlayerStatGame.game)
        .outerjoin(PlayerProfile, PlayerProfile.user_id == PlayerStatGame.user_id).where(in_period))).all()
    rows: dict[uuid.UUID, dict[str, int]] = {}
    hidden: set[uuid.UUID] = set()
    for user_id, contribution, shown in ledger:
        if not shown:
            hidden.add(user_id)
            continue
        have = rows.setdefault(user_id, {m: 0 for m in metrics})
        for m in metrics:
            if m != "kudos_received":
                have[m] += int(contribution.get(m, 0))
    if "kudos_received" in metrics and rows:
        counted = await db.execute(
            select(Kudos.receiver, func.count()).join(Game, Game.id == Kudos.game)
            .where(Kudos.receiver.in_(list(rows)), in_period).group_by(Kudos.receiver))  # kudos for games of the period
        for user_id, n in counted:
            rows[user_id]["kudos_received"] = int(n)
    return rows, len(hidden)


async def refresh(db: AsyncSession, board: EventLeaderboard, *, freeze_at: Optional[datetime] = None) -> None:
    """Rewrites a live board's rows from the ledger (a frozen board is left as it is); with ``freeze_at`` it is frozen:
    ranks stored, ``frozen_at`` set."""
    if board.frozen_at is not None:
        return
    rows, hidden = await compute(db, board)
    ranks = rank_rows(rows, list(board.metrics)) if freeze_at is not None else {}
    await db.execute(delete(EventLeaderboardRow).where(EventLeaderboardRow.board_id == board.id,
                                                       EventLeaderboardRow.user_id.not_in(list(rows))))
    for user_id, values in rows.items():
        stmt = insert(EventLeaderboardRow).values(board_id=board.id, user_id=user_id, values=values,
                                                  rank=ranks.get(user_id))
        await db.execute(stmt.on_conflict_do_update(index_elements=["board_id", "user_id"], set_={
            "values": stmt.excluded["values"], "rank": stmt.excluded.rank, "updated_at": func.now()}))
    board.hidden_count = hidden
    if freeze_at is not None:
        board.frozen_at = freeze_at
    await db.flush()


async def refresh_for_game(db: AsyncSession, game: Game) -> int:
    """After a game was counted again: the live boards of its field whose period holds it."""
    when = game.ended_at or game.started_at or game.controller_created_at
    boards = list(await db.scalars(select(EventLeaderboard).where(
        EventLeaderboard.field_id == game.field_id, EventLeaderboard.frozen_at.is_(None),
        EventLeaderboard.starts_at <= when, EventLeaderboard.ends_at > when).with_for_update()))
    for board in boards:
        await refresh(db, board)
    return len(boards)


async def refresh_for_user(db: AsyncSession, user_id: uuid.UUID) -> int:
    """After the opt-in or the call sign changed, or kudos arrived: the live boards the account played in the period of."""
    played = exists().where(PlayerStatGame.user_id == user_id, PlayerStatGame.game == Game.id,
                            Game.field_id == EventLeaderboard.field_id, game_time() >= EventLeaderboard.starts_at,
                            game_time() < EventLeaderboard.ends_at)
    boards = list(await db.scalars(select(EventLeaderboard).where(EventLeaderboard.frozen_at.is_(None), played)
                                   .with_for_update()))
    for board in boards:
        await refresh(db, board)
    return len(boards)


async def remove_rows(db: AsyncSession, user_id: uuid.UUID) -> int:
    """The account's rows leave every board, frozen ones included (the opt-in withdrawn, the call sign gone, erasure)."""
    gone = await db.execute(delete(EventLeaderboardRow).where(EventLeaderboardRow.user_id == user_id))
    return gone.rowcount or 0


async def profile_changed(db: AsyncSession, user_id: uuid.UUID) -> None:
    """Called after a profile change that can move the account on or off the boards."""
    await db.flush()  # the change is written before it is read back
    profile = await db.scalar(select(PlayerProfile).where(PlayerProfile.user_id == user_id)
                              .execution_options(populate_existing=True))
    if profile is None or not profile.leaderboard_opt_in or profile.call_sign is None:
        await remove_rows(db, user_id)
    await refresh_for_user(db, user_id)  # live boards: in again (or counted in "chose not to appear")


# --- freezing and the purge ------------------------------------------------------------------------------------


async def freeze_before_purge(db: AsyncSession, now: datetime) -> int:
    """Called by the purge **before** it deletes games: a live board with a game about to go in its period is frozen."""
    going = exists().where(Game.field_id == EventLeaderboard.field_id, game_time() >= EventLeaderboard.starts_at,
                           game_time() < EventLeaderboard.ends_at, history.past_retention(now))
    boards = list(await db.scalars(select(EventLeaderboard).where(EventLeaderboard.frozen_at.is_(None), going)
                                   .with_for_update()))
    for board in boards:
        await refresh(db, board, freeze_at=now)
    return len(boards)


async def purge(db: AsyncSession, now: datetime) -> int:
    """A board 365 days after it was frozen (or, if it never held a purged game, after its period ended); its rows go
    with it."""
    cutoff = now - timedelta(days=BOARD_RETENTION_DAYS)
    gone = await db.execute(delete(EventLeaderboard).where(
        func.coalesce(EventLeaderboard.frozen_at, EventLeaderboard.ends_at) < cutoff))
    return gone.rowcount or 0


# --- reading ---------------------------------------------------------------------------------------------------


def board_json(board: EventLeaderboard) -> dict[str, Any]:
    return {"id": str(board.id), "field_id": str(board.field_id), "title": board.title, "metrics": list(board.metrics),
            "starts_at": _iso(board.starts_at), "ends_at": _iso(board.ends_at),
            "scheduled_game_id": str(board.scheduled_game_id) if board.scheduled_game_id else None,
            "public": board.public, "published": board.published_at is not None,
            "published_at": _iso(board.published_at), "frozen": board.frozen_at is not None,
            "frozen_at": _iso(board.frozen_at)}


async def rows_json(db: AsyncSession, board: EventLeaderboard, viewer: Optional[uuid.UUID],
                    *, public: bool = False) -> dict[str, Any]:
    """The board with its rows: call signs and numbers, never a photo, a player id or a user id on a public board.
    A row whose account no longer shows a call sign or opted out is not listed (the rows are removed at once; this is the
    second guard)."""
    metrics = list(board.metrics)
    found = (await db.execute(
        select(EventLeaderboardRow, PlayerProfile.call_sign)
        .join(PlayerProfile, PlayerProfile.user_id == EventLeaderboardRow.user_id)
        .where(EventLeaderboardRow.board_id == board.id, _opted_in()))).all()
    values = {r.user_id: dict(r.values) for r, _cs in found}
    names = {r.user_id: cs for r, cs in found}
    ranks = ({r.user_id: r.rank for r, _cs in found if r.rank is not None} if board.frozen_at is not None
             and all(r.rank is not None for r, _cs in found) else rank_rows(values, metrics))
    out = []
    for user_id in sorted(values, key=lambda u: (ranks[u], (names[u] or "").casefold())):
        item: dict[str, Any] = {"rank": ranks[user_id], "call_sign": names[user_id],
                                "values": {m: int(values[user_id].get(m, 0)) for m in metrics}}
        if not public:
            item["you"] = user_id == viewer
        out.append(item)
    return {**board_json(board), "hidden_count": board.hidden_count, "rows": out}


async def my_rows_json(db: AsyncSession, user_id: uuid.UUID) -> list[dict[str, Any]]:
    """The account's own rows, for the personal-data access and export."""
    found = (await db.execute(
        select(EventLeaderboardRow, EventLeaderboard).join(EventLeaderboard, EventLeaderboard.id == EventLeaderboardRow.board_id)
        .where(EventLeaderboardRow.user_id == user_id).order_by(EventLeaderboard.starts_at, EventLeaderboard.id))).all()
    return [{"board": str(b.id), "field_id": str(b.field_id), "title": b.title, "starts_at": _iso(b.starts_at),
             "ends_at": _iso(b.ends_at), "frozen_at": _iso(b.frozen_at), "values": dict(r.values), "rank": r.rank}
            for r, b in found]


async def announce(db: AsyncSession, board: EventLeaderboard) -> int:
    """The first publication: an inbox note for each account on the board."""
    users = list(await db.scalars(select(EventLeaderboardRow.user_id).where(EventLeaderboardRow.board_id == board.id)))
    for user_id in users:
        notifications.notify(db, user_id, "leaderboard_published", {"board": str(board.id),
                                                                    "field": str(board.field_id)})
    return len(users)


async def merge(db: AsyncSession, keep: uuid.UUID, drop: uuid.UUID) -> None:
    """An account merge: ``drop``'s rows go to ``keep`` where ``keep`` has none on that board; the live boards are then
    recomputed from the merged ledger."""
    mine = select(EventLeaderboardRow.board_id).where(EventLeaderboardRow.user_id == keep)
    await db.execute(delete(EventLeaderboardRow).where(EventLeaderboardRow.user_id == drop,
                                                       EventLeaderboardRow.board_id.in_(mine)))
    await db.execute(update(EventLeaderboardRow).where(EventLeaderboardRow.user_id == drop).values(user_id=keep))
    await db.flush()
    await refresh_for_user(db, keep)
