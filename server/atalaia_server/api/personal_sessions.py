# SPDX-FileCopyrightText: 2026 The Atalaia contributors
# SPDX-License-Identifier: AGPL-3.0-or-later
"""The player's game sessions and tracks on the site server (increment 10 of RFC 0000; PRF-21, TRK-*, UPL-*).

    POST   /api/v1/me/sessions                  Bearer   the session (summary, entries; never the track): 201 when new,
                                                         200 when the phone's ``local_id`` is already there (a retry
                                                         or an update); 422 ``session_too_old``, ``bad_time``,
                                                         ``bad_entry``, ``too_many_entries``; 409 ``too_many_sessions``
    GET    /api/v1/me/sessions                  Bearer   the account's sessions, without entries (a game that synced
                                                         since is matched now)
    GET    /api/v1/me/sessions/{id}             Bearer   one session, with its entries
    DELETE /api/v1/me/sessions/{id}             Bearer   the session and its track
    PUT    /api/v1/me/sessions/{id}/track       Bearer   {points: [...]}, at most 2 MiB (413 ``body_too_large``) and
                                                         20,000 points: the player's own action, never automatic
    DELETE /api/v1/me/sessions/{id}/track       Bearer   only the track
    GET    /api/v1/fields/{field}/profile-settings
    PUT    /api/v1/fields/{field}/profile-settings
                                                Bearer   the field's ``admin`` or ``gm`` (TOTP session) read, the
                                                         ``admin`` sets ``personal_retention_days`` (30-3653)

Only the account's own sessions exist for it (another account's id is a 404). No staff endpoint, page or export
shows a session or a track other than the field's data export (``field_export.py``), as the privacy notice says.
The audit log records that an upload or a deletion happened and how many entries or points, never a name, a
coordinate or an entry.
"""

from __future__ import annotations

import uuid
from datetime import datetime, timezone
from typing import Any, Literal, Optional

from fastapi import APIRouter, Depends, HTTPException, Request
from fastapi.responses import JSONResponse, Response
from pydantic import Field
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from ..audit import record
from ..auth import Principal, current_principal, require_field_role
from ..db import get_session
from ..models import Field as FieldRow
from ..profile_models import FieldProfileSettings, PersonalSession
from ..services import personal_sessions as svc
from .auth import NO_STORE, Strict

router = APIRouter(prefix="/api/v1", tags=["personal-sessions"])


class EntryIn(Strict):
    kind: Literal["recorded", "self"]
    type: str = Field(min_length=1, max_length=64, pattern=r"^[A-Za-z0-9_.:-]+$")
    at: int = Field(ge=0, le=4_102_444_800_000)
    game_ms: Optional[int] = Field(default=None, ge=0, le=2_000_000_000)
    team: Optional[str] = Field(default=None, max_length=32)
    node: Optional[int] = Field(default=None, ge=0, le=65535)
    data: dict[str, Any] = Field(default_factory=dict)
    note: Optional[str] = Field(default=None, max_length=200)


class SessionIn(Strict):
    local_id: uuid.UUID
    started_at: datetime
    ended_at: Optional[datetime] = None
    title: Optional[str] = Field(default=None, max_length=60)
    game_radio_id: Optional[int] = Field(default=None, ge=0, le=65535)
    # The field identity the phone used in the game: only for the matching, never stored.
    player_id: Optional[str] = Field(default=None, max_length=64)
    summary: dict[str, Any] = Field(default_factory=dict)
    entries: list[EntryIn] = Field(default_factory=list)  # the counts are checked by the service (422 too_many_entries)


class TrackIn(Strict):
    points: list[dict[str, Any]] = Field(max_length=svc.MAX_TRACK_POINTS)


class SettingsIn(Strict):
    personal_retention_days: Optional[int] = Field(default=None, ge=30, le=3653)
    kudos_enabled: Optional[bool] = None  # the field's switch for kudos (RFC 0000 increment 12; on by default)
    leaderboards_enabled: Optional[bool] = None  # and for event leaderboards (on by default)


def problem(exc: svc.SessionError) -> HTTPException:
    return HTTPException(exc.status, exc.code)


async def own(db: AsyncSession, principal: Principal, session_id: uuid.UUID) -> PersonalSession:
    row = await svc.get(db, principal.user.id, session_id)
    if row is None:
        raise HTTPException(404, "session_not_found")
    return row


@router.post("/me/sessions")
async def upload_session(body: SessionIn, request: Request, principal: Principal = Depends(current_principal),
                         db: AsyncSession = Depends(get_session)) -> JSONResponse:
    data = body.model_dump(exclude_unset=True)
    data.setdefault("summary", {})
    data["entries"] = [e.model_dump(exclude_none=True) for e in body.entries]
    try:
        row, created = await svc.save(db, principal.user.id, data, datetime.now(timezone.utc))
    except svc.SessionError as exc:
        await db.rollback()
        raise problem(exc) from None
    record(db, "personal_session_uploaded", request, user_id=principal.user.id, resource="personal_session",
           resource_id=row.id, details={"entries": len(data["entries"]), "matched": row.game is not None,
                                        "created": created})
    answer = await svc.session_json(db, row, entries=False)
    await db.commit()
    return JSONResponse(answer, status_code=201 if created else 200, headers=NO_STORE)


@router.get("/me/sessions")
async def list_sessions(principal: Principal = Depends(current_principal),
                        db: AsyncSession = Depends(get_session)) -> JSONResponse:
    answer = {"sessions": await svc.list_json(db, principal.user.id)}
    await db.commit()  # a late match is kept
    return JSONResponse(answer, headers=NO_STORE)


@router.get("/me/sessions/{session_id}")
async def get_session_(session_id: uuid.UUID, principal: Principal = Depends(current_principal),
                       db: AsyncSession = Depends(get_session)) -> JSONResponse:
    row = await own(db, principal, session_id)
    await svc.rematch(db, row)
    answer = await svc.session_json(db, row, entries=True)
    await db.commit()
    return JSONResponse(answer, headers=NO_STORE)


@router.delete("/me/sessions/{session_id}", status_code=204)
async def delete_session(session_id: uuid.UUID, request: Request, principal: Principal = Depends(current_principal),
                         db: AsyncSession = Depends(get_session)) -> Response:
    row = await own(db, principal, session_id)
    await db.delete(row)
    record(db, "personal_session_deleted", request, user_id=principal.user.id, resource="personal_session",
           resource_id=session_id)
    await db.commit()
    return Response(status_code=204, headers=NO_STORE)


@router.put("/me/sessions/{session_id}/track")
async def put_track(session_id: uuid.UUID, body: TrackIn, request: Request,
                    principal: Principal = Depends(current_principal),
                    db: AsyncSession = Depends(get_session)) -> JSONResponse:
    row = await own(db, principal, session_id)
    try:
        points = svc.check_points(body.points)
    except svc.SessionError as exc:
        raise problem(exc) from None
    track = await svc.save_track(db, row.id, points)
    record(db, "personal_track_uploaded", request, user_id=principal.user.id, resource="personal_session",
           resource_id=row.id, details={"points": len(points)})  # how many, never where
    answer = {"point_count": track.point_count, "uploaded_at": track.uploaded_at.isoformat()}
    await db.commit()
    return JSONResponse(answer, headers=NO_STORE)


@router.delete("/me/sessions/{session_id}/track", status_code=204)
async def delete_track(session_id: uuid.UUID, request: Request, principal: Principal = Depends(current_principal),
                       db: AsyncSession = Depends(get_session)) -> Response:
    row = await own(db, principal, session_id)
    if await svc.delete_track(db, row.id):
        record(db, "personal_track_deleted", request, user_id=principal.user.id, resource="personal_session",
               resource_id=row.id)
    await db.commit()
    return Response(status_code=204, headers=NO_STORE)


async def settings_json(db: AsyncSession, field_id: uuid.UUID) -> dict[str, Any]:
    row = await db.get(FieldProfileSettings, field_id)
    return {"field_id": str(field_id),
            "personal_retention_days": row.personal_retention_days if row else svc.DEFAULT_PERSONAL_RETENTION_DAYS,
            "kudos_enabled": row.kudos_enabled if row else True,
            "leaderboards_enabled": row.leaderboards_enabled if row else True,
            "default": row is None}


async def field_or_404(db: AsyncSession, field_id: uuid.UUID) -> None:
    if await db.scalar(select(FieldRow.id).where(FieldRow.id == field_id)) is None:
        raise HTTPException(404, "field_not_found")


@router.get("/fields/{field_id}/profile-settings")
async def get_settings(field_id: uuid.UUID, principal: Principal = Depends(current_principal),
                       db: AsyncSession = Depends(get_session)) -> JSONResponse:
    require_field_role(principal, field_id, "admin", "gm")
    await field_or_404(db, field_id)
    return JSONResponse(await settings_json(db, field_id), headers=NO_STORE)


@router.put("/fields/{field_id}/profile-settings")
async def put_settings(field_id: uuid.UUID, body: SettingsIn, request: Request,
                       principal: Principal = Depends(current_principal),
                       db: AsyncSession = Depends(get_session)) -> JSONResponse:
    require_field_role(principal, field_id, "admin")
    await field_or_404(db, field_id)
    sent = body.model_fields_set
    if not sent or any(getattr(body, name) is None for name in sent):
        raise HTTPException(422, "nothing_to_change")
    row = await db.get(FieldProfileSettings, field_id)
    if row is None:
        row = FieldProfileSettings(field_id=field_id)
        db.add(row)
    for name in sent:
        setattr(row, name, getattr(body, name))
    record(db, "profile_settings_updated", request, user_id=principal.user.id, resource="field",
           resource_id=field_id, details={name: getattr(body, name) for name in sorted(sent)})
    await db.flush()
    answer = await settings_json(db, field_id)
    await db.commit()
    return JSONResponse(answer, headers=NO_STORE)
