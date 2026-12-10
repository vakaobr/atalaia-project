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

from sqlalchemy import Boolean, CheckConstraint, DateTime, ForeignKey, Integer, LargeBinary, String, text
from sqlalchemy.dialects.postgresql import JSONB, UUID
from sqlalchemy.orm import Mapped, mapped_column

from .models import Base, _created, _updated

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
