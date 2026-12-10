# SPDX-FileCopyrightText: 2026 The Atalaia contributors
# SPDX-License-Identifier: AGPL-3.0-or-later
"""Game sessions and tracks a player uploads to their account (increment 10 of RFC 0000; PRF-21, TRK-*, UPL-*).

Revision ID: 0034_personal_sessions
Revises: 0033_player_profiles
Created: 2026-12-10

``personal_sessions``: one row per session a player uploaded (``local_id`` is the phone's session id, unique per
account, so a retried upload is the same row); ``game`` links the server's own copy of the game when the matching
found one. ``personal_session_tracks``: the track, uploaded separately and only by the player's action.
``field_profile_settings``: a field's retention for both (365 days by default) and the switches of the increments
that follow. Nothing to backfill. The downgrade drops the three tables (and with them every uploaded session and
track).
"""

from __future__ import annotations

import sqlalchemy as sa
from alembic import op
from sqlalchemy.dialects import postgresql

revision = "0034_personal_sessions"
down_revision = "0033_player_profiles"
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.create_table(
        "personal_sessions",
        sa.Column("id", postgresql.UUID(as_uuid=True), nullable=False, server_default=sa.text("gen_random_uuid()")),
        sa.Column("user_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("local_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("field_id", postgresql.UUID(as_uuid=True), nullable=True),
        sa.Column("game", postgresql.UUID(as_uuid=True), nullable=True),
        sa.Column("game_radio_id", sa.Integer(), nullable=True),
        sa.Column("started_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("ended_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("title", sa.String(60), nullable=True),
        sa.Column("summary", postgresql.JSONB(), nullable=False, server_default=sa.text("'{}'::jsonb")),
        sa.Column("entries", postgresql.JSONB(), nullable=False, server_default=sa.text("'[]'::jsonb")),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.text("now()")),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.text("now()")),
        sa.PrimaryKeyConstraint("id", name="pk_personal_sessions"),
        sa.ForeignKeyConstraint(["user_id"], ["users.id"], name="fk_personal_sessions_user_id_users",
                                ondelete="CASCADE"),
        sa.ForeignKeyConstraint(["field_id"], ["fields.id"], name="fk_personal_sessions_field_id_fields",
                                ondelete="SET NULL"),
        sa.ForeignKeyConstraint(["game"], ["games.id"], name="fk_personal_sessions_game_games",
                                ondelete="SET NULL"),
        sa.UniqueConstraint("user_id", "local_id", name="uq_personal_sessions_user_id_local_id"),
        sa.CheckConstraint("game_radio_id IS NULL OR game_radio_id BETWEEN 0 AND 65535",
                           name="ck_personal_sessions_radio_id"),
    )
    op.create_index("idx_personal_sessions_user_started", "personal_sessions", ["user_id", "started_at"])
    op.create_table(
        "personal_session_tracks",
        sa.Column("session_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("points", sa.LargeBinary(), nullable=False),
        sa.Column("point_count", sa.Integer(), nullable=False),
        sa.Column("uploaded_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.text("now()")),
        sa.PrimaryKeyConstraint("session_id", name="pk_personal_session_tracks"),
        sa.ForeignKeyConstraint(["session_id"], ["personal_sessions.id"],
                                name="fk_personal_session_tracks_session_id_personal_sessions", ondelete="CASCADE"),
    )
    op.create_table(
        "field_profile_settings",
        sa.Column("field_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("personal_retention_days", sa.Integer(), nullable=False, server_default=sa.text("365")),
        sa.Column("kudos_enabled", sa.Boolean(), nullable=False, server_default=sa.text("true")),
        sa.Column("leaderboards_enabled", sa.Boolean(), nullable=False, server_default=sa.text("true")),
        sa.Column("health_enabled", sa.Boolean(), nullable=False, server_default=sa.text("false")),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.text("now()")),
        sa.PrimaryKeyConstraint("field_id", name="pk_field_profile_settings"),
        sa.ForeignKeyConstraint(["field_id"], ["fields.id"], name="fk_field_profile_settings_field_id_fields",
                                ondelete="CASCADE"),
        sa.CheckConstraint("personal_retention_days BETWEEN 30 AND 3653",
                           name="ck_field_profile_settings_personal_retention"),
    )


def downgrade() -> None:
    op.drop_table("field_profile_settings")
    op.drop_table("personal_session_tracks")
    op.drop_index("idx_personal_sessions_user_started", table_name="personal_sessions")
    op.drop_table("personal_sessions")
