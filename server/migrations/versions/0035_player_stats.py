# SPDX-FileCopyrightText: 2026 The Atalaia contributors
# SPDX-License-Identifier: AGPL-3.0-or-later
"""The player's lifetime stats and achievements (increment 11 of RFC 0000; PRF-22, PRF-23, PRF-25, STS-*).

Revision ID: 0035_player_stats
Revises: 0034_personal_sessions
Created: 2026-12-10

``player_stats``: one row per account, the counters counted from an ended game's synced events (no game id, no event in
it: kept until the account is erased or the player resets it). ``player_stat_games``: the per-(account, game) ledger of
what each game added, deleted with its game at the history purge. ``player_achievements``: what the account earned, by
the catalogue's id; ``game`` is unlinked when that game goes. Nothing to backfill: games already synced are counted the
next time a batch for them arrives. The downgrade drops the three tables (and with them every counter and achievement).
"""

from __future__ import annotations

import sqlalchemy as sa
from alembic import op
from sqlalchemy.dialects import postgresql

revision = "0035_player_stats"
down_revision = "0034_personal_sessions"
branch_labels = None
depends_on = None

COUNTERS = (("games_played", sa.Integer), ("wins", sa.Integer), ("losses", sa.Integer), ("draws", sa.Integer),
            ("time_played_ms", sa.BigInteger), ("respawns", sa.Integer), ("heals_received", sa.Integer),
            ("tags_lost", sa.Integer), ("tags_recovered", sa.Integer), ("vip_extractions", sa.Integer),
            ("money_collected", sa.BigInteger), ("money_deposited", sa.BigInteger), ("chrono_passes", sa.Integer))
NOW = sa.text("now()")


def upgrade() -> None:
    parts: list[sa.schema.SchemaItem] = [sa.Column("user_id", postgresql.UUID(as_uuid=True), nullable=False)]
    parts += [sa.Column(name, kind(), nullable=False, server_default="0") for name, kind in COUNTERS]
    parts += [sa.Column("first_game_at", sa.DateTime(timezone=True), nullable=True),
              sa.Column("last_game_at", sa.DateTime(timezone=True), nullable=True),
              sa.Column("reset_at", sa.DateTime(timezone=True), nullable=True),
              sa.Column("created_at", sa.DateTime(timezone=True), nullable=False, server_default=NOW),
              sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False, server_default=NOW),
              sa.PrimaryKeyConstraint("user_id", name="pk_player_stats"),
              sa.ForeignKeyConstraint(["user_id"], ["users.id"], name="fk_player_stats_user_id_users",
                                      ondelete="CASCADE")]
    parts += [sa.CheckConstraint(f"{name} >= 0", name=f"ck_player_stats_{name}") for name, _ in COUNTERS]
    op.create_table("player_stats", *parts)
    op.create_table(
        "player_stat_games",
        sa.Column("user_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("game", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("contribution", postgresql.JSONB(), nullable=False, server_default=sa.text("'{}'::jsonb")),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False, server_default=NOW),
        sa.PrimaryKeyConstraint("user_id", "game", name="pk_player_stat_games"),
        sa.ForeignKeyConstraint(["user_id"], ["users.id"], name="fk_player_stat_games_user_id_users",
                                ondelete="CASCADE"),
        sa.ForeignKeyConstraint(["game"], ["games.id"], name="fk_player_stat_games_game_games", ondelete="CASCADE"),
    )
    op.create_table(
        "player_achievements",
        sa.Column("user_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("achievement_id", sa.String(64), nullable=False),
        sa.Column("earned_at", sa.DateTime(timezone=True), nullable=False, server_default=NOW),
        sa.Column("game", postgresql.UUID(as_uuid=True), nullable=True),
        sa.PrimaryKeyConstraint("user_id", "achievement_id", name="pk_player_achievements"),
        sa.ForeignKeyConstraint(["user_id"], ["users.id"], name="fk_player_achievements_user_id_users",
                                ondelete="CASCADE"),
        sa.ForeignKeyConstraint(["game"], ["games.id"], name="fk_player_achievements_game_games",
                                ondelete="SET NULL"),
    )


def downgrade() -> None:
    op.drop_table("player_achievements")
    op.drop_table("player_stat_games")
    op.drop_table("player_stats")
