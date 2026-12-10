# SPDX-FileCopyrightText: 2026 The Atalaia contributors
# SPDX-License-Identifier: AGPL-3.0-or-later
"""The player's profile (increment 9 of RFC 0000; decisions PRF-3 to PRF-5, PRO-*): call sign rules, the profile row,
the photo.

**Call sign** (PRF-3): 2 to 24 characters after Unicode NFKC normalisation; letters and digits of any script (and the
combining marks that belong to a letter), space, ``-``, ``_`` and ``.``; no leading or trailing space, no two spaces
in a row. Unique per site server (per field when hosted: each field is its own schema) by ``call_sign_key``: NFKC,
case-folded, then NFKC again, so ``Ana``, ``ANA`` and a full-width ``Ａｎａ`` are the same call sign. The text is kept
as the player typed it after NFKC. Look-alike letters of other scripts (a Cyrillic a for a Latin a) are *not* folded
together: that is open point PRO-4.

**Photo** (PRF-5): checked with the controller's ``images.py`` (PNG, JPEG or WebP, size, dimensions, metadata
stripped) under its own limits; kept in ``profile_photos``.
"""

from __future__ import annotations

import unicodedata
import uuid
from datetime import datetime, timezone
from typing import Any, Optional

from atalaia_controller import images
from sqlalchemy import delete, select
from sqlalchemy.dialects.postgresql import insert
from sqlalchemy.ext.asyncio import AsyncSession

from ..profile_models import CALL_SIGN_MAX, PlayerProfile, ProfilePhoto

CALL_SIGN_MIN = 2
CALL_SIGN_PUNCTUATION = "-_. "
MAX_HIDDEN = 200
MAX_ACHIEVEMENT_ID = 64

# A profile photo: up to 1 MiB (the phone downsizes it), 64 to 2048 pixels a side, not more than 2:1.
PHOTO = images.Limits("photo", 1024 * 1024, 64, 2048, 2.0)


class ProfileError(Exception):
    """A refusal with its HTTP status and code."""

    def __init__(self, status: int, code: str) -> None:
        super().__init__(code)
        self.status, self.code = status, code


def normalise(text: str) -> str:
    return unicodedata.normalize("NFKC", text)


def key_of(call_sign: str) -> str:
    """The text two call signs are compared by: NFKC, case-folded, NFKC again (as Unicode advises for identifiers)."""
    return unicodedata.normalize("NFKC", normalise(call_sign).casefold())


def check_call_sign(text: str) -> tuple[str, str]:
    """``(call_sign, key)`` of a typed call sign, or ``ProfileError(422, "bad_call_sign")``."""
    call_sign = normalise(text)
    if not CALL_SIGN_MIN <= len(call_sign) <= CALL_SIGN_MAX:
        raise ProfileError(422, "bad_call_sign")
    if call_sign != call_sign.strip(" ") or "  " in call_sign:
        raise ProfileError(422, "bad_call_sign")
    for index, ch in enumerate(call_sign):
        category = unicodedata.category(ch)
        if category.startswith("L") or category == "Nd" or ch in CALL_SIGN_PUNCTUATION:
            continue
        if category.startswith("M") and index > 0 and call_sign[index - 1] not in CALL_SIGN_PUNCTUATION:
            continue
        raise ProfileError(422, "bad_call_sign")
    key = key_of(call_sign)
    if len(key) > 96:
        raise ProfileError(422, "bad_call_sign")
    return call_sign, key


def check_hidden(value: list[str]) -> list[str]:
    seen: list[str] = []
    for item in value:
        if not item or len(item) > MAX_ACHIEVEMENT_ID or any(ord(c) < 32 for c in item):
            raise ProfileError(422, "bad_hidden_achievements")
        if item not in seen:
            seen.append(item)
    if len(seen) > MAX_HIDDEN:
        raise ProfileError(422, "bad_hidden_achievements")
    return seen


async def row(db: AsyncSession, user_id: uuid.UUID, lock: bool = False) -> Optional[PlayerProfile]:
    query = select(PlayerProfile).where(PlayerProfile.user_id == user_id)
    return await db.scalar(query.with_for_update() if lock else query)


async def ensure(db: AsyncSession, user_id: uuid.UUID) -> PlayerProfile:
    """The account's profile row, made (with the defaults) when it has none; the row is locked."""
    await db.execute(insert(PlayerProfile).values(user_id=user_id).on_conflict_do_nothing(index_elements=["user_id"]))
    profile = await row(db, user_id, lock=True)
    assert profile is not None
    await db.refresh(profile)
    return profile


async def call_sign_taken(db: AsyncSession, key: str, user_id: uuid.UUID) -> bool:
    other = await db.scalar(select(PlayerProfile.user_id).where(PlayerProfile.call_sign_key == key,
                                                                PlayerProfile.user_id != user_id))
    return other is not None


async def set_call_sign(db: AsyncSession, profile: PlayerProfile, text: Optional[str]) -> None:
    """Sets (or with ``None`` clears) the call sign; 409 ``call_sign_taken``. A new one ends a staff clearing's notice."""
    if text is None:
        profile.call_sign = profile.call_sign_key = None
        profile.leaderboard_opt_in = False  # no call sign, no public presence
        return
    call_sign, key = check_call_sign(text)
    if await call_sign_taken(db, key, profile.user_id):
        raise ProfileError(409, "call_sign_taken")
    profile.call_sign, profile.call_sign_key, profile.call_sign_cleared_at = call_sign, key, None


async def clear_by_staff(db: AsyncSession, user_id: uuid.UUID) -> bool:
    """Staff clear an offensive call sign (``call_sign_cleared`` in the audit log); False when there was none."""
    profile = await row(db, user_id, lock=True)
    if profile is None or profile.call_sign is None:
        return False
    profile.call_sign = profile.call_sign_key = None
    profile.leaderboard_opt_in = False
    profile.call_sign_cleared_at = datetime.now(timezone.utc)
    return True


async def photo_meta(db: AsyncSession, user_id: uuid.UUID) -> Optional[dict[str, Any]]:
    r = (await db.execute(select(ProfilePhoto.content_type, ProfilePhoto.width, ProfilePhoto.height,
                                 ProfilePhoto.bytes, ProfilePhoto.created_at)
                          .where(ProfilePhoto.user_id == user_id))).first()
    if r is None:
        return None
    return {"content_type": r[0], "width": r[1], "height": r[2], "bytes": r[3], "uploaded_at": r[4].isoformat()}


async def profile_json(db: AsyncSession, user_id: uuid.UUID) -> dict[str, Any]:
    """The account's own profile, as the API and the personal-data export give it (a profile never set has the defaults)."""
    p = await row(db, user_id)
    cleared = p.call_sign_cleared_at if p is not None else None
    return {"user_id": str(user_id), "call_sign": p.call_sign if p else None,
            "call_sign_cleared_at": cleared.isoformat() if cleared else None,
            "kudos_receive": p.kudos_receive if p else True, "kudos_give": p.kudos_give if p else True,
            "leaderboard_opt_in": p.leaderboard_opt_in if p else False,
            "hidden_achievements": list(p.hidden_achievements) if p else [],
            "photo": await photo_meta(db, user_id),
            "created_at": p.created_at.isoformat() if p else None,
            "updated_at": p.updated_at.isoformat() if p else None}


async def store_photo(db: AsyncSession, user_id: uuid.UUID, data: bytes, content_type: str) -> dict[str, Any]:
    """Checks a photo (``images.ImageError``: 413, 415 or 422) and keeps it, replacing the one there was."""
    checked = images.check(data, content_type, PHOTO)
    await ensure(db, user_id)
    await db.execute(delete(ProfilePhoto).where(ProfilePhoto.user_id == user_id))
    db.add(ProfilePhoto(user_id=user_id, content_type=checked.content_type, width=checked.width,
                        height=checked.height, bytes=len(checked.data), data=checked.data))
    await db.flush()
    meta = await photo_meta(db, user_id)
    assert meta is not None
    return meta
