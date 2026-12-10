# SPDX-FileCopyrightText: 2026 The Atalaia contributors
# SPDX-License-Identifier: AGPL-3.0-or-later
"""ORM models of kudos, the notification inbox and event leaderboards (increment 12 of RFC 0000, decisions PRF-24,
PRF-27, PRF-28, KUD-*; migration 0036_kudos_leaderboards).

- ``kudos``: a thumbs-up from one account to another who played the same recorded game, within 7 days after it, once per
  giver, receiver and game, with no text. ``game`` is unlinked when the game is purged at 90 days (the kudos stay 365
  days); ``game_radio_id`` is kept for the phone's own matching. Deleted in both directions at erasure.
- ``notifications``: the in-app inbox (kudos received, achievement earned, leaderboard published). The payload holds ids
  only, never a name: a call sign is looked up when the inbox is read. Kept 90 days. There is no push (PRF-28).
- ``event_leaderboards``: a field's board (a title, a period, one to four metrics, public or for signed-in accounts).
  Its rows come from the recorded counts of ended games in the period (``player_stat_games``) and only for accounts
  that opted in and have a call sign. The purge *freezes* a board (``frozen_at``, ranks stored) when a game in its
  period goes; a frozen board is kept 365 days.
- ``event_leaderboard_rows``: one row per (board, account): the metric values and, on a frozen board, the rank. Removed
  at once when the player withdraws the opt-in, clears the call sign or erases the account.

All four hold personal data (a board's rows, kudos, the inbox): ``personal_data.py`` has them in ``collect``,
``erase`` and ``purge``. Self-reported entries never reach any of them.
"""

from __future__ import annotations

import uuid
from datetime import datetime
from typing import Any, Optional

from sqlalchemy import (Boolean, CheckConstraint, DateTime, ForeignKey, Index, Integer, String, UniqueConstraint,
                        text)
from sqlalchemy.dialects.postgresql import JSONB, UUID
from sqlalchemy.orm import Mapped, mapped_column

from .models import Base, _created, _updated, _uuid_pk

KUDOS_WINDOW_DAYS = 7
KUDOS_RETENTION_DAYS = 365
NOTIFICATION_RETENTION_DAYS = 90
BOARD_RETENTION_DAYS = 365
NOTIFICATION_KINDS = ("kudos_received", "achievement_earned", "leaderboard_published")
TITLE_MAX = 80


class Kudos(Base):
    __tablename__ = "kudos"
    __table_args__ = (UniqueConstraint("giver", "receiver", "game", name="uq_kudos_giver_receiver_game"),
                      CheckConstraint("giver <> receiver", name="not_self"),
                      CheckConstraint("game_radio_id IS NULL OR game_radio_id BETWEEN 0 AND 65535", name="radio_id"),
                      Index("idx_kudos_receiver_created", "receiver", "created_at"),
                      Index("idx_kudos_giver_created", "giver", "created_at"))

    id: Mapped[uuid.UUID] = _uuid_pk()
    giver: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), ForeignKey("users.id", ondelete="CASCADE"),
                                             nullable=False)
    receiver: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), ForeignKey("users.id", ondelete="CASCADE"),
                                                nullable=False)
    game: Mapped[Optional[uuid.UUID]] = mapped_column(UUID(as_uuid=True), ForeignKey("games.id", ondelete="SET NULL"))
    game_radio_id: Mapped[Optional[int]] = mapped_column(Integer)
    created_at: Mapped[datetime] = _created()
    seen_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True))


class Notification(Base):
    __tablename__ = "notifications"
    __table_args__ = (CheckConstraint("kind IN ('kudos_received', 'achievement_earned', 'leaderboard_published')",
                                      name="kind"),
                      Index("idx_notifications_user_created", "user_id", "created_at"))

    id: Mapped[uuid.UUID] = _uuid_pk()
    user_id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), ForeignKey("users.id", ondelete="CASCADE"),
                                               nullable=False)
    kind: Mapped[str] = mapped_column(String(32), nullable=False)
    payload: Mapped[Any] = mapped_column(JSONB, nullable=False, server_default=text("'{}'::jsonb"))
    created_at: Mapped[datetime] = _created()
    read_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True))


class EventLeaderboard(Base):
    __tablename__ = "event_leaderboards"
    __table_args__ = (CheckConstraint("ends_at > starts_at", name="period"),
                      CheckConstraint("char_length(title) BETWEEN 1 AND 80", name="title_length"),
                      CheckConstraint("hidden_count >= 0", name="hidden_count"),
                      Index("idx_event_leaderboards_field", "field_id", "starts_at"))

    id: Mapped[uuid.UUID] = _uuid_pk()
    field_id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), ForeignKey("fields.id", ondelete="CASCADE"),
                                                nullable=False)
    title: Mapped[str] = mapped_column(String(TITLE_MAX), nullable=False)
    metrics: Mapped[Any] = mapped_column(JSONB, nullable=False)
    starts_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False)
    ends_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False)
    scheduled_game_id: Mapped[Optional[uuid.UUID]] = mapped_column(
        UUID(as_uuid=True), ForeignKey("scheduled_games.id", ondelete="SET NULL"))
    public: Mapped[bool] = mapped_column(Boolean, nullable=False, server_default=text("false"))
    created_by: Mapped[Optional[uuid.UUID]] = mapped_column(UUID(as_uuid=True),
                                                            ForeignKey("users.id", ondelete="SET NULL"))
    published_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True))
    frozen_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True))
    hidden_count: Mapped[int] = mapped_column(Integer, nullable=False, server_default="0")
    created_at: Mapped[datetime] = _created()
    updated_at: Mapped[datetime] = _updated()


class EventLeaderboardRow(Base):
    __tablename__ = "event_leaderboard_rows"
    __table_args__ = (CheckConstraint("rank IS NULL OR rank >= 1", name="rank"),
                      Index("idx_event_leaderboard_rows_user", "user_id"))

    board_id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True),
                                                ForeignKey("event_leaderboards.id", ondelete="CASCADE"),
                                                primary_key=True)
    user_id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), ForeignKey("users.id", ondelete="CASCADE"),
                                               primary_key=True)
    values: Mapped[Any] = mapped_column(JSONB, nullable=False, server_default=text("'{}'::jsonb"))
    rank: Mapped[Optional[int]] = mapped_column(Integer)
    updated_at: Mapped[datetime] = _updated()
