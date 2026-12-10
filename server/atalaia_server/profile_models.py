# SPDX-FileCopyrightText: 2026 The Atalaia contributors
# SPDX-License-Identifier: AGPL-3.0-or-later
"""ORM models of the player's profile on the site server (increment 9 of RFC 0000, decisions PRF-3 to PRF-5, PRO-*;
migration 0033_player_profiles).

- ``player_profiles``: one row per account that ever set something: the **call sign** (``call_sign``, as the
  player typed it after NFKC; ``call_sign_key``, NFKC then case-folded, UNIQUE: unique per site server, which in
  hosted mode is per field because every field has its own schema), the kudos and leaderboard switches
  (defaults: receive and give on, leaderboards off) and the achievements the player hides. An account without a
  call sign has no public presence. ``call_sign_cleared_at`` is set when the field's staff cleared an offensive
  call sign: the account page tells the player until they choose another.
- ``profile_photos``: one photo per account, as checked by ``images.py`` (type, size, metadata stripped), never
  shared by hash and never in ``branding_images``: two accounts cannot be linked by an identical image.

Both are personal data: ``personal_data.py`` has them in ``collect``, ``erase`` (deleted) and the account's purge
(they cascade with the account).
"""

from __future__ import annotations

import uuid
from datetime import datetime
from typing import Any, Optional

from sqlalchemy import (Boolean, CheckConstraint, DateTime, ForeignKey, Index, Integer, LargeBinary, String,
                        UniqueConstraint, text)
from sqlalchemy.dialects.postgresql import JSONB, UUID
from sqlalchemy.orm import Mapped, mapped_column

from .models import Base, _created, _updated, _uuid_pk

CALL_SIGN_MAX = 24
CALL_SIGN_KEY_MAX = 96  # case folding may lengthen a text (the German sharp s is two letters)


class PlayerProfile(Base):
    __tablename__ = "player_profiles"
    __table_args__ = (CheckConstraint("char_length(call_sign) BETWEEN 2 AND 24", name="call_sign_length"),
                      CheckConstraint("(call_sign IS NULL) = (call_sign_key IS NULL)", name="call_sign_pair"))

    user_id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), ForeignKey("users.id", ondelete="CASCADE"),
                                               primary_key=True)
    call_sign: Mapped[Optional[str]] = mapped_column(String(CALL_SIGN_MAX))
    call_sign_key: Mapped[Optional[str]] = mapped_column(String(CALL_SIGN_KEY_MAX), unique=True)
    call_sign_cleared_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True))
    kudos_receive: Mapped[bool] = mapped_column(Boolean, nullable=False, server_default=text("true"))
    kudos_give: Mapped[bool] = mapped_column(Boolean, nullable=False, server_default=text("true"))
    leaderboard_opt_in: Mapped[bool] = mapped_column(Boolean, nullable=False, server_default=text("false"))
    hidden_achievements: Mapped[Any] = mapped_column(JSONB, nullable=False, server_default=text("'[]'::jsonb"))
    created_at: Mapped[datetime] = _created()
    updated_at: Mapped[datetime] = _updated()


class ProfilePhoto(Base):
    __tablename__ = "profile_photos"

    user_id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), ForeignKey("users.id", ondelete="CASCADE"),
                                               primary_key=True)
    content_type: Mapped[str] = mapped_column(String(16), nullable=False)
    width: Mapped[int] = mapped_column(Integer, nullable=False)
    height: Mapped[int] = mapped_column(Integer, nullable=False)
    bytes: Mapped[int] = mapped_column(Integer, nullable=False)
    data: Mapped[bytes] = mapped_column(LargeBinary, nullable=False)
    created_at: Mapped[datetime] = _created()


# --- the personal game session (increment 10 of RFC 0000, migration 0034_personal_sessions) ---------------------

DEFAULT_PERSONAL_RETENTION_DAYS = 365
MIN_PERSONAL_RETENTION_DAYS, MAX_PERSONAL_RETENTION_DAYS = 30, 3653


class PersonalSession(Base):
    """A game session a player uploaded to their account: a private diary (PRF-1). ``entries`` holds the phone's
    own copy (self-reported and recorded entries, kept apart by their ``kind``); it never feeds stats, achievements
    or leaderboards, and the server's recorded view of the game always comes from its own synced events through
    ``game``, which the matching sets (services/personal_sessions.py). ``local_id`` is the phone's session id, so a
    retried upload is the same row. ``field_id`` is the field the session belongs to (the matched game's, else the
    account's player id's, else the only field of the server): it decides the retention."""

    __tablename__ = "personal_sessions"
    __table_args__ = (UniqueConstraint("user_id", "local_id"),
                      CheckConstraint("game_radio_id IS NULL OR game_radio_id BETWEEN 0 AND 65535", name="radio_id"),
                      Index("idx_personal_sessions_user_started", "user_id", "started_at"))

    id: Mapped[uuid.UUID] = _uuid_pk()
    user_id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), ForeignKey("users.id", ondelete="CASCADE"),
                                               nullable=False)
    local_id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), nullable=False)
    field_id: Mapped[Optional[uuid.UUID]] = mapped_column(UUID(as_uuid=True),
                                                          ForeignKey("fields.id", ondelete="SET NULL"))
    game: Mapped[Optional[uuid.UUID]] = mapped_column(UUID(as_uuid=True), ForeignKey("games.id", ondelete="SET NULL"))
    game_radio_id: Mapped[Optional[int]] = mapped_column(Integer)
    started_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False)
    ended_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True))
    title: Mapped[Optional[str]] = mapped_column(String(60))
    summary: Mapped[Any] = mapped_column(JSONB, nullable=False, server_default=text("'{}'::jsonb"))
    entries: Mapped[Any] = mapped_column(JSONB, nullable=False, server_default=text("'[]'::jsonb"))
    created_at: Mapped[datetime] = _created()
    updated_at: Mapped[datetime] = _updated()


class PersonalSessionTrack(Base):
    """The player's own track of a session, uploaded by its own action (never with the session, never
    automatically: PRF-16). ``points`` is the validated JSON list of points, zlib-compressed. Only the player reads
    it: no staff page, no other account; the field's data export holds it as the notice says."""

    __tablename__ = "personal_session_tracks"

    session_id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True),
                                                  ForeignKey("personal_sessions.id", ondelete="CASCADE"),
                                                  primary_key=True)
    points: Mapped[bytes] = mapped_column(LargeBinary, nullable=False)
    point_count: Mapped[int] = mapped_column(Integer, nullable=False)
    uploaded_at: Mapped[datetime] = _created()


class FieldProfileSettings(Base):
    """A field's choices about the player-profile features (RFC 0000, section 9): how long uploaded sessions and
    tracks stay (``personal_retention_days``, 30-3653, 365 by default) and, for the increments that follow, the
    kudos, leaderboard and health switches (health off by default, PRF-37). No row means the defaults."""

    __tablename__ = "field_profile_settings"
    __table_args__ = (CheckConstraint("personal_retention_days BETWEEN 30 AND 3653", name="personal_retention"),)

    field_id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), ForeignKey("fields.id", ondelete="CASCADE"),
                                                primary_key=True)
    personal_retention_days: Mapped[int] = mapped_column(Integer, nullable=False, server_default=text("365"))
    kudos_enabled: Mapped[bool] = mapped_column(Boolean, nullable=False, server_default=text("true"))
    leaderboards_enabled: Mapped[bool] = mapped_column(Boolean, nullable=False, server_default=text("true"))
    health_enabled: Mapped[bool] = mapped_column(Boolean, nullable=False, server_default=text("false"))
    updated_at: Mapped[datetime] = _updated()
