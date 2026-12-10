# SPDX-FileCopyrightText: 2026 The Atalaia contributors
# SPDX-License-Identifier: AGPL-3.0-or-later
"""ORM models of the player's lifetime stats and achievements (increment 11 of RFC 0000, decisions PRF-22, PRF-23,
PRF-25, STS-*; migration 0035_player_stats).

- ``player_stats``: one row per account, the counters of RFC section 6, counted from an ended game's **synced events**
  only (never from anything the player noted down: no table of self-reported entries is read). The counters hold no
  event and no game id, so they are kept until the account is erased or the player resets them (the answer of
  2026-12-10), beyond the game history's 90 days.
- ``player_stat_games``: the ledger, one row per (account, game) with that game's contribution, so a late event or a
  second sync changes the counters by the difference only. It hangs off the game and goes with it at the history purge.
- ``player_achievements``: what the account earned, by the catalogue's id (``achievements.py``); ``game`` is the game
  that earned it, unlinked when that game is purged.

All three are personal data: ``personal_data.py`` has them in ``collect``, ``erase`` and the account's purge.
"""

from __future__ import annotations

import uuid
from datetime import datetime
from typing import Any, Optional

from sqlalchemy import BigInteger, CheckConstraint, DateTime, ForeignKey, Integer, String, text
from sqlalchemy.dialects.postgresql import JSONB, UUID
from sqlalchemy.orm import Mapped, mapped_column

from .models import Base, _created, _updated

# The counters, in the order the API gives them (RFC section 6's table, without the kudos of a later increment).
COUNTERS = ("games_played", "wins", "losses", "draws", "time_played_ms", "respawns", "heals_received", "tags_lost",
            "tags_recovered", "vip_extractions", "money_collected", "money_deposited", "chrono_passes")


class PlayerStats(Base):
    __tablename__ = "player_stats"
    __table_args__ = tuple(CheckConstraint(f"{name} >= 0", name=name) for name in COUNTERS)

    user_id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), ForeignKey("users.id", ondelete="CASCADE"),
                                               primary_key=True)
    games_played: Mapped[int] = mapped_column(Integer, nullable=False, server_default="0")
    wins: Mapped[int] = mapped_column(Integer, nullable=False, server_default="0")
    losses: Mapped[int] = mapped_column(Integer, nullable=False, server_default="0")
    draws: Mapped[int] = mapped_column(Integer, nullable=False, server_default="0")
    time_played_ms: Mapped[int] = mapped_column(BigInteger, nullable=False, server_default="0")
    respawns: Mapped[int] = mapped_column(Integer, nullable=False, server_default="0")
    heals_received: Mapped[int] = mapped_column(Integer, nullable=False, server_default="0")
    tags_lost: Mapped[int] = mapped_column(Integer, nullable=False, server_default="0")
    tags_recovered: Mapped[int] = mapped_column(Integer, nullable=False, server_default="0")
    vip_extractions: Mapped[int] = mapped_column(Integer, nullable=False, server_default="0")
    money_collected: Mapped[int] = mapped_column(BigInteger, nullable=False, server_default="0")
    money_deposited: Mapped[int] = mapped_column(BigInteger, nullable=False, server_default="0")
    chrono_passes: Mapped[int] = mapped_column(Integer, nullable=False, server_default="0")
    first_game_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True))
    last_game_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True))
    reset_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True))
    created_at: Mapped[datetime] = _created()
    updated_at: Mapped[datetime] = _updated()


class PlayerStatGame(Base):
    __tablename__ = "player_stat_games"

    user_id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), ForeignKey("users.id", ondelete="CASCADE"),
                                               primary_key=True)
    game: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), ForeignKey("games.id", ondelete="CASCADE"),
                                            primary_key=True)
    contribution: Mapped[Any] = mapped_column(JSONB, nullable=False, server_default=text("'{}'::jsonb"))
    updated_at: Mapped[datetime] = _updated()


class PlayerAchievement(Base):
    __tablename__ = "player_achievements"

    user_id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), ForeignKey("users.id", ondelete="CASCADE"),
                                               primary_key=True)
    achievement_id: Mapped[str] = mapped_column(String(64), primary_key=True)
    earned_at: Mapped[datetime] = _created()
    game: Mapped[Optional[uuid.UUID]] = mapped_column(UUID(as_uuid=True), ForeignKey("games.id", ondelete="SET NULL"))
