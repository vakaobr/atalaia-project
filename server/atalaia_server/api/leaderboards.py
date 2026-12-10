# SPDX-FileCopyrightText: 2026 The Atalaia contributors
# SPDX-License-Identifier: AGPL-3.0-or-later
"""Event leaderboards on the site server (increment 12 of RFC 0000; PRF-24, KUD-*).

    GET    /api/v1/fields/{field}/leaderboards   Bearer   the field's published boards (the field's ``admin`` and ``gm``
                                                          also see the unpublished ones); ``enabled`` is false when the
                                                          field switched leaderboards off (no boards then)
    GET    /api/v1/leaderboards/{id}             Bearer   one board with its rows: rank, call sign, the metric values and
                                                          ``you``; ``hidden_count``: accounts that played in the period and
                                                          chose not to appear. Any signed-in account of this server
    GET    /api/v1/public/leaderboards/{id}      none     the same for a board staff made ``public``: call signs and
                                                          numbers only, no user id, no photo, ever
    POST   /api/v1/fields/{field}/leaderboards   Bearer   the field's ``admin`` or ``gm``: {title, metrics (1-4), starts_at,
                                                          ends_at or scheduled_game_id, public?, publish?}
    PATCH  /api/v1/leaderboards/{id}             Bearer   title, public, published, and (while live) metrics and period
    DELETE /api/v1/leaderboards/{id}             Bearer   the board and its rows

Rows come from the recorded counts of ended games and from nobody else: only accounts that opted in and show a call sign,
never a self-reported entry, never a player without an account (``services/leaderboards.py``). A board is frozen when a
game in its period is purged; staff can still retitle, publish or delete it.
"""

from __future__ import annotations

import uuid
from datetime import datetime
from typing import Optional

from fastapi import APIRouter, Depends, HTTPException, Request
from fastapi.responses import JSONResponse, Response
from pydantic import Field
from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession

from ..audit import record
from ..auth import Principal, current_principal, require_field_role
from ..db import get_session
from ..kudos_models import TITLE_MAX, EventLeaderboard
from ..models import Field as FieldRow
from ..services import leaderboards as svc
from .auth import NO_STORE, Strict

router = APIRouter(prefix="/api/v1", tags=["leaderboards"])


class BoardIn(Strict):
    title: str = Field(min_length=1, max_length=TITLE_MAX)
    metrics: list[str] = Field(min_length=1, max_length=svc.MAX_METRICS)
    starts_at: Optional[datetime] = None
    ends_at: Optional[datetime] = None
    scheduled_game_id: Optional[uuid.UUID] = None
    public: bool = False
    publish: bool = False


class BoardPatch(Strict):
    title: Optional[str] = Field(default=None, min_length=1, max_length=TITLE_MAX)
    metrics: Optional[list[str]] = Field(default=None, min_length=1, max_length=svc.MAX_METRICS)
    starts_at: Optional[datetime] = None
    ends_at: Optional[datetime] = None
    public: Optional[bool] = None
    published: Optional[bool] = None


def problem(exc: svc.BoardError) -> HTTPException:
    return HTTPException(exc.status, exc.code)


def is_staff(principal: Principal, field_id: uuid.UUID) -> bool:
    return principal.is_server_admin or principal.has_field_role(field_id, ("admin", "gm"))


async def _board(db: AsyncSession, board_id: uuid.UUID, lock: bool = False) -> EventLeaderboard:
    query = select(EventLeaderboard).where(EventLeaderboard.id == board_id)
    board = await db.scalar(query.with_for_update() if lock else query)
    if board is None:
        raise HTTPException(404, "board_not_found")
    return board


async def _field_or_404(db: AsyncSession, field_id: uuid.UUID) -> None:
    if await db.scalar(select(FieldRow.id).where(FieldRow.id == field_id)) is None:
        raise HTTPException(404, "field_not_found")


@router.get("/fields/{field_id}/leaderboards")
async def list_boards(field_id: uuid.UUID, principal: Principal = Depends(current_principal),
                      db: AsyncSession = Depends(get_session)) -> JSONResponse:
    await _field_or_404(db, field_id)
    staff = is_staff(principal, field_id)
    enabled = await svc.settings_enabled(db, field_id)
    query = select(EventLeaderboard).where(EventLeaderboard.field_id == field_id).order_by(
        EventLeaderboard.starts_at.desc(), EventLeaderboard.id)
    if not staff:
        query = query.where(EventLeaderboard.published_at.is_not(None))
    boards = list(await db.scalars(query)) if enabled or staff else []
    return JSONResponse({"enabled": enabled, "boards": [svc.board_json(b) for b in boards]}, headers=NO_STORE)


@router.get("/leaderboards/{board_id}")
async def get_board(board_id: uuid.UUID, principal: Principal = Depends(current_principal),
                    db: AsyncSession = Depends(get_session)) -> JSONResponse:
    board = await _board(db, board_id)
    if not is_staff(principal, board.field_id) and (
            board.published_at is None or not await svc.settings_enabled(db, board.field_id)):
        raise HTTPException(404, "board_not_found")  # an unpublished board does not exist for a player
    return JSONResponse(await svc.rows_json(db, board, principal.user.id), headers=NO_STORE)


@router.get("/public/leaderboards/{board_id}")
async def get_public_board(board_id: uuid.UUID, db: AsyncSession = Depends(get_session)) -> JSONResponse:
    board = await _board(db, board_id)
    if not board.public or board.published_at is None or not await svc.settings_enabled(db, board.field_id):
        raise HTTPException(404, "board_not_found")
    return JSONResponse(await svc.rows_json(db, board, None, public=True),
                        headers={"Cache-Control": "no-store", "X-Content-Type-Options": "nosniff"})


@router.post("/fields/{field_id}/leaderboards", status_code=201)
async def create_board(field_id: uuid.UUID, body: BoardIn, request: Request,
                       principal: Principal = Depends(current_principal),
                       db: AsyncSession = Depends(get_session)) -> JSONResponse:
    require_field_role(principal, field_id, "admin", "gm")
    await _field_or_404(db, field_id)
    try:
        if not await svc.settings_enabled(db, field_id):
            raise svc.BoardError(409, "leaderboards_disabled")
        metrics = svc.check_metrics(body.metrics)
        starts, ends = body.starts_at, body.ends_at
        if body.scheduled_game_id is not None:
            default = await svc.scheduled_period(db, field_id, body.scheduled_game_id)
            starts, ends = starts or default[0], ends or default[1]
        if starts is None or ends is None or starts.tzinfo is None or ends.tzinfo is None:
            raise svc.BoardError(422, "bad_period")
        svc.check_period(starts, ends)
        count = await db.scalar(select(func.count()).select_from(EventLeaderboard).where(
            EventLeaderboard.field_id == field_id))
        if (count or 0) >= svc.MAX_BOARDS_PER_FIELD:
            raise svc.BoardError(409, "too_many_boards")
    except svc.BoardError as exc:
        raise problem(exc) from None
    board = EventLeaderboard(field_id=field_id, title=body.title.strip(), metrics=metrics, starts_at=starts,
                             ends_at=ends, scheduled_game_id=body.scheduled_game_id, public=body.public,
                             created_by=principal.user.id)
    if not board.title:
        raise HTTPException(422, "bad_title")
    db.add(board)
    await db.flush()
    await svc.refresh(db, board)
    if body.publish:
        board.published_at = func.now()
        await db.flush()
        await db.refresh(board)
        await svc.announce(db, board)
    record(db, "leaderboard_created", request, user_id=principal.user.id, resource="leaderboard",
           resource_id=board.id, details={"field": str(field_id), "metrics": metrics, "published": body.publish})
    await db.flush()
    await db.refresh(board)
    answer = await svc.rows_json(db, board, principal.user.id)
    await db.commit()
    return JSONResponse(answer, status_code=201, headers=NO_STORE)


@router.patch("/leaderboards/{board_id}")
async def patch_board(board_id: uuid.UUID, body: BoardPatch, request: Request,
                      principal: Principal = Depends(current_principal),
                      db: AsyncSession = Depends(get_session)) -> JSONResponse:
    sent = body.model_fields_set
    if not sent:
        raise HTTPException(422, "nothing_to_change")
    board = await _board(db, board_id, lock=True)
    require_field_role(principal, board.field_id, "admin", "gm")
    recompute, announce = False, False
    try:
        if "title" in sent:
            if body.title is None or not body.title.strip():
                raise HTTPException(422, "bad_title")
            board.title = body.title.strip()
        if sent & {"metrics", "starts_at", "ends_at"}:
            if board.frozen_at is not None:
                raise svc.BoardError(409, "board_frozen")  # its games are gone: the numbers cannot change
            if "metrics" in sent:
                board.metrics, recompute = svc.check_metrics(body.metrics or []), True
            starts, ends = body.starts_at or board.starts_at, body.ends_at or board.ends_at
            if starts.tzinfo is None or ends.tzinfo is None:
                raise svc.BoardError(422, "bad_period")
            svc.check_period(starts, ends)
            if (starts, ends) != (board.starts_at, board.ends_at):
                board.starts_at, board.ends_at, recompute = starts, ends, True
        if "public" in sent and body.public is not None:
            board.public = body.public
        if "published" in sent and body.published is not None:
            if body.published and board.published_at is None:
                if not await svc.settings_enabled(db, board.field_id):
                    raise svc.BoardError(409, "leaderboards_disabled")
                board.published_at, announce = func.now(), True
            elif not body.published:
                board.published_at = None
    except svc.BoardError as exc:
        await db.rollback()
        raise problem(exc) from None
    await db.flush()
    await db.refresh(board)
    if recompute:
        await svc.refresh(db, board)
    if announce:
        await svc.announce(db, board)
    record(db, "leaderboard_updated", request, user_id=principal.user.id, resource="leaderboard",
           resource_id=board.id, details={"changed": sorted(sent)})
    await db.flush()
    await db.refresh(board)
    answer = await svc.rows_json(db, board, principal.user.id)
    await db.commit()
    return JSONResponse(answer, headers=NO_STORE)


@router.delete("/leaderboards/{board_id}", status_code=204)
async def delete_board(board_id: uuid.UUID, request: Request, principal: Principal = Depends(current_principal),
                       db: AsyncSession = Depends(get_session)) -> Response:
    board = await _board(db, board_id, lock=True)
    require_field_role(principal, board.field_id, "admin", "gm")
    record(db, "leaderboard_deleted", request, user_id=principal.user.id, resource="leaderboard",
           resource_id=board.id, details={"field": str(board.field_id)})
    await db.delete(board)
    await db.commit()
    return Response(status_code=204, headers=NO_STORE)
