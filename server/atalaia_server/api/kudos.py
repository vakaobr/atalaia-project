# SPDX-FileCopyrightText: 2026 The Atalaia contributors
# SPDX-License-Identifier: AGPL-3.0-or-later
"""Kudos and the notification inbox on the site server (increment 12 of RFC 0000; PRF-27, PRF-28, KUD-*).

    GET  /api/v1/games/{game}/kudos-candidates   Bearer   the accounts that played this game, show a call sign and accept
                                                          kudos, with ``given`` and whether the window is ``open``; 403
                                                          ``not_in_game`` for a game the caller did not play (or none),
                                                          404 ``kudos_disabled``
    POST /api/v1/games/{game}/kudos/{user}       Bearer   one kudos, no body, no text: 201; 403 ``not_in_game`` (also for
                                                          a player who is no account, shows no call sign or does not accept
                                                          kudos), ``kudos_give_off``, ``call_sign_required``; 409
                                                          ``kudos_given``, ``game_not_ended``; 410 ``kudos_window_closed``
                                                          (7 days after the game); 422 ``kudos_self``
    GET  /api/v1/me/kudos                        Bearer   kudos received and given, with the other side's call sign
    GET  /api/v1/me/notifications?lang=&limit=   Bearer   the inbox: kudos received, achievements earned, leaderboards
                                                          published; ``unread`` counts the unread ones
    POST /api/v1/me/notifications/read           Bearer   ``{ids?: [...]}`` (none: all); the answer is the unread count

The inbox is read by the app when it opens and every 15 minutes while it is open; the phone shows a local notification.
There is no push. Another account's notification or kudos id is as good as none.
"""

from __future__ import annotations

import uuid
from typing import Optional

from fastapi import APIRouter, Depends, HTTPException, Query, Request
from fastapi.responses import JSONResponse
from pydantic import Field
from sqlalchemy.ext.asyncio import AsyncSession

from ..audit import record
from ..auth import Principal, current_principal
from ..db import get_session
from ..services import kudos as svc
from ..services import leaderboards, notifications
from .auth import NO_STORE, Strict

router = APIRouter(prefix="/api/v1", tags=["kudos"])


class ReadIn(Strict):
    ids: Optional[list[uuid.UUID]] = Field(default=None, max_length=500)


def problem(exc: svc.KudosError) -> HTTPException:
    return HTTPException(exc.status, exc.code)


@router.get("/games/{game_id}/kudos-candidates")
async def candidates(game_id: uuid.UUID, principal: Principal = Depends(current_principal),
                     db: AsyncSession = Depends(get_session)) -> JSONResponse:
    try:
        answer = await svc.candidates_json(db, game_id, principal.user.id)
    except svc.KudosError as exc:
        raise problem(exc) from None
    return JSONResponse(answer, headers=NO_STORE)


@router.post("/games/{game_id}/kudos/{user_id}", status_code=201)
async def give_kudos(game_id: uuid.UUID, user_id: uuid.UUID, request: Request,
                     principal: Principal = Depends(current_principal),
                     db: AsyncSession = Depends(get_session)) -> JSONResponse:
    try:
        answer = await svc.give(db, game_id, principal.user.id, user_id)
    except svc.KudosError as exc:
        await db.rollback()
        raise problem(exc) from None
    await leaderboards.refresh_for_user(db, user_id)  # the receiver's kudos_received on the live boards
    record(db, "kudos_given", request, user_id=principal.user.id, resource="kudos",
           resource_id=uuid.UUID(answer["id"]), details={"game": str(game_id)})  # ids only, never a call sign
    await db.commit()
    return JSONResponse(answer, status_code=201, headers=NO_STORE)


@router.get("/me/kudos")
async def my_kudos(principal: Principal = Depends(current_principal),
                   db: AsyncSession = Depends(get_session)) -> JSONResponse:
    return JSONResponse(await svc.mine_json(db, principal.user.id), headers=NO_STORE)


@router.get("/me/notifications")
async def inbox(lang: Optional[str] = Query(default=None, max_length=16),
                limit: int = Query(default=notifications.DEFAULT_LIMIT, ge=1, le=notifications.MAX_LIMIT),
                principal: Principal = Depends(current_principal),
                db: AsyncSession = Depends(get_session)) -> JSONResponse:
    return JSONResponse(await notifications.inbox_json(db, principal.user.id, lang, limit), headers=NO_STORE)


@router.post("/me/notifications/read")
async def read(body: Optional[ReadIn] = None, principal: Principal = Depends(current_principal),
               db: AsyncSession = Depends(get_session)) -> JSONResponse:
    left = await notifications.mark_read(db, principal.user.id, body.ids if body else None)
    await db.commit()
    return JSONResponse({"unread": left}, headers=NO_STORE)
