# SPDX-FileCopyrightText: 2026 The Atalaia contributors
# SPDX-License-Identifier: AGPL-3.0-or-later
"""The in-app inbox (increment 12 of RFC 0000; PRF-28, KUD-*): kudos received, an achievement earned, a leaderboard
published. The app reads it when it opens and every 15 minutes while it is open and online, and shows a local
notification; **there is no push** (no FCM, no APNs: no sender key, no third-party server). A row's ``payload`` holds
ids only; a call sign, an achievement's name or a board's title is looked up when the inbox is read, so a cleared call
sign or a deleted board leaves no name behind. Kept 90 days (``personal_data.purge``).
"""

from __future__ import annotations

import uuid
from datetime import datetime, timezone
from typing import Any, Optional

from sqlalchemy import func, select, update
from sqlalchemy.ext.asyncio import AsyncSession

from .. import achievements
from ..kudos_models import EventLeaderboard, Kudos, Notification
from ..profile_models import PlayerProfile

DEFAULT_LIMIT, MAX_LIMIT = 50, 200


def notify(db: AsyncSession, user_id: uuid.UUID, kind: str, payload: dict[str, Any]) -> Notification:
    """Adds one inbox row (in the caller's transaction)."""
    row = Notification(user_id=user_id, kind=kind, payload=payload)
    db.add(row)
    return row


def _iso(value: Optional[datetime]) -> Optional[str]:
    return value.isoformat() if value else None


async def unread(db: AsyncSession, user_id: uuid.UUID) -> int:
    return int(await db.scalar(select(func.count()).select_from(Notification).where(
        Notification.user_id == user_id, Notification.read_at.is_(None))) or 0)


async def _text(db: AsyncSession, row: Notification, code: str) -> dict[str, Any]:
    """What the app shows next to the kind: looked up now, never stored."""
    p = row.payload if isinstance(row.payload, dict) else {}
    if row.kind == "kudos_received":
        giver = None
        try:
            kid = uuid.UUID(str(p.get("kudos")))
        except ValueError:
            kid = None
        if kid is not None:
            giver = await db.scalar(select(PlayerProfile.call_sign).join(Kudos, Kudos.giver == PlayerProfile.user_id)
                                    .where(Kudos.id == kid, Kudos.receiver == row.user_id))
        return {"call_sign": giver}
    if row.kind == "achievement_earned":
        found = achievements.BY_ID.get(str(p.get("achievement_id")))
        return {"achievement": achievements.text(found, code)[0] if found else None}
    if row.kind == "leaderboard_published":
        title = None
        try:
            bid = uuid.UUID(str(p.get("board")))
        except ValueError:
            bid = None
        if bid is not None:
            title = await db.scalar(select(EventLeaderboard.title).where(EventLeaderboard.id == bid))
        return {"board": title}
    return {}


async def inbox_json(db: AsyncSession, user_id: uuid.UUID, lang: Optional[str], limit: int) -> dict[str, Any]:
    code = achievements.language(lang)
    limit = max(1, min(limit, MAX_LIMIT))
    rows = list(await db.scalars(select(Notification).where(Notification.user_id == user_id)
                                 .order_by(Notification.created_at.desc(), Notification.id.desc()).limit(limit)))
    items = [{"id": str(r.id), "kind": r.kind, "payload": r.payload, "created_at": _iso(r.created_at),
              "read_at": _iso(r.read_at), "text": await _text(db, r, code)} for r in rows]
    return {"unread": await unread(db, user_id), "notifications": items}


async def mark_read(db: AsyncSession, user_id: uuid.UUID, ids: Optional[list[uuid.UUID]]) -> int:
    """Marks the account's own notifications read (all of them without ``ids``); the kudos they announce are seen too.
    Another account's id is ignored. Returns the unread count left."""
    now = datetime.now(timezone.utc)
    query = select(Notification).where(Notification.user_id == user_id, Notification.read_at.is_(None))
    if ids:
        query = query.where(Notification.id.in_(ids))
    for row in list(await db.scalars(query)):
        row.read_at = now
        if row.kind == "kudos_received" and isinstance(row.payload, dict):
            try:
                kid = uuid.UUID(str(row.payload.get("kudos")))
            except ValueError:
                continue
            await db.execute(update(Kudos).where(Kudos.id == kid, Kudos.receiver == user_id,
                                                 Kudos.seen_at.is_(None)).values(seen_at=now))
    await db.flush()
    return await unread(db, user_id)
