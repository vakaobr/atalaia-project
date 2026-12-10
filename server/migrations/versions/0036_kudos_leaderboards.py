# SPDX-FileCopyrightText: 2026 The Atalaia contributors
# SPDX-License-Identifier: AGPL-3.0-or-later
"""Kudos, the notification inbox and event leaderboards (increment 12 of RFC 0000; PRF-24, PRF-27, PRF-28, KUD-*).

Revision ID: 0036_kudos_leaderboards
Revises: 0035_player_stats
Created: 2026-12-10

``kudos``: a thumbs-up between two accounts for one game, unique per (giver, receiver, game). ``notifications``: the
in-app inbox. ``event_leaderboards`` and ``event_leaderboard_rows``: a field's boards and the opted-in accounts' rows.
Nothing to backfill. The downgrade drops the four tables (and with them every kudos, notification and board).
"""

from __future__ import annotations

import sqlalchemy as sa
from alembic import op
from sqlalchemy.dialects import postgresql

revision = "0036_kudos_leaderboards"
down_revision = "0035_player_stats"
branch_labels = None
depends_on = None

NOW = sa.text("now()")
UUID = postgresql.UUID(as_uuid=True)
GEN = sa.text("gen_random_uuid()")


def upgrade() -> None:
    op.create_table(
        "kudos",
        sa.Column("id", UUID, nullable=False, server_default=GEN),
        sa.Column("giver", UUID, nullable=False),
        sa.Column("receiver", UUID, nullable=False),
        sa.Column("game", UUID, nullable=True),
        sa.Column("game_radio_id", sa.Integer(), nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False, server_default=NOW),
        sa.Column("seen_at", sa.DateTime(timezone=True), nullable=True),
        sa.PrimaryKeyConstraint("id", name="pk_kudos"),
        sa.ForeignKeyConstraint(["giver"], ["users.id"], name="fk_kudos_giver_users", ondelete="CASCADE"),
        sa.ForeignKeyConstraint(["receiver"], ["users.id"], name="fk_kudos_receiver_users", ondelete="CASCADE"),
        sa.ForeignKeyConstraint(["game"], ["games.id"], name="fk_kudos_game_games", ondelete="SET NULL"),
        sa.UniqueConstraint("giver", "receiver", "game", name="uq_kudos_giver_receiver_game"),
        sa.CheckConstraint("giver <> receiver", name="ck_kudos_not_self"),
        sa.CheckConstraint("game_radio_id IS NULL OR game_radio_id BETWEEN 0 AND 65535", name="ck_kudos_radio_id"),
    )
    op.create_index("idx_kudos_receiver_created", "kudos", ["receiver", "created_at"])
    op.create_index("idx_kudos_giver_created", "kudos", ["giver", "created_at"])
    op.create_table(
        "notifications",
        sa.Column("id", UUID, nullable=False, server_default=GEN),
        sa.Column("user_id", UUID, nullable=False),
        sa.Column("kind", sa.String(32), nullable=False),
        sa.Column("payload", postgresql.JSONB(), nullable=False, server_default=sa.text("'{}'::jsonb")),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False, server_default=NOW),
        sa.Column("read_at", sa.DateTime(timezone=True), nullable=True),
        sa.PrimaryKeyConstraint("id", name="pk_notifications"),
        sa.ForeignKeyConstraint(["user_id"], ["users.id"], name="fk_notifications_user_id_users",
                                ondelete="CASCADE"),
        sa.CheckConstraint("kind IN ('kudos_received', 'achievement_earned', 'leaderboard_published')",
                           name="ck_notifications_kind"),
    )
    op.create_index("idx_notifications_user_created", "notifications", ["user_id", "created_at"])
    op.create_table(
        "event_leaderboards",
        sa.Column("id", UUID, nullable=False, server_default=GEN),
        sa.Column("field_id", UUID, nullable=False),
        sa.Column("title", sa.String(80), nullable=False),
        sa.Column("metrics", postgresql.JSONB(), nullable=False),
        sa.Column("starts_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("ends_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("scheduled_game_id", UUID, nullable=True),
        sa.Column("public", sa.Boolean(), nullable=False, server_default=sa.text("false")),
        sa.Column("created_by", UUID, nullable=True),
        sa.Column("published_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("frozen_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("hidden_count", sa.Integer(), nullable=False, server_default="0"),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False, server_default=NOW),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False, server_default=NOW),
        sa.PrimaryKeyConstraint("id", name="pk_event_leaderboards"),
        sa.ForeignKeyConstraint(["field_id"], ["fields.id"], name="fk_event_leaderboards_field_id_fields",
                                ondelete="CASCADE"),
        sa.ForeignKeyConstraint(["scheduled_game_id"], ["scheduled_games.id"],
                                name="fk_event_leaderboards_scheduled_game_id_scheduled_games", ondelete="SET NULL"),
        sa.ForeignKeyConstraint(["created_by"], ["users.id"], name="fk_event_leaderboards_created_by_users",
                                ondelete="SET NULL"),
        sa.CheckConstraint("ends_at > starts_at", name="ck_event_leaderboards_period"),
        sa.CheckConstraint("char_length(title) BETWEEN 1 AND 80", name="ck_event_leaderboards_title_length"),
        sa.CheckConstraint("hidden_count >= 0", name="ck_event_leaderboards_hidden_count"),
    )
    op.create_index("idx_event_leaderboards_field", "event_leaderboards", ["field_id", "starts_at"])
    op.create_table(
        "event_leaderboard_rows",
        sa.Column("board_id", UUID, nullable=False),
        sa.Column("user_id", UUID, nullable=False),
        sa.Column("values", postgresql.JSONB(), nullable=False, server_default=sa.text("'{}'::jsonb")),
        sa.Column("rank", sa.Integer(), nullable=True),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False, server_default=NOW),
        sa.PrimaryKeyConstraint("board_id", "user_id", name="pk_event_leaderboard_rows"),
        sa.ForeignKeyConstraint(["board_id"], ["event_leaderboards.id"],
                                name="fk_event_leaderboard_rows_board_id_event_leaderboards", ondelete="CASCADE"),
        sa.ForeignKeyConstraint(["user_id"], ["users.id"], name="fk_event_leaderboard_rows_user_id_users",
                                ondelete="CASCADE"),
        sa.CheckConstraint("rank IS NULL OR rank >= 1", name="ck_event_leaderboard_rows_rank"),
    )
    op.create_index("idx_event_leaderboard_rows_user", "event_leaderboard_rows", ["user_id"])


def downgrade() -> None:
    op.drop_table("event_leaderboard_rows")
    op.drop_table("event_leaderboards")
    op.drop_table("notifications")
    op.drop_table("kudos")
