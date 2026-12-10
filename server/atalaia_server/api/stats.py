# SPDX-FileCopyrightText: 2026 The Atalaia contributors
# SPDX-License-Identifier: AGPL-3.0-or-later
"""The player's lifetime stats and achievements on the site server (increment 11 of RFC 0000; PRF-22 to PRF-25, STS-*).

    GET  /api/v1/me/stats                     Bearer   the counters, counted from ended games' recorded events only
    POST /api/v1/me/stats/reset               Bearer   zero them (achievements stay); audit ``stats_reset``
    GET  /api/v1/me/achievements?lang=        Bearer   the whole catalogue, in ``lang`` (pt, en, de, zh-tw), with what is
                                                       earned, its progress and whether the player hides it
    GET  /api/v1/profiles/{user}/achievements?lang=
                                              Bearer   another player's shown achievements: any signed-in account of this
                                                       server, only while that profile shows a call sign, never the ones
                                                       the player hides (404 ``profile_not_found`` otherwise)

Stats are the player's own: no endpoint shows another account's counters (leaderboards are increment 12). Nothing a
player noted down on the phone is counted: the counters come from the synced events of ended games.
"""

from __future__ import annotations

import uuid
from typing import Optional

from fastapi import APIRouter, Depends, HTTPException, Query, Request
from fastapi.responses import JSONResponse
from sqlalchemy.ext.asyncio import AsyncSession

from ..audit import record
from ..auth import Principal, current_principal
from ..db import get_session
from ..services import profile as profile_svc
from ..services import stats as svc
from .auth import NO_STORE

router = APIRouter(prefix="/api/v1", tags=["stats"])


@router.get("/me/stats")
async def get_stats(principal: Principal = Depends(current_principal),
                    db: AsyncSession = Depends(get_session)) -> JSONResponse:
    return JSONResponse(await svc.stats_json(db, principal.user.id), headers=NO_STORE)


@router.post("/me/stats/reset")
async def reset_stats(request: Request, principal: Principal = Depends(current_principal),
                      db: AsyncSession = Depends(get_session)) -> JSONResponse:
    answer = await svc.reset(db, principal.user.id)
    record(db, "stats_reset", request, user_id=principal.user.id, resource="user", resource_id=principal.user.id)
    await db.commit()
    return JSONResponse(answer, headers=NO_STORE)


@router.get("/me/achievements")
async def get_achievements(lang: Optional[str] = Query(default=None, max_length=16),
                           principal: Principal = Depends(current_principal),
                           db: AsyncSession = Depends(get_session)) -> JSONResponse:
    profile = await profile_svc.row(db, principal.user.id)
    hidden = list(profile.hidden_achievements) if profile else []
    return JSONResponse(await svc.achievements_json(db, principal.user.id, lang, hidden, own=True), headers=NO_STORE)


@router.get("/profiles/{user_id}/achievements")
async def get_shown_achievements(user_id: uuid.UUID, lang: Optional[str] = Query(default=None, max_length=16),
                                 principal: Principal = Depends(current_principal),
                                 db: AsyncSession = Depends(get_session)) -> JSONResponse:
    """The profile's rule (``GET /profiles/{user}/photo``): another account's profile exists for a signed-in account
    only while it shows a call sign; the player's own is always there."""
    profile = await profile_svc.row(db, user_id)
    if user_id == principal.user.id:
        hidden = list(profile.hidden_achievements) if profile else []
        return JSONResponse(await svc.achievements_json(db, user_id, lang, hidden, own=False), headers=NO_STORE)
    if profile is None or profile.call_sign is None:
        raise HTTPException(404, "profile_not_found")
    return JSONResponse(await svc.achievements_json(db, user_id, lang, list(profile.hidden_achievements), own=False),
                        headers=NO_STORE)
