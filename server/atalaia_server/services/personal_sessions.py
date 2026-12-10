# SPDX-FileCopyrightText: 2026 The Atalaia contributors
# SPDX-License-Identifier: AGPL-3.0-or-later
"""The game sessions and tracks a player uploads to their account (increment 10 of RFC 0000; PRF-21, TRK-*, UPL-*).

**A private diary** (PRF-1). An uploaded session is the player's alone: its self-reported entries never feed stats,
achievements or leaderboards, and the server's recorded view of a game always comes from its own synced events
(``games``, ``game_events``), never from the phone's copy. The session and its track are two uploads: the track only
by the player's own action (``PUT .../track``), never together with the session and never automatically (PRF-16).

**Matching** (PRF-21): the server links an uploaded session to its own copy of the game when one of the account's
player ids (``field_player_ids``; the one the phone says it used, if it names one) is named by the game's events
(``player``, ``owner`` or ``holder``) in a game of that field with the session's radio game id whose start is within
10 minutes of the session's. The nearest start wins. The phone never needs the game's seed (LIVE2-2) and its own
field id is not trusted: the field is the matched game's, else the one the player id was claimed at, else the
server's only field, else none. A session that finds no game is tried again when it is listed or read (the
controller syncs when it has internet, so the game may arrive later) and when it is uploaded again.

**Retention**: until the player deletes it, at most the field's ``personal_retention_days`` (365 by default,
``field_profile_settings``) after the session ended; the purge deletes the session and, with it, the track.

**The track**: a list of points (``t`` milliseconds, ``lat``, ``lon``, ``acc``, ``alt``, ``level``, ``beacon``,
``room``), checked point by point (no other key: a heart rate is for the health increments and their consent), at
most 20,000, kept as zlib-compressed JSON.
"""

from __future__ import annotations

import json
import math
import uuid
import zlib
from datetime import datetime, timedelta, timezone
from typing import Any, Optional
from xml.sax.saxutils import escape

from sqlalchemy import delete, exists, func, literal_column, or_, select
from sqlalchemy.dialects.postgresql import insert
from sqlalchemy.ext.asyncio import AsyncSession

from ..models import Field, FieldPlayerId, Game, GameEvent
from ..profile_models import (DEFAULT_PERSONAL_RETENTION_DAYS, FieldProfileSettings, PersonalSession,
                              PersonalSessionTrack)

MATCH_TOLERANCE = timedelta(minutes=10)
MAX_SESSIONS_PER_ACCOUNT = 500
MAX_RECORDED_ENTRIES = 2000
MAX_SELF_ENTRIES = 1000
MAX_ENTRY_DATA_BYTES = 2048
MAX_SUMMARY_BYTES = 8192
MAX_TRACK_POINTS = 20000
MAX_TRACK_BODY = 2 * 1024 * 1024  # the route's body limit (body_limit.py): 2 MiB per track
MAX_DURATION = timedelta(hours=48)
SELF_TYPES = frozenset({"hit", "respawned", "healed", "kill", "note"})
POINT_KEYS = frozenset({"t", "lat", "lon", "acc", "alt", "level", "beacon", "room"})


class SessionError(Exception):
    """A refusal with its HTTP status and code."""

    def __init__(self, status: int, code: str) -> None:
        super().__init__(code)
        self.status, self.code = status, code


def _iso(value: Optional[datetime]) -> Optional[str]:
    return value.isoformat() if value else None


# --- retention ------------------------------------------------------------------------------------------------


async def retention_days(db: AsyncSession, field_id: Optional[uuid.UUID]) -> int:
    if field_id is None:
        return DEFAULT_PERSONAL_RETENTION_DAYS
    days = await db.scalar(select(FieldProfileSettings.personal_retention_days)
                           .where(FieldProfileSettings.field_id == field_id))
    return days if days is not None else DEFAULT_PERSONAL_RETENTION_DAYS


def expires_at(row: PersonalSession, days: int) -> datetime:
    return (row.ended_at or row.started_at) + timedelta(days=days)


async def purge(db: AsyncSession, now: datetime) -> int:
    """Deletes the sessions past their field's personal retention (and their tracks, which cascade)."""
    days = func.coalesce(select(FieldProfileSettings.personal_retention_days)
                         .where(FieldProfileSettings.field_id == PersonalSession.field_id).scalar_subquery(),
                         DEFAULT_PERSONAL_RETENTION_DAYS)
    gone = await db.execute(delete(PersonalSession).where(
        func.coalesce(PersonalSession.ended_at, PersonalSession.started_at)
        < now - days * literal_column("interval '1 day'")))
    return gone.rowcount or 0


# --- matching -------------------------------------------------------------------------------------------------


async def match_game(db: AsyncSession, user_id: uuid.UUID, radio_id: Optional[int], started_at: datetime,
                    player_id: Optional[str] = None) -> Optional[tuple[Game, str]]:
    """The server's own game this session was, with the player id that took part, or None."""
    if radio_id is None:
        return None
    query = select(FieldPlayerId.field_id, FieldPlayerId.player_id).where(FieldPlayerId.user_id == user_id)
    if player_id is not None:
        query = query.where(FieldPlayerId.player_id == player_id)
    best: Optional[tuple[timedelta, Game, str]] = None
    start = func.coalesce(Game.started_at, Game.controller_created_at)
    for field_id, pid in list(await db.execute(query)):
        named = exists().where(GameEvent.game == Game.id, or_(
            GameEvent.data["player"].astext == pid, GameEvent.data["owner"].astext == pid,
            GameEvent.data["holder"].astext == pid))
        games = await db.scalars(select(Game).where(
            Game.field_id == field_id, Game.game_id == radio_id,
            start.between(started_at - MATCH_TOLERANCE, started_at + MATCH_TOLERANCE), named))
        for game in games:
            gap = abs((game.started_at or game.controller_created_at) - started_at)
            if best is None or gap < best[0]:
                best = (gap, game, pid)
    return (best[1], best[2]) if best else None


async def resolve_field(db: AsyncSession, user_id: uuid.UUID, game: Optional[Game],
                        player_id: Optional[str]) -> Optional[uuid.UUID]:
    """The field a session belongs to (it decides the retention): the matched game's, else the one the named
    player id was claimed at, else the server's only field, else none."""
    if game is not None:
        return game.field_id
    if player_id is not None:
        claimed = await db.scalar(select(FieldPlayerId.field_id).where(FieldPlayerId.user_id == user_id,
                                                                       FieldPlayerId.player_id == player_id))
        if claimed is not None:
            return claimed
    fields = list(await db.scalars(select(Field.id).limit(2)))
    return fields[0] if len(fields) == 1 else None


async def rematch(db: AsyncSession, row: PersonalSession) -> bool:
    """Tries again for a session with no game (the game may have synced since). True when it found one."""
    if row.game is not None or row.game_radio_id is None:
        return False
    found = await match_game(db, row.user_id, row.game_radio_id, row.started_at)
    if found is None:
        return False
    row.game, row.field_id = found[0].id, found[0].field_id
    await db.flush()
    await db.refresh(row)
    return True


# --- the session ----------------------------------------------------------------------------------------------


def check_entries(entries: list[dict[str, Any]]) -> None:
    recorded = sum(1 for e in entries if e["kind"] == "recorded")
    if recorded > MAX_RECORDED_ENTRIES or len(entries) - recorded > MAX_SELF_ENTRIES:
        raise SessionError(422, "too_many_entries")
    for e in entries:
        if e["kind"] == "self" and e["type"] not in SELF_TYPES:
            raise SessionError(422, "bad_entry")
        if len(json.dumps(e.get("data") or {}, separators=(",", ":")).encode()) > MAX_ENTRY_DATA_BYTES:
            raise SessionError(422, "bad_entry")


def check_times(started_at: datetime, ended_at: Optional[datetime], now: datetime) -> None:
    if started_at.tzinfo is None or (ended_at is not None and ended_at.tzinfo is None):
        raise SessionError(422, "bad_time")
    if started_at > now + timedelta(days=1) or (ended_at is not None and (
            ended_at < started_at or ended_at - started_at > MAX_DURATION or ended_at > now + timedelta(days=1))):
        raise SessionError(422, "bad_time")


async def save(db: AsyncSession, user_id: uuid.UUID, body: dict[str, Any], now: datetime) -> tuple[PersonalSession, bool]:
    """Stores the uploaded session (``body`` is the checked request) as a new row or over the one with the same
    ``local_id``: ``(row, created)``. The track is untouched."""
    check_entries(body["entries"])
    check_times(body["started_at"], body.get("ended_at"), now)
    if len(json.dumps(body["summary"], separators=(",", ":")).encode()) > MAX_SUMMARY_BYTES:
        raise SessionError(422, "summary_too_large")
    row = await db.scalar(select(PersonalSession).where(PersonalSession.user_id == user_id,
                                                        PersonalSession.local_id == body["local_id"]))
    if row is None and await db.scalar(select(func.count()).select_from(PersonalSession)
                                       .where(PersonalSession.user_id == user_id)) >= MAX_SESSIONS_PER_ACCOUNT:
        raise SessionError(409, "too_many_sessions")
    found = await match_game(db, user_id, body.get("game_radio_id"), body["started_at"], body.get("player_id"))
    game = found[0] if found else None
    field_id = await resolve_field(db, user_id, game, body.get("player_id"))
    days = await retention_days(db, field_id)
    if (body.get("ended_at") or body["started_at"]) + timedelta(days=days) <= now:
        raise SessionError(422, "session_too_old")  # the purge would delete it tonight
    values = {"field_id": field_id, "game": game.id if game else None, "game_radio_id": body.get("game_radio_id"),
              "started_at": body["started_at"], "ended_at": body.get("ended_at"), "title": body.get("title"),
              "summary": body["summary"], "entries": body["entries"]}
    created = row is None
    if row is None:
        row = PersonalSession(user_id=user_id, local_id=body["local_id"], **values)
        db.add(row)
    else:
        for name, value in values.items():
            setattr(row, name, value)
    await db.flush()
    await db.refresh(row)  # the database's own created_at and updated_at
    return row, created


async def game_json(db: AsyncSession, game_id: Optional[uuid.UUID]) -> Optional[dict[str, Any]]:
    """What the player may see of the server's own copy of the game their session matched: its name, mode, state
    and times (the game's events are in their history, ``/me/data``). Nothing of other players."""
    if game_id is None:
        return None
    game = await db.get(Game, game_id)
    if game is None:
        return None
    return {"id": str(game.id), "name": game.name, "mode_id": game.mode_id, "state": game.state,
            "started_at": _iso(game.started_at), "ended_at": _iso(game.ended_at)}


async def session_json(db: AsyncSession, row: PersonalSession, *, entries: bool,
                       days: Optional[int] = None) -> dict[str, Any]:
    track = await db.execute(select(PersonalSessionTrack.point_count, PersonalSessionTrack.uploaded_at)
                             .where(PersonalSessionTrack.session_id == row.id))
    t = track.first()
    days = await retention_days(db, row.field_id) if days is None else days
    out: dict[str, Any] = {
        "id": str(row.id), "local_id": str(row.local_id), "field_id": str(row.field_id) if row.field_id else None,
        "game_radio_id": row.game_radio_id, "started_at": _iso(row.started_at), "ended_at": _iso(row.ended_at),
        "title": row.title, "summary": row.summary, "matched": row.game is not None,
        "game": await game_json(db, row.game), "has_track": t is not None,
        "track_points": t[0] if t else 0, "track_uploaded_at": _iso(t[1]) if t else None,
        "expires_at": _iso(expires_at(row, days)), "created_at": _iso(row.created_at),
        "updated_at": _iso(row.updated_at)}
    if entries:
        out["entries"] = row.entries
    return out


async def list_json(db: AsyncSession, user_id: uuid.UUID) -> list[dict[str, Any]]:
    rows = list(await db.scalars(select(PersonalSession).where(PersonalSession.user_id == user_id)
                                 .order_by(PersonalSession.started_at.desc())))
    for row in rows:
        await rematch(db, row)
    return [await session_json(db, r, entries=False) for r in rows]


async def get(db: AsyncSession, user_id: uuid.UUID, session_id: uuid.UUID) -> Optional[PersonalSession]:
    """Only the account's own: another account's id is as good as none (404)."""
    return await db.scalar(select(PersonalSession).where(PersonalSession.id == session_id,
                                                         PersonalSession.user_id == user_id))


# --- the track ------------------------------------------------------------------------------------------------


def _number(value: Any, low: float, high: float) -> float:
    if isinstance(value, bool) or not isinstance(value, (int, float)) or not math.isfinite(value) \
            or not low <= value <= high:
        raise SessionError(422, "bad_track")
    return float(value)


def check_points(points: Any) -> list[dict[str, Any]]:
    """The points, checked (``bad_track`` 422 on any fault; ``too_many_points`` past 20,000). Each has ``t`` and
    either a GPS fix (``lat`` and ``lon`` together) or a ``beacon``; no key outside ``POINT_KEYS``."""
    if not isinstance(points, list) or not points:
        raise SessionError(422, "bad_track")
    if len(points) > MAX_TRACK_POINTS:
        raise SessionError(422, "too_many_points")
    out: list[dict[str, Any]] = []
    for p in points:
        if not isinstance(p, dict) or not set(p) <= POINT_KEYS or isinstance(p.get("t"), bool) \
                or not isinstance(p.get("t"), int) or not 0 <= p["t"] <= 4_102_444_800_000:
            raise SessionError(422, "bad_track")
        if ("lat" in p) != ("lon" in p) or ("lat" not in p and not isinstance(p.get("beacon"), str)):
            raise SessionError(422, "bad_track")
        point: dict[str, Any] = {"t": p["t"]}
        if "lat" in p:
            point["lat"], point["lon"] = _number(p["lat"], -90, 90), _number(p["lon"], -180, 180)
        if "acc" in p:
            point["acc"] = _number(p["acc"], 0, 100000)
        if "alt" in p:
            point["alt"] = _number(p["alt"], -1000, 100000)
        if "level" in p:
            if isinstance(p["level"], bool) or not isinstance(p["level"], int) or not -50 <= p["level"] <= 200:
                raise SessionError(422, "bad_track")
            point["level"] = p["level"]
        for name, size in (("beacon", 32), ("room", 64)):
            if name in p:
                if not isinstance(p[name], str) or not 0 < len(p[name]) <= size:
                    raise SessionError(422, "bad_track")
                point[name] = p[name]
        out.append(point)
    return out


def pack(points: list[dict[str, Any]]) -> bytes:
    return zlib.compress(json.dumps(points, separators=(",", ":"), ensure_ascii=False).encode("utf-8"), 6)


def unpack(blob: bytes) -> list[dict[str, Any]]:
    return json.loads(zlib.decompress(bytes(blob)).decode("utf-8"))


async def save_track(db: AsyncSession, session_id: uuid.UUID, points: list[dict[str, Any]]) -> PersonalSessionTrack:
    values = {"points": pack(points), "point_count": len(points), "uploaded_at": func.now()}
    await db.execute(insert(PersonalSessionTrack).values(session_id=session_id, **values).on_conflict_do_update(
        index_elements=["session_id"], set_=values))
    await db.flush()
    track = await db.get(PersonalSessionTrack, session_id, populate_existing=True)
    assert track is not None
    return track


async def delete_track(db: AsyncSession, session_id: uuid.UUID) -> bool:
    gone = await db.execute(delete(PersonalSessionTrack).where(PersonalSessionTrack.session_id == session_id))
    return bool(gone.rowcount)


# --- access and export (personal_data.py) ------------------------------------------------------------------------


async def collect(db: AsyncSession, user_id: uuid.UUID) -> list[dict[str, Any]]:
    """Everything held about the account's uploaded sessions, with their entries; the tracks' points are files of
    the ZIP (``export_files``), the JSON says whether there is one."""
    rows = list(await db.scalars(select(PersonalSession).where(PersonalSession.user_id == user_id)
                                 .order_by(PersonalSession.started_at, PersonalSession.id)))
    return [await session_json(db, r, entries=True) for r in rows]


async def tracks_of(db: AsyncSession, user_id: uuid.UUID) -> list[tuple[str, list[dict[str, Any]]]]:
    rows = await db.execute(select(PersonalSession.id, PersonalSessionTrack.points)
                            .join(PersonalSessionTrack, PersonalSessionTrack.session_id == PersonalSession.id)
                            .where(PersonalSession.user_id == user_id).order_by(PersonalSession.started_at))
    return [(str(sid), unpack(blob)) for sid, blob in rows]


def gpx(session_id: str, points: list[dict[str, Any]]) -> str:
    """The GPS points as GPX 1.1 (one ``trk``; beacon points are not GPS and stay in the JSON file)."""
    seg = []
    for p in points:
        if "lat" not in p:
            continue
        when = datetime.fromtimestamp(p["t"] / 1000, tz=timezone.utc).strftime("%Y-%m-%dT%H:%M:%S.%f")[:-3] + "Z"
        ele = f"<ele>{p['alt']:.1f}</ele>" if "alt" in p else ""
        seg.append(f'<trkpt lat="{p["lat"]:.7f}" lon="{p["lon"]:.7f}">{ele}<time>{when}</time></trkpt>')
    return ('<?xml version="1.0" encoding="UTF-8"?>\n<gpx version="1.1" creator="Atalaia" '
            'xmlns="http://www.topografix.com/GPX/1/1"><metadata><desc>'
            + escape("Your track of an Atalaia game session; beacon points (indoors) are in the .json file."
                     ) + f'</desc></metadata><trk><name>{escape(session_id)}</name><trkseg>' + "".join(seg)
            + "</trkseg></trk></gpx>\n")


async def erase(db: AsyncSession, user_id: uuid.UUID) -> None:
    """Deletes every uploaded session and track of the account (the tracks cascade; deleted by hand first so the
    order never depends on the database)."""
    mine = select(PersonalSession.id).where(PersonalSession.user_id == user_id)
    await db.execute(delete(PersonalSessionTrack).where(PersonalSessionTrack.session_id.in_(mine)))
    await db.execute(delete(PersonalSession).where(PersonalSession.user_id == user_id))

