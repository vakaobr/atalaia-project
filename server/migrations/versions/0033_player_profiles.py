# SPDX-FileCopyrightText: 2026 The Atalaia contributors
# SPDX-License-Identifier: AGPL-3.0-or-later
"""The player's profile: call sign, switches and photo (increment 9 of RFC 0000; PRF-3 to PRF-5, PRO-*).

Revision ID: 0033_player_profiles
Revises: 0032_registration_binding
Created: 2026-12-10

``player_profiles``: one row per account that set something (``user_id`` is the key; cascade with the account). The
call sign is unique per site server by ``call_sign_key`` (NFKC, then case-folded), which in hosted mode is per field
because each field has its own schema. ``profile_photos``: one image per account, kept apart from
``branding_images``. Nothing to backfill: every account starts with no profile. The downgrade drops both tables
(and with them every call sign and photo).
"""

from __future__ import annotations

import sqlalchemy as sa
from alembic import op
from sqlalchemy.dialects import postgresql

revision = "0033_player_profiles"
down_revision = "0032_registration_binding"
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.create_table(
        "player_profiles",
        sa.Column("user_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("call_sign", sa.String(24), nullable=True),
        sa.Column("call_sign_key", sa.String(96), nullable=True),
        sa.Column("call_sign_cleared_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("kudos_receive", sa.Boolean(), nullable=False, server_default=sa.text("true")),
        sa.Column("kudos_give", sa.Boolean(), nullable=False, server_default=sa.text("true")),
        sa.Column("leaderboard_opt_in", sa.Boolean(), nullable=False, server_default=sa.text("false")),
        sa.Column("hidden_achievements", postgresql.JSONB(), nullable=False, server_default=sa.text("'[]'::jsonb")),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.text("now()")),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.text("now()")),
        sa.PrimaryKeyConstraint("user_id", name="pk_player_profiles"),
        sa.ForeignKeyConstraint(["user_id"], ["users.id"], name="fk_player_profiles_user_id_users",
                                ondelete="CASCADE"),
        sa.UniqueConstraint("call_sign_key", name="uq_player_profiles_call_sign_key"),
        sa.CheckConstraint("char_length(call_sign) BETWEEN 2 AND 24", name="ck_player_profiles_call_sign_length"),
        sa.CheckConstraint("(call_sign IS NULL) = (call_sign_key IS NULL)", name="ck_player_profiles_call_sign_pair"),
    )
    op.create_table(
        "profile_photos",
        sa.Column("user_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("content_type", sa.String(16), nullable=False),
        sa.Column("width", sa.Integer(), nullable=False),
        sa.Column("height", sa.Integer(), nullable=False),
        sa.Column("bytes", sa.Integer(), nullable=False),
        sa.Column("data", sa.LargeBinary(), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.text("now()")),
        sa.PrimaryKeyConstraint("user_id", name="pk_profile_photos"),
        sa.ForeignKeyConstraint(["user_id"], ["users.id"], name="fk_profile_photos_user_id_users",
                                ondelete="CASCADE"),
    )


def downgrade() -> None:
    op.drop_table("profile_photos")
    op.drop_table("player_profiles")
