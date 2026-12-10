# SPDX-FileCopyrightText: 2026 The Atalaia contributors
# SPDX-License-Identifier: AGPL-3.0-or-later
"""The player's profile on the site server (increment 9 of RFC 0000; decisions PRF-3 to PRF-5, PRO-*).

    GET    /api/v1/me/profile                Bearer   the account's profile: call sign, photo's details, the switches
    PATCH  /api/v1/me/profile                Bearer   {call_sign?, kudos_receive?, kudos_give?, leaderboard_opt_in?,
                                                      hidden_achievements?}: 409 ``call_sign_taken``, 422
                                                      ``bad_call_sign``; ``call_sign: null`` clears it
    PUT    /api/v1/me/profile/photo          Bearer   the image as the body (PNG, JPEG or WebP, at most 1 MiB), with
                                                      ``?acknowledged=true``: the player saw that a face is personal
                                                      data and that signed-in players of this server see the photo
    DELETE /api/v1/me/profile/photo          Bearer
    GET    /api/v1/profiles/{user}/photo     Bearer   another player's photo: any signed-in account of this server, and
                                                      only while that profile shows a call sign (404 otherwise)
    DELETE /api/v1/fields/{field}/profiles/{user}/call-sign
                                             Bearer   the field's ``admin`` clears an offensive call sign (audit log
                                                      ``call_sign_cleared``; the player is told on the account page)

The profile is for signed-in accounts of this server only (in hosted mode: of this field, whose schema holds
nothing of another's); public pages and leaderboards show call signs without photos. Photos are ``no-store``.
"""

from __future__ import annotations

import uuid
from typing import Optional

from atalaia_controller import images
from fastapi import APIRouter, Depends, HTTPException, Request
from fastapi.responses import JSONResponse, Response
from pydantic import Field
from sqlalchemy import delete, select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.ext.asyncio import AsyncSession

from ..audit import record
from ..auth import Principal, current_principal, require_field_role
from ..db import get_session
from ..models import User
from ..profile_models import PlayerProfile, ProfilePhoto
from ..services import leaderboards
from ..services import profile as svc
from .auth import NO_STORE, Strict

router = APIRouter(prefix="/api/v1", tags=["profile"])


class ProfileIn(Strict):
    call_sign: Optional[str] = Field(default=None, max_length=200)
    kudos_receive: Optional[bool] = None
    kudos_give: Optional[bool] = None
    leaderboard_opt_in: Optional[bool] = None
    hidden_achievements: Optional[list[str]] = Field(default=None, max_length=svc.MAX_HIDDEN)


def problem(exc: svc.ProfileError) -> HTTPException:
    return HTTPException(exc.status, exc.code)


@router.get("/me/profile")
async def get_profile(principal: Principal = Depends(current_principal),
                      db: AsyncSession = Depends(get_session)) -> JSONResponse:
    return JSONResponse(await svc.profile_json(db, principal.user.id), headers=NO_STORE)


@router.patch("/me/profile")
async def patch_profile(body: ProfileIn, request: Request, principal: Principal = Depends(current_principal),
                        db: AsyncSession = Depends(get_session)) -> JSONResponse:
    sent = body.model_fields_set
    if not sent:
        raise HTTPException(422, "nothing_to_change")
    changed: list[str] = []
    try:
        profile = await svc.ensure(db, principal.user.id)
        if "call_sign" in sent:
            await svc.set_call_sign(db, profile, body.call_sign)
            changed.append("call_sign")
        for name in ("kudos_receive", "kudos_give", "leaderboard_opt_in"):
            value = getattr(body, name)
            if name in sent:
                if value is None:
                    raise HTTPException(422, f"bad_{name}")
                setattr(profile, name, value)
                changed.append(name)
        if "hidden_achievements" in sent:
            profile.hidden_achievements = svc.check_hidden(body.hidden_achievements or [])
            changed.append("hidden_achievements")
        if profile.leaderboard_opt_in and profile.call_sign is None:
            raise HTTPException(422, "call_sign_required")  # a leaderboard shows call signs only (PRF-24)
        record(db, "profile_updated", request, user_id=principal.user.id, resource="user",
               resource_id=principal.user.id, details={"changed": changed})  # which fields, never the call sign
        await db.flush()
        if {"call_sign", "leaderboard_opt_in"} & set(changed):
            # Withdrawing the opt-in or the call sign removes the account's rows from every board at once; opting in
            # puts it on the live boards it played in (RFC 0000 section 6, PRF-24).
            await leaderboards.profile_changed(db, principal.user.id)
    except svc.ProfileError as exc:
        await db.rollback()
        raise problem(exc) from None
    except HTTPException:
        await db.rollback()
        raise
    except IntegrityError:  # two requests for one call sign at once: the unique key decides
        await db.rollback()
        raise HTTPException(409, "call_sign_taken") from None
    answer = await svc.profile_json(db, principal.user.id)
    await db.commit()
    return JSONResponse(answer, headers=NO_STORE)


async def read_photo(request: Request) -> tuple[bytes, str]:
    """The raw body, at most the photo's limit (413 past it, without reading the rest), and its declared type."""
    if request.query_params.get("acknowledged") != "true":
        raise HTTPException(400, "photo_notice_required")
    limit = svc.PHOTO.max_bytes
    try:
        declared = int(request.headers.get("content-length") or 0)
    except ValueError:
        declared = 0
    if declared > limit:
        raise HTTPException(413, f"the photo is over {limit} bytes")
    data = bytearray()
    async for chunk in request.stream():
        data += chunk
        if len(data) > limit:
            raise HTTPException(413, f"the photo is over {limit} bytes")
    return bytes(data), request.headers.get("content-type", "")


@router.put("/me/profile/photo")
async def put_photo(request: Request, principal: Principal = Depends(current_principal),
                    db: AsyncSession = Depends(get_session)) -> JSONResponse:
    data, content_type = await read_photo(request)
    try:
        meta = await svc.store_photo(db, principal.user.id, data, content_type)
    except images.ImageError as exc:
        await db.rollback()
        raise HTTPException(exc.status, str(exc)) from None
    record(db, "profile_photo_set", request, user_id=principal.user.id, resource="user",
           resource_id=principal.user.id, details={"bytes": meta["bytes"]})
    await db.commit()
    return JSONResponse(meta, headers=NO_STORE)


@router.delete("/me/profile/photo", status_code=204)
async def delete_photo(request: Request, principal: Principal = Depends(current_principal),
                       db: AsyncSession = Depends(get_session)) -> Response:
    gone = await db.execute(delete(ProfilePhoto).where(ProfilePhoto.user_id == principal.user.id))
    if gone.rowcount:
        record(db, "profile_photo_removed", request, user_id=principal.user.id, resource="user",
               resource_id=principal.user.id)
    await db.commit()
    return Response(status_code=204, headers=NO_STORE)


@router.get("/profiles/{user_id}/photo")
async def get_photo(user_id: uuid.UUID, principal: Principal = Depends(current_principal),
                    db: AsyncSession = Depends(get_session)) -> Response:
    """Any signed-in account of this server sees a photo, but only while the profile shows a call sign: a
    profile without one has no public presence (PRF-3). Own photo: always."""
    query = select(ProfilePhoto).join(PlayerProfile, PlayerProfile.user_id == ProfilePhoto.user_id).where(
        ProfilePhoto.user_id == user_id)
    if user_id != principal.user.id:
        query = query.where(PlayerProfile.call_sign.is_not(None))
    photo = await db.scalar(query)
    if photo is None:
        raise HTTPException(404, "photo_not_found")
    return Response(photo.data, media_type=photo.content_type,
                    headers={**NO_STORE, "X-Content-Type-Options": "nosniff",
                             "Content-Disposition": "inline", "Content-Security-Policy": "default-src 'none'"})


@router.delete("/fields/{field_id}/profiles/{user_id}/call-sign", status_code=204)
async def clear_call_sign(field_id: uuid.UUID, user_id: uuid.UUID, request: Request,
                          principal: Principal = Depends(current_principal),
                          db: AsyncSession = Depends(get_session)) -> Response:
    require_field_role(principal, field_id, "admin")
    if await db.get(User, user_id) is None:
        raise HTTPException(404, "user_not_found")
    if not await svc.clear_by_staff(db, user_id):
        raise HTTPException(404, "call_sign_not_found")
    await leaderboards.profile_changed(db, user_id)  # a cleared call sign leaves every board at once
    record(db, "call_sign_cleared", request, user_id=principal.user.id, resource="user", resource_id=user_id,
           details={"field": str(field_id)})
    await db.commit()
    return Response(status_code=204, headers=NO_STORE)
