# SPDX-FileCopyrightText: 2026 The Atalaia contributors
# SPDX-License-Identifier: AGPL-3.0-or-later
"""REST and WebSocket API v1 (spec section 11), served by FastAPI.

Reading needs the read token or the GM token; anything that changes a game
or a node needs the GM token (spec section 11: "Publishing commands needs a
GM token"). Tokens go in ``Authorization: Bearer <token>``; the WebSocket,
which browsers cannot give headers, takes it in the ``Sec-WebSocket-Protocol`` header
(``atalaia.v1`` plus ``atalaia.token.<base64url>``, stream_auth.py) and, deprecated, ``?token=``.

    GET  /api/v1/whoami                    which token this is: gm, read or player, and the console's
                                           areas this controller serves ("features": FEATURES)
    GET  /api/v1/nodes                     nodes, capabilities, health (live game, or ?game=)
    GET  /api/v1/modes                     installed mode packages and their parameters
    POST /api/v1/modes                     upload a mode package {"files": {name: text}}
    GET  /api/v1/mode-packages             GM: trusted mode keys and the index's signed packages (?refresh=1)
    POST /api/v1/mode-packages             GM: upload a signed package (the archive; ?id&version&kind&min_tier
                                           &signature&key_id from its .release.json; protocol/mode-packages.md)
    POST /api/v1/mode-packages/install     GM: install a signed package from the index {"id", "version"}
    POST /api/v1/scenarios/check           a scenario manifest's problems {"manifest": text} (GM or read token)
    GET|POST /api/v1/scenarios             installed scenarios / GM: compile and install {"manifest": text}
    GET  /api/v1/scenarios/{id}            GM: its manifest and generated package (mode.yaml, field.lua)
    GET  /api/v1/presets                   saved presets
    POST /api/v1/presets                   save a preset {"name", "mode_id", "params"}
    GET  /api/v1/games                     every game
    POST /api/v1/games                     create a game from a mode or preset (a scenario's game takes
                                           objective_disclosure and objective_reveal: "all"|"active", RVL-1)
    GET  /api/v1/games/{id}                one game
    PUT  /api/v1/games/{id}/objective-disclosure   GM: who of a squad is told its scenario objectives
                                           ({"disclosure": "members"|"leader"|null}, SQ-4)
    POST /api/v1/games/{id}/start|pause|resume|end   (start: {"force": true} starts without a node for
                                           every role the game needs; refused with start_check otherwise)
    GET  /api/v1/games/{id}/start-check    the roles the game needs, those joined, missing, warnings
    GET  /api/v1/boxes                     GM: free boxes heard over the radio (protocol/field-frames.md)
    POST /api/v1/boxes/discover            GM: ask the free boxes to announce themselves now
    POST /api/v1/boxes/stuck/{game}/release GM: an ended game's GAME_OVER now, for a box still in it
    POST /api/v1/boxes/release             GM: RELEASE, every box not in the live game leaves its game ({"device_time"})
    GET|POST /api/v1/games/{id}/invites    GM: invites into the live game / invite boxes
                                           {"boxes": [{"device_id", "role"?, "name"?}]}
    GET  /api/v1/games/{id}/score          current totals
    POST /api/v1/games/{id}/score          GM adjustment, logged as score.delta
    POST /api/v1/nodes/{id}/cmd            a command to one node (65535: all)
    POST /api/v1/games/{id}/nodes/{node}/output   GM: switch one output of a box (CMD 12, src gm): {"capability",
                                           "act": "on"|"off"|"pulse"|"pattern", "ms"?, "on_ms"?, "off_ms"?}; on,
                                           pulse and pattern only while the game runs (ms 5000 when not given),
                                           one a box every 2 s (429); draft RFC "The expansion port", EXP-27
    POST /api/v1/games/{id}/outputs/off    GM: every output of the live game off now (CMD 12 to every node)
    GET  /api/v1/games/{id}/log            the merged event log
    WS   /api/v1/stream                    live events, scores, nodes and alerts
    GET  /api/v1/controller                controller and radio status
    POST /api/v1/controller/promote        manual failover: stand for election
    GET  /api/v1/remote-gm                 GM: the remote GM's state and log of commands (plan phase 19)
    POST /api/v1/join                      a join payload for a box or a standby controller
    POST /api/v1/nodes/{id}/join           the same, for node id {id} ({"name"}: a scenario's box)
    POST /api/v1/controller/join           this controller takes a game as standby
    GET  /api/v1/field                     whether a field image is uploaded
    GET|PUT|DELETE /api/v1/field/image     the field image (map or floor plan) of the console
    GET|PUT|DELETE /api/v1/field/georef    its georeference: 2-8 control points {x, y, lat, lon} (PUT, DELETE: GM)
    GET|PUT /api/v1/field/levels           a multi-story field: levels on or off, their number and names (PUT: GM)
    GET|PUT|DELETE /api/v1/field/levels/{n}/image   level n's floor plan (level 0: the field image)
    GET|PUT|DELETE /api/v1/field/levels/{n}/georef  level n's own control points (else level 0's)
    POST /api/v1/field/levels/{n}/from-map GM: plan, map position and field boundary drawn from a map, at once
    GET|PUT /api/v1/field/grid             the plan's grid: lettered rows, numbered columns (PUT: GM; field_grid.py)
    GET|PUT /api/v1/field/levels/{n}/grid  level n's grid (decisions MF-81 to MF-93)
    GET  /api/v1/field/features            the map features this token may see (safe zones, respawns, HQs...)
    POST /api/v1/field/features            GM: mark one {"type", "shape", "x", "y" | "points", "radius_m"?, ...}
    PUT|DELETE /api/v1/field/features/{id} GM: change or delete one (map_features.py, decisions MF-*)
    GET  /api/v1/atak                      the ATAK / CoT feed's settings and counters (GM or read token)
    GET  /api/v1/field/branding            the field's name, logo, wallpaper and accent (no token, ETag)
    PUT  /api/v1/field/branding            GM: {"field_name"?, "accent"?}
    GET|PUT|DELETE /api/v1/field/branding/{logo|wallpaper}  the images (GET: no token, ETag)
    POST /api/v1/crests                    GM: upload a team crest (raw PNG, JPEG or WebP)
    GET  /api/v1/crests/{id}               a crest (no token, immutable)
    GET|POST /api/v1/team-presets          saved teams: display name, colour, crest
    PUT|DELETE /api/v1/team-presets/{id}   GM
    GET  /api/v1/games/{id}/teams          a game's team colours, display names and crests (no token)
    PUT  /api/v1/games/{id}/teams/{team}   GM: {"display_name"?, "crest_id"?, "team_preset_id"?}
    GET  /api/v1/clock                     the controller's clock: ok, now, floor, reason, offset, last jump
    PUT  /api/v1/clock                     GM: {"epoch"} set it forward from this device (never backwards)
    GET|PUT /api/v1/settings/box-language  the boxes' screen language: "auto" (the console's), "pt", "en", "de", "zh-tw"
    GET|PUT /api/v1/settings/map-fetching  may the console fetch maps (OSM, Overpass, Nominatim, aerial imagery): {"map_fetching": bool}
    GET  /api/v1/radio                     the field's radio region and channel, its limits, candidates, last scan
    PUT  /api/v1/radio/region              set the region {"region": "eu868" or "as923-tw"} (no live game)
    PUT  /api/v1/radio/channel             set it {"channel_hz", "source"} (no live game)
    POST /api/v1/radio/scan                find a quiet channel: noise scan with the modem {"dwell_s"?}
    GET  /api/v1/radio/scan                the scan's progress and results
    DELETE /api/v1/radio/scan              cancel the scan
    POST /api/v1/radio/random              a random legal channel, as a suggestion
    GET  /api/v1/games/{id}/positions      where the nodes are on the field image: {x, y, level}
    PUT  /api/v1/games/{id}/positions/{n}  move a node on it (or to another level)
    GET  /api/v1/controller/ca             the field CA's certificate (PEM), no token (ADR-P3-9)
    GET|DELETE /api/v1/pod-config          GM: the phones of the game and the pod settings sent / stop waiting
    POST /api/v1/pod-config/{node}         GM: push settings to the I/O pod of a phone {"btn": [4 colours], "bright", "vol", "tamper", "reset"}
    GET|POST /api/v1/firmware              GM: firmware releases and updates / upload a signed release
                                           (raw image; ?platform=&version=&signature=)
    DELETE /api/v1/firmware/{id}           GM: delete a release
    POST /api/v1/firmware/{id}/install     GM: update boxes of the live game before it starts {"nodes": [..] | "all"}
    DELETE /api/v1/firmware/updates        GM: stop tracking the updates on their way
    GET  /api/v1/firmware/{id}/release     a box: the signed release text, no token (protocol/firmware-update.md)
    GET  /api/v1/firmware/{id}/image       a box: the image, no token
    POST /api/v1/firmware/report           a box: how its update went, with the game key's MAC
    GET  /api/v1/adopt                     GM: the field's fingerprint and name, the adoption records
    POST /api/v1/adopt/card                GM: the NFC field card's bytes (the field join key; protocol/adoption.md)
    POST /api/v1/adopt/usb/scan            GM: the Field Boxes plugged into this controller by USB
    POST /api/v1/adopt/usb                 GM: adopt one {"port", "mac" (as confirmed), "pin"?}
    GET  /api/v1/adopt/pair                GM: boxes offering a pairing code over the radio, the run
    POST /api/v1/adopt/pair/listen         GM: keep the modem on 869.525 MHz for 5 minutes (no live game)
    POST /api/v1/adopt/pair                GM: pair {"pair_id", "code"} (CPace with the box's code)
    GET  /api/v1/checkin                   field check-in: field, notice, settings, open games (no token)
    POST /api/v1/checkin                   check in with a field identity: a player token
    GET  /api/v1/checkin/challenge         what a registering phone signs with its check-in (no token; TKB-3)
    POST /api/v1/checkin/token             a new player token (player token)
    GET|DELETE /api/v1/checkin/me          the player's own check-in / leave the game
    PUT  /api/v1/checkin/me/replicas       the player's declaration (replicas for this game)
    PUT  /api/v1/checkin/me/position-sharing  the player turns sharing their position on or off, any time
    PUT  /api/v1/checkin/me/marshal-key    a marshal registers the Ed25519 key that signs readings
    GET|POST /api/v1/games/{id}/checkins   staff: the list with names / a manual check-in
    GET  /api/v1/games/{id}/checkins.csv   GM: the list as CSV
    POST /api/v1/games/{id}/checkins/import  GM: a registration CSV/JSON list into the expected check-ins
                                           (dry_run first; the site server's import format; PKE-1)
    PATCH|DELETE /api/v1/games/{id}/checkins/{player}  staff changes / GM removal
    GET  /api/v1/games/{id}/chrono-list    staff: the "replicas to chrono" list
    POST /api/v1/games/{id}/checkin/open|close  GM
    POST /api/v1/chrono/readings           a marshal's signed series of readings
    POST /api/v1/games/{id}/tags           staff: one signed player tag's NDEF bytes (the game key stays here)
    GET|POST /api/v1/marshals             GM: the marshal list (ids, names, the player each is bound to, keys)
    PATCH|DELETE /api/v1/marshals/{id}     GM: rename or rebind / take a marshal off the list (revokes)
    GET|PUT /api/v1/checkin/settings       GM: confirm, federation, limits
    GET|PUT /api/v1/checkin/poster         GM: the check-in poster's text and fields
    POST /api/v1/games/{id}/checkins/ticket  staff (the GM or a marshal, TKT-1): a printed ticket, scanned
    GET  /api/v1/schedule                  the site server's schedule as last pulled (plan phase 16)
    POST /api/v1/schedule/{id}/game        GM: a game made from a scheduled game, linked to it
    GET|DELETE /api/v1/players/{player}    GM (or the player): their data / erase it (?chrono=1: readings too)
    GET|POST /api/v1/positions             player positions: the ones the caller may see / report (player token)
    GET|POST /api/v1/beacons               the indoor BLE beacon registry (beacons.py, ADR-P3-6): staff all of it,
                                           others each beacon's id and uuid; POST: GM
    PUT|DELETE /api/v1/beacons/{major:minor} GM: change or delete one
    PUT  /api/v1/box-beacons               GM: turn the Field Boxes' own iBeacons on or off for the field
                                           (box_beacons.py; the boxes are listed with the tags by GET beacons)
    PUT  /api/v1/box-beacons/{node_id}     GM: disable one box's beacon, or give it a room
    WS   /api/v1/prop                      an Android prop's Wi-Fi link (prop_link.py)
    GET  /healthz                          liveness, no token
    GET  /console/                         the GM console (static files, no token)
    GET  /scoreboard                       the read-only scoreboard page (/console/scoreboard.html)

Join answers carry the game key inside the payload: GM token only, never cached.

Player tokens (protocol/player-token.md, issued at check-in) read what the
read token reads about games, and their own check-in; their role, team and
squad are checked against the check-in on every request (checkin.py). They
cannot read modes, presets, the controller's or the radio's state.
"""

from __future__ import annotations

import asyncio
import contextlib
import hmac
import json
import math
from pathlib import Path
from typing import Any, Callable, Optional

from atalaia_sim.mode import ModeError
from fastapi import Body, Depends, FastAPI, HTTPException, Request, WebSocket, WebSocketDisconnect, WebSocketException
from starlette.requests import HTTPConnection
from fastapi.responses import JSONResponse, RedirectResponse, Response
from fastapi.staticfiles import StaticFiles

from . import __version__
from . import access_tokens as acc
from . import checkin as checkinmod
from . import schedule as schedulemod
from . import field_grid as gridmod
from . import field_levels as levelsmod
from . import field_map as fieldmapmod
from . import georef as georefmod
from . import map_features as mapmod
from . import beacons as beaconsmod
from . import box_beacons as boxbeacons
from . import images, player_tags, visibility
from .wallclock import ClockError
from . import scenario_service as scenarios
from .branding import SLOTS, Branding, etag
from .addresses import url_host
from .checkin import Viewer
from .engine import Controller, ControllerError, StartBlocked
from .guard import BodyLimit, Hsts, TokenTransport
from .stream_auth import accepted_subprotocol, install_redaction, stream_token
from .modes import resolve_params
from .store import FIELD_IMAGE_MAX
from .ws import PLAYER_TYPES, Hub, default_route, public

CONSOLE_DIR = Path(__file__).resolve().parent.parent / "console" / "src"
IMAGE_TYPES = {"image/png", "image/jpeg", "image/webp"}
# The GM console's areas this controller serves, in GET /api/v1/whoami's "features" (decision PE24-70).
# The console hides the tabs and panels of an area a controller leaves out; the Android controller
# (app/lib/controller/controller_api.dart, controllerFeatures) serves fewer. A new area goes in both.
FEATURES = ("checkin", "join", "box_language", "positions", "presets", "branding", "radio", "boxes",
            "adoption", "firmware", "pod_config", "atak", "field", "scenarios", "schedule", "mode_packages", "failover")
NO_STORE = {"Cache-Control": "no-store"}
# Served images: never sniffed as anything else, and inert if opened as a page (decision BR9).
IMAGE_HEADERS = {"X-Content-Type-Options": "nosniff", "Content-Security-Policy": "default-src 'none'; sandbox",
                 "Content-Disposition": "inline"}


class Auth:
    def __init__(self, gm_token: str, read_token: str) -> None:
        if not gm_token or not read_token:
            raise ValueError("both tokens must be set")
        self.gm_token = gm_token
        self.read_token = read_token
        self.checkin: Optional[checkinmod.Checkin] = None  # set by create_app
        self.access: Optional[acc.AccessTokens] = None  # set by create_app (access_tokens.py)

    def role(self, token: Optional[str]) -> Optional[str]:
        """The role of the GM or read token (the two that never expire); None for anything else."""
        if not token:
            return None
        if hmac.compare_digest(token.encode(), self.gm_token.encode()):
            return "gm"
        if hmac.compare_digest(token.encode(), self.read_token.encode()):
            return "read"
        return None

    def transport_role(self, token: Optional[str]) -> Optional[str]:
        """The most a token can be, for the plain-HTTP guard: a valid access token by its scope's ceiling."""
        if token and token.startswith(acc.PREFIX) and self.access is not None:
            row = self.access.verify(token)
            return acc.ceiling_role(row["scope"]) if row else None
        return self.role(token)

    def viewer(self, token: Optional[str]) -> Optional[Viewer]:
        """Who a token is: the GM or read token, an access token (by its scope's base role) or a valid
        player token (None: refused)."""
        role = self.role(token)
        if role is not None:
            return Viewer(role)
        if token and token.startswith(acc.PREFIX) and self.access is not None:
            row = self.access.verify(token)
            return Viewer(acc.BASE_ROLE[row["scope"]]) if row else None
        if token and token.startswith("apt") and self.checkin is not None:
            try:
                return self.checkin.resolve(token)
            except checkinmod.Unauthorized:
                return None
        return None


class Who:
    """A GM or read token (``row`` None) or a valid access token (``row``: its stored record) of one request."""

    def __init__(self, role: str, row: Optional[dict[str, Any]] = None) -> None:
        self.role = role  # the base role: what the token is on a route no grant names
        self.row = row


def _token(request: Request) -> Optional[str]:
    header = request.headers.get("authorization", "")
    if header.lower().startswith("bearer "):
        return header[7:].strip()
    return None


def create_app(controller: Controller, hub: Hub, auth: Auth,
               on_start: Optional[Callable[[], None]] = None,
               on_stop: Optional[Callable[[], None]] = None,
               ca_pem: Optional[bytes] = None, https_port: int = 0,
               trusted_proxy: bool = False) -> FastAPI:
    install_redaction()  # no token or credential-like query value in uvicorn's logs (LIVE2-1)

    @contextlib.asynccontextmanager
    async def lifespan(app: FastAPI):
        if on_start:
            on_start()
        try:
            yield
        finally:
            if on_stop:
                on_stop()

    auth.access = controller.access_tokens
    unset = object()

    def client_of(conn: HTTPConnection) -> str:
        return conn.client.host if conn.client else "?"

    def resolve(conn: HTTPConnection) -> Optional[Who]:
        """Who the GM, read or access token of this request is (once per request); None: none of those
        (no token, a player's token, or a refused one: the routes' own checks then answer 401)."""
        cached = getattr(conn.state, "who", unset)
        if cached is not unset:
            return cached
        token = _token(conn)
        if conn.scope["type"] == "websocket" and not token:
            token = stream_token(conn.scope)
        who: Optional[Who] = None
        if token and token.startswith(acc.PREFIX):
            try:
                row = auth.access.verify(token, client_of(conn)) if auth.access is not None else None
            except acc.TooManyFailures:
                if conn.scope["type"] == "websocket":
                    raise WebSocketException(4429, "too many wrong tokens from this address")
                raise HTTPException(429, "too many wrong tokens from this address; wait a minute")
            if row is not None:
                who = Who(acc.BASE_ROLE[row["scope"]], row)
        elif token:
            role = auth.role(token)
            who = Who(role) if role else None
        conn.state.who = who
        return who

    def route_of(conn: HTTPConnection) -> tuple[str, str]:
        route = conn.scope.get("route")
        return conn.scope.get("method", "GET"), getattr(route, "path", conn.url.path)

    def role_here(conn: HTTPConnection, who: Who) -> str:
        """The role this token has on this route: an access token's scope may grant more than its base role."""
        if who.row is None:
            return who.role
        return acc.effective_role(who.row["scope"], *route_of(conn))

    def gate(conn: HTTPConnection) -> None:
        """In front of every route, HTTP and WebSocket (``FastAPI(dependencies=...)``): the one place an
        access token's scope, game limit and use are judged. The routes' require_* read ``role_here``."""
        who = resolve(conn)
        if who is None or who.row is None:
            return
        method, path = route_of(conn)
        why = acc.denial(who.row, method, path, conn.path_params)
        if why is not None:
            auth.access.note_refused(who.row, why, client_of(conn))
            if conn.scope["type"] == "websocket":
                raise WebSocketException(4403, why)
            raise HTTPException(403, why)
        auth.access.note_use(who.row, client_of(conn))

    app = FastAPI(title="Atalaia field controller", version=__version__, lifespan=lifespan,
                  dependencies=[Depends(gate)])
    app.state.gate = gate
    # Added last = outermost: the body limit judges a request first (FLD-9), then the token's transport (FLD-4).
    app.add_middleware(TokenTransport, auth=auth, https_port=https_port, trusted_proxy=trusted_proxy)
    app.add_middleware(BodyLimit)
    app.add_middleware(Hsts, trusted_proxy=trusted_proxy)  # HSTS only on answers served over TLS (LIVE-1)
    checkin = controller.checkin
    players = controller.positions  # player positions (positions.py)
    auth.checkin = checkin
    if hub.route is default_route:
        hub.route = make_route(controller)  # who gets what, gm_only data included (M5-1)
    controller.add_listener(hub.publish)
    branding = controller.branding if controller.branding is not None else Branding(controller)

    def viewer(request: Request) -> Viewer:
        who = resolve(request)
        v = Viewer(who.role) if who is not None else auth.viewer(_token(request))
        if v is None:
            raise HTTPException(401, "a GM, read or player token is needed", {"WWW-Authenticate": "Bearer"})
        return v

    def require_read(request: Request) -> Viewer:
        """The GM, read or a player token: the game's public data."""
        return viewer(request)

    def require_console(request: Request) -> str:
        """The GM or read token (the console's views of the controller itself)."""
        who = resolve(request)
        if who is None:
            raise HTTPException(401, "a read or GM token is needed", {"WWW-Authenticate": "Bearer"})
        return role_here(request, who)

    def require_player(request: Request) -> Viewer:
        v = viewer(request)
        if v.kind != "player":
            raise HTTPException(403, "this needs a player token (check in first)")
        return v

    def need_checkin() -> checkinmod.Checkin:
        if checkin is None:
            raise HTTPException(503, "field check-in is not set up on this controller")
        return checkin

    def require_gm(request: Request) -> str:
        who = resolve(request)
        if who is None:
            raise HTTPException(401, "the GM token is needed", {"WWW-Authenticate": "Bearer"})
        role = role_here(request, who)
        if role != "gm":
            raise HTTPException(403, "the read token cannot change the game; use the GM token")
        return role

    def require_main_gm(request: Request) -> str:
        """The GM token itself, not an access token of any scope (the access tokens' own routes)."""
        who = resolve(request)
        if who is not None and who.row is not None:
            raise HTTPException(403, "access tokens are made and revoked with the main GM token only")
        return require_gm(request)

    @app.exception_handler(ControllerError)
    async def controller_error(request: Request, exc: ControllerError):
        return JSONResponse({"detail": str(exc)}, status_code=exc.status)

    @app.exception_handler(ClockError)
    async def clock_error(request: Request, exc: ClockError):
        return JSONResponse({"detail": str(exc), "code": exc.code}, status_code=exc.status)

    @app.exception_handler(StartBlocked)
    async def start_blocked(request: Request, exc: StartBlocked):
        # The console shows the missing roles and offers "Start anyway" (decision RJ-1).
        return JSONResponse({"detail": str(exc), "start_check": exc.check}, status_code=exc.status)

    @app.exception_handler(checkinmod.Refused)
    async def refused(request: Request, exc: checkinmod.Refused):
        return JSONResponse({"detail": str(exc), "reasons": exc.reasons}, status_code=exc.status)

    @app.exception_handler(ModeError)
    async def mode_error(request: Request, exc: ModeError):
        return JSONResponse({"detail": str(exc)}, status_code=400)

    @app.exception_handler(scenarios.Refused)
    async def scenario_refused(request: Request, exc: scenarios.Refused):
        return JSONResponse({"detail": str(exc), "problems": [p.to_dict() for p in exc.problems]},
                            status_code=exc.status)

    @app.exception_handler(images.ImageError)
    async def image_error(request: Request, exc: images.ImageError):
        return JSONResponse({"detail": str(exc)}, status_code=exc.status)

    def body_map(body: Any) -> dict[str, Any]:
        if body is None:
            return {}
        if not isinstance(body, dict):
            raise ControllerError("the request body must be a JSON object")
        return body

    @app.get("/healthz")
    def healthz() -> dict[str, Any]:
        return {"ok": True, "version": __version__, "radio": controller.radio_state}

    @app.get("/api/v1/whoami")
    def whoami(request: Request, v: Viewer = Depends(require_read)) -> dict[str, Any]:
        """Which token this is ("gm", "read" or "player"): the console hides GM controls for "read",
        and the tabs and panels of an area missing from "features" (decision PE24-70). An access token
        (access_tokens.py) says what it is in "token"; "access_tokens" is true for the main GM token,
        the only one that manages them (the Android controller does not give the key: no such panel)."""
        out: dict[str, Any] = {"role": v.kind, "version": __version__, "features": list(FEATURES)}
        who = resolve(request)
        if who is not None and who.row is not None:
            r = who.row
            out["token"] = {"id": r["id"], "label": r["label"], "scope": r["scope"], "game_id": r["game_id"],
                            "expires_at": r["expires_at"]}
        elif who is not None and who.role == "gm":
            out["access_tokens"] = True
        if v.kind == "player":
            out.update({"player_role": v.role, "player_id": v.player_id, "game_id": v.game_id,
                        "team": v.team, "squad": v.squad, "stale": v.stale})
        return out

    @app.get("/api/v1/nodes", dependencies=[Depends(require_read)])
    def nodes(game: Optional[int] = None) -> list[dict[str, Any]]:
        return controller.nodes(game)

    def signed_modes() -> Any:
        if controller.signed_modes is None:
            raise HTTPException(503, "signed mode packages are not set up on this controller")
        return controller.signed_modes

    def mode_api(m: Any) -> dict[str, Any]:
        out = m.to_api()
        return controller.signed_modes.annotate(out) if controller.signed_modes is not None else out

    @app.get("/api/v1/modes", dependencies=[Depends(require_console)])
    def modes() -> list[dict[str, Any]]:
        return [mode_api(m) for m in controller.modes.all()]

    @app.post("/api/v1/modes", status_code=201, dependencies=[Depends(require_gm)])
    def upload_mode(body: Any = Body(None)) -> dict[str, Any]:
        files = body_map(body).get("files")
        out = mode_api(controller.modes.install(files))
        controller._emit({"type": "modes"})
        return out

    # --- signed mode packages (signed_modes.py, protocol/mode-packages.md) ----------------

    @app.get("/api/v1/mode-packages", dependencies=[Depends(require_gm)])
    def mode_packages(refresh: bool = False) -> dict[str, Any]:
        return signed_modes().status(refresh)

    @app.post("/api/v1/mode-packages", status_code=201, dependencies=[Depends(require_gm)])
    async def mode_package_upload(request: Request, id: str = "", version: str = "", kind: str = "",
                                  min_tier: str = "", signature: str = "", key_id: str = "") -> dict[str, Any]:
        from .mode_package import MAX_PACKAGE_BYTES  # noqa: PLC0415

        data, _ = await read_upload(request, MAX_PACKAGE_BYTES, "mode package")
        fields = {"id": id, "version": version, "kind": kind, "min_tier": min_tier, "signature": signature,
                  "key_id": key_id or None}
        out = signed_modes().upload(data, fields)
        controller._emit({"type": "modes"})
        return out

    @app.post("/api/v1/mode-packages/install", status_code=201, dependencies=[Depends(require_gm)])
    def mode_package_install(body: Any = Body(None)) -> dict[str, Any]:
        b = body_map(body)
        out = signed_modes().install_from_index(b.get("id"), b.get("version"))
        controller._emit({"type": "modes"})
        return out

    # --- missing modes sent to boxes (mode_fetch.py, protocol/mode-packages.md) -------------

    def mode_fetch() -> Any:
        if controller.mode_fetch is None:
            raise HTTPException(503, "sending modes to boxes is not set up on this controller")
        return controller.mode_fetch

    @app.post("/api/v1/mode-packages/report")
    async def mode_fetch_report(request: Request) -> dict[str, Any]:
        """A box's report on a part it fetched: no token, the live game's key signs it (an HMAC)."""
        from .mode_package import REPORT_MAX  # noqa: PLC0415

        data, _ = await read_upload(request, REPORT_MAX, "report")
        return mode_fetch().report(data, request.headers.get("x-atalaia-mac"))

    @app.get("/api/v1/mode-packages/{mode_id}/release")
    def mode_fetch_release(mode_id: str) -> Response:
        """For the boxes, no token: a part's signed manifest and signature, which the box verifies with
        the mode keys in its own firmware. Only a part of the live game's mode, only between games."""
        return Response(mode_fetch().release_text(mode_id), media_type="text/plain; charset=utf-8",
                        headers={"Cache-Control": "no-store"})

    @app.get("/api/v1/mode-packages/{mode_id}/package")
    def mode_fetch_package(mode_id: str) -> Response:
        """For the boxes, no token: the part's archive, exactly as signed."""
        return Response(mode_fetch().archive(mode_id), media_type="application/x-tar",
                        headers={"Cache-Control": "no-store"})

    @app.get("/api/v1/mode-fetch", dependencies=[Depends(require_gm)])
    def mode_fetch_status() -> dict[str, Any]:
        return mode_fetch().status()

    @app.delete("/api/v1/mode-fetch", dependencies=[Depends(require_gm)])
    def mode_fetch_cancel() -> dict[str, Any]:
        return {"cancelled": mode_fetch().cancel()}

    @app.put("/api/v1/mode-fetch/forget/{device_id}", dependencies=[Depends(require_gm)])
    def mode_fetch_forget(device_id: str, body: Any = Body(None)) -> dict[str, Any]:
        return mode_fetch().set_forget(device_id, body_map(body).get("forget"))

    # --- scenarios (plan phase 8, scenario_service.py) ----------------------------------

    @app.post("/api/v1/scenarios/check", dependencies=[Depends(require_console)])
    def scenario_check(body: Any = Body(None)) -> dict[str, Any]:
        return scenarios.check(controller, scenarios.manifest_text(body))

    @app.get("/api/v1/scenarios", dependencies=[Depends(require_console)])
    def scenario_list() -> list[dict[str, Any]]:
        return scenarios.listing(controller)

    @app.post("/api/v1/scenarios", status_code=201, dependencies=[Depends(require_gm)])
    def scenario_install(body: Any = Body(None)) -> dict[str, Any]:
        out = scenarios.install(controller, scenarios.manifest_text(body))
        controller._emit({"type": "modes"})
        return out

    @app.get("/api/v1/scenarios/{scenario_id}", dependencies=[Depends(require_gm)])
    def scenario_read(scenario_id: str) -> JSONResponse:
        return JSONResponse(scenarios.read(controller, scenario_id), headers=NO_STORE)

    @app.get("/api/v1/presets")
    def presets(role: str = Depends(require_console)) -> list[dict[str, Any]]:
        out = controller.store.presets()
        if role == "gm":
            return out
        # The read token's console: without the gm_only parameters (decision M5-1).
        return [{**p, "params": visibility.public_params(_mode_of(controller, p.get("mode_id")),
                                                         p.get("params"))} for p in out]

    @app.post("/api/v1/presets", status_code=201, dependencies=[Depends(require_gm)])
    def save_preset(body: Any = Body(None)) -> dict[str, Any]:
        spec = body_map(body)
        name = spec.get("name")
        if not isinstance(name, str) or not 1 <= len(name) <= 64:
            raise ControllerError("name: 1 to 64 characters")
        pkg = controller.modes.get(spec.get("mode_id")) if isinstance(spec.get("mode_id"), str) else None
        if pkg is None:
            raise ControllerError(f"unknown mode {spec.get('mode_id')!r}")
        params = spec.get("params", {})
        resolve_params(pkg.mode, params, None)  # raises ModeError -> 400
        return controller.store.save_preset(name, pkg.id, params)

    @app.get("/api/v1/games")
    def games(v: Viewer = Depends(require_read)) -> list[dict[str, Any]]:
        return [g if visibility.is_staff(v, g["id"]) else controller.players_game(g, v)
                for g in controller.list_games()]

    @app.get("/api/v1/game-results", dependencies=[Depends(require_console)])
    def game_results(limit: int = 100) -> dict[str, Any]:
        """The team results of games whose own data the retention purge deleted (SR-88): name, mode, teams, the
        teams' final totals, the winner and the dates, kept 365 days after the game ended. No player id, no member
        list, no squad. Read-only; the GM or read token (the player's token is refused)."""
        return {"results": controller.store.game_results(max(1, min(500, limit)))}

    @app.post("/api/v1/games", status_code=201, dependencies=[Depends(require_gm)])
    def create_game(body: Any = Body(None)) -> dict[str, Any]:
        return controller.create_game(body_map(body))

    @app.get("/api/v1/games/{game_id}")
    def game(game_id: int, v: Viewer = Depends(require_read)) -> dict[str, Any]:
        out = controller.get_game(game_id)
        return out if visibility.is_staff(v, game_id) else controller.players_game(out, v)

    @app.put("/api/v1/games/{game_id}/objective-disclosure", dependencies=[Depends(require_gm)])
    def objective_disclosure(game_id: int, body: Any = Body(None)) -> dict[str, Any]:
        return controller.set_objective_disclosure(game_id, body)

    @app.post("/api/v1/games/{game_id}/start", dependencies=[Depends(require_gm)])
    def start(game_id: int, body: Any = Body(None)) -> dict[str, Any]:
        force = body_map(body).get("force", False)
        if not isinstance(force, bool):
            raise ControllerError("force: true or false")
        out = controller.start_game(game_id, force=force)
        if checkin is not None:
            # ADR-P3-13: a warning, not a block; the console asks before it starts.
            out = {**out, "pending_declarations": checkin.pending_count(game_id)}
        return out

    @app.get("/api/v1/games/{game_id}/start-check", dependencies=[Depends(require_console)])
    def start_check(game_id: int) -> dict[str, Any]:
        game = controller.game
        if game is None or game["id"] != game_id:
            raise ControllerError(f"game {game_id} is not the live game")
        return controller.start_check()

    # --- re-inviting boxes over the radio (reinvite.py, protocol/field-frames.md) ----------

    def need_reinvite() -> Any:
        if controller.reinvite is None:
            raise ControllerError("no field join key: boxes cannot be invited over the radio")
        return controller.reinvite

    @app.get("/api/v1/boxes", dependencies=[Depends(require_gm)])
    def boxes() -> dict[str, Any]:
        return need_reinvite().boxes()

    @app.post("/api/v1/boxes/discover", dependencies=[Depends(require_gm)])
    def boxes_discover() -> dict[str, Any]:
        return need_reinvite().discover()

    @app.post("/api/v1/boxes/release", dependencies=[Depends(require_gm)])
    def boxes_release(body: Any = Body(None)) -> dict[str, Any]:
        """RELEASE: every box not in the live game leaves its game (RFC 0001 Amendment 28, STUCK-50+).
        The body may carry ``device_time``, the GM's device clock (decision RLB-4)."""
        if body is not None and not isinstance(body, dict):
            raise HTTPException(400, "the body is a JSON object")
        if controller.stuck is None:
            game = controller.game
            return {"live_game": game["id"] if game is not None else 0, "release_frame": "no_join_key"}
        return controller.stuck.release_field((body or {}).get("device_time"))

    @app.post("/api/v1/boxes/stuck/{game_id}/release", dependencies=[Depends(require_gm)])
    def boxes_stuck_release(game_id: int) -> dict[str, Any]:
        """The GM's Release: an ended game's GAME_OVER now (stuck_games.py, STUCK-40 to STUCK-47)."""
        if controller.stuck is None:
            return {"game": game_id, "game_over_frame": "no_join_key"}
        return controller.stuck.release(game_id)

    @app.get("/api/v1/games/{game_id}/invites", dependencies=[Depends(require_gm)])
    def invites(game_id: int) -> dict[str, Any]:
        return {"invites": need_reinvite().invites(game_id)}

    @app.post("/api/v1/games/{game_id}/invites", dependencies=[Depends(require_gm)])
    def invite(game_id: int, body: Any = Body(None)) -> dict[str, Any]:
        return need_reinvite().invite(game_id, body_map(body).get("boxes"))

    @app.post("/api/v1/games/{game_id}/pause", dependencies=[Depends(require_gm)])
    def pause(game_id: int, body: Any = Body(None)) -> dict[str, Any]:
        return controller.pause_game(game_id, _reason(body_map(body)))

    @app.post("/api/v1/games/{game_id}/resume", dependencies=[Depends(require_gm)])
    def resume(game_id: int) -> dict[str, Any]:
        return controller.resume_game(game_id)

    @app.post("/api/v1/games/{game_id}/end", dependencies=[Depends(require_gm)])
    def end(game_id: int, body: Any = Body(None)) -> dict[str, Any]:
        return controller.end_game(game_id, _reason(body_map(body)))

    @app.get("/api/v1/games/{game_id}/score", dependencies=[Depends(require_read)])
    def score(game_id: int) -> dict[str, Any]:
        return controller.score(game_id)

    @app.post("/api/v1/games/{game_id}/score", dependencies=[Depends(require_gm)])
    def adjust(game_id: int, body: Any = Body(None)) -> dict[str, Any]:
        spec = body_map(body)
        return controller.adjust_score(game_id, spec.get("team"), spec.get("amount"),
                                       spec.get("reason", ""))

    @app.post("/api/v1/nodes/{node_id}/cmd", status_code=202, dependencies=[Depends(require_gm)])
    def node_cmd(node_id: int, body: Any = Body(None)) -> dict[str, Any]:
        spec = body_map(body)
        return controller.send_node_cmd(node_id, spec.get("cmd"), spec.get("params"))

    @app.post("/api/v1/games/{game_id}/nodes/{node_id}/output", status_code=202, dependencies=[Depends(require_gm)])
    def node_output(game_id: int, node_id: int, body: Any = Body(None)) -> dict[str, Any]:
        return controller.send_output(game_id, node_id, body_map(body))

    @app.post("/api/v1/games/{game_id}/outputs/off", status_code=202, dependencies=[Depends(require_gm)])
    def outputs_off(game_id: int) -> dict[str, Any]:
        return controller.outputs_off(game_id)

    @app.get("/api/v1/games/{game_id}/log")
    def game_log(game_id: int, since_ms: Optional[int] = None,
                 v: Viewer = Depends(require_read)) -> list[dict[str, Any]]:
        out = controller.log(game_id, since_ms)
        return out if visibility.is_staff(v, game_id) else [controller.event_for(v, game_id, e) for e in out]

    @app.get("/api/v1/controller", dependencies=[Depends(require_console)])
    def status() -> dict[str, Any]:
        return controller.status()

    @app.get("/api/v1/remote-gm", dependencies=[Depends(require_gm)])
    def remote_gm_log(limit: int = 200) -> dict[str, Any]:
        """The remote GM (plan phase 19): whether it is on, its stream, and every command it got."""
        remote = getattr(controller.sync, "remote", None) if controller.sync is not None else None
        return {"enabled": bool(controller.cfg.sync_remote_gm), "stream": remote.status() if remote else None,
                "log": controller.store.remote_commands(max(1, min(int(limit), 1000)))}

    @app.post("/api/v1/controller/promote", dependencies=[Depends(require_gm)])
    def promote() -> dict[str, Any]:
        return controller.promote()

    # --- join flow (ADR-P2-12, protocol/join.md) ------------------------------

    @app.post("/api/v1/join", dependencies=[Depends(require_gm)])
    def join(body: Any = Body(None)) -> JSONResponse:
        return JSONResponse(controller.issue_join(body_map(body)), headers=NO_STORE)

    @app.post("/api/v1/nodes/{node_id}/join", dependencies=[Depends(require_gm)])
    def join_node(node_id: int, body: Any = Body(None)) -> JSONResponse:
        return JSONResponse(controller.issue_join(body_map(body), node_id=node_id), headers=NO_STORE)

    @app.post("/api/v1/controller/join", status_code=201, dependencies=[Depends(require_gm)])
    def join_standby(body: Any = Body(None)) -> dict[str, Any]:
        return controller.join_as_standby(body_map(body).get("text"))

    # --- the boxes' screen language (join key 15, RFC 0001 Amendment 10) ------

    @app.get("/api/v1/settings/box-language", dependencies=[Depends(require_console)])
    def box_language() -> dict[str, Any]:
        return controller.box_language()

    @app.put("/api/v1/settings/box-language", dependencies=[Depends(require_gm)])
    def put_box_language(body: Any = Body(None)) -> dict[str, Any]:
        return controller.set_box_language(body_map(body).get("box_language"))

    # --- the controller's wall clock (wallclock.py, decisions CLK-*) ------------

    @app.get("/api/v1/clock", dependencies=[Depends(require_console)])
    def get_clock() -> dict[str, Any]:
        return controller.clock_guard.status()

    @app.put("/api/v1/clock", dependencies=[Depends(require_gm)])
    def put_clock(body: Any = Body(None)) -> dict[str, Any]:
        """The GM sets the clock forward from the device it uses: {"epoch": seconds since 1970}."""
        return controller.clock_guard.set(body_map(body).get("epoch"))

    # --- the console's map fetching (LEG-50): off, the field-map page reaches nothing outside ----

    @app.get("/api/v1/settings/map-fetching", dependencies=[Depends(require_console)])
    def map_fetching() -> dict[str, Any]:
        return controller.map_fetching()

    @app.put("/api/v1/settings/map-fetching", dependencies=[Depends(require_gm)])
    def put_map_fetching(body: Any = Body(None)) -> dict[str, Any]:
        return controller.set_map_fetching(body_map(body).get("map_fetching"))

    # --- the field's radio channel (channels.py, RFC 0001 Amendment 3) -------

    @app.get("/api/v1/radio", dependencies=[Depends(require_console)])
    def radio() -> dict[str, Any]:
        return controller.radio_settings()

    @app.put("/api/v1/radio/channel", dependencies=[Depends(require_gm)])
    def put_channel(body: Any = Body(None)) -> dict[str, Any]:
        spec = body_map(body)
        return controller.set_field_channel(spec.get("channel_hz"), spec.get("source", "manual"))

    @app.put("/api/v1/radio/region", dependencies=[Depends(require_gm)])
    def put_region(body: Any = Body(None)) -> dict[str, Any]:
        # The field's radio region (radio_region.py, RFC 0001 Amendment 12): no live game, no scan.
        return controller.set_field_region(body_map(body).get("region"))

    @app.post("/api/v1/radio/scan", status_code=202, dependencies=[Depends(require_gm)])
    def start_scan(body: Any = Body(None)) -> dict[str, Any]:
        return controller.start_scan(body_map(body).get("dwell_s"))

    @app.get("/api/v1/radio/scan", dependencies=[Depends(require_console)])
    def scan_status() -> dict[str, Any]:
        return {"scan": controller.scan_status()}

    @app.delete("/api/v1/radio/scan", dependencies=[Depends(require_gm)])
    def cancel_scan() -> dict[str, Any]:
        return controller.cancel_scan()

    @app.post("/api/v1/radio/random", dependencies=[Depends(require_gm)])
    def random_channel() -> dict[str, Any]:
        return {"suggestion": controller.random_channel()}

    # --- field image(s) and node positions (console field view) ----------------
    # One image, or one floor plan per level of a multi-story field (field_levels.py, ML-1 to ML-12).

    def levels_meta() -> dict[str, Any]:
        return levelsmod.load(controller.store)

    def level_or_404(level: int, write: bool = False) -> None:
        why = levelsmod.check_level(levels_meta(), level, write)
        if why is not None:
            raise (ControllerError(why) if write else HTTPException(404, why))

    def image_info(level: int) -> Optional[dict[str, Any]]:
        image = controller.store.field_image(level)
        if image is None:
            return None
        return {"content_type": image[0], "bytes": len(image[1]), "updated_at": image[2]}

    def get_image(level: int) -> Response:
        level_or_404(level)
        image = controller.store.field_image(level)
        if image is None:
            raise HTTPException(404, "no field image uploaded" if level == 0 else "no plan uploaded for this level")
        return Response(image[1], media_type=image[0], headers=NO_STORE)

    async def put_image(request: Request, level: int) -> dict[str, Any]:
        level_or_404(level, write=True)
        ctype = request.headers.get("content-type", "").split(";")[0].strip().lower()
        if ctype not in IMAGE_TYPES:
            raise HTTPException(415, f"the field image must be one of {sorted(IMAGE_TYPES)}")
        declared = request.headers.get("content-length")
        if declared is not None and declared.isdigit() and int(declared) > FIELD_IMAGE_MAX:
            raise HTTPException(413, f"the field image is over {FIELD_IMAGE_MAX} bytes")
        data = bytearray()
        async for chunk in request.stream():
            data.extend(chunk)
            if len(data) > FIELD_IMAGE_MAX:
                raise HTTPException(413, f"the field image is over {FIELD_IMAGE_MAX} bytes")
        if not data:
            raise HTTPException(400, "empty image")
        controller.store.set_field_image(ctype, bytes(data), level)
        # The control points were places on the old image (decision M9-4).
        dropped = georefmod.clear(controller.store, level)
        controller._emit({"type": "field_image", "level": level})
        if dropped:
            controller._emit({"type": "field_georef", "level": level, "georef": None})
        return {"content_type": ctype, "bytes": len(data), "level": level, "georef_cleared": dropped}

    def delete_image(level: int) -> dict[str, Any]:
        if not 0 <= level < levelsmod.LEVELS_MAX:
            raise HTTPException(404, f"level: 0 to {levelsmod.LEVELS_MAX - 1}")
        deleted = controller.store.delete_field_image(level)
        dropped = georefmod.clear(controller.store, level)
        if deleted:
            controller._emit({"type": "field_image", "level": level})
        if dropped:
            controller._emit({"type": "field_georef", "level": level, "georef": None})
        return {"deleted": deleted}

    def get_level_georef(level: int) -> dict[str, Any]:
        level_or_404(level)
        own = georefmod.load(controller.store, level)
        geo = own or georefmod.for_level(controller.store, level)
        return {"georef": geo.to_api() if geo else None, "own": own is not None}

    def put_level_georef(level: int, body: Any) -> dict[str, Any]:
        """Control points: two opposite corners of a north-up image, or 3-8 points (georef.py)."""
        level_or_404(level, write=True)
        if controller.store.field_image(level) is None:
            raise HTTPException(409, "upload the field image first: the points are places on it")
        spec = body_map(body)
        if set(spec) != {"points"}:
            raise ControllerError("the body is {\"points\": [{\"x\", \"y\", \"lat\", \"lon\"}, ...]}")
        try:
            geo = georefmod.Georef(georefmod.check_points(spec["points"]))
        except georefmod.GeorefError as exc:
            raise ControllerError(str(exc)) from None
        georefmod.save(controller.store, geo, level)
        out = geo.to_api()
        controller._emit({"type": "field_georef", "level": level, "georef": out})
        return {"georef": out}

    def delete_level_georef(level: int) -> dict[str, Any]:
        if not 0 <= level < levelsmod.LEVELS_MAX:
            raise HTTPException(404, f"level: 0 to {levelsmod.LEVELS_MAX - 1}")
        deleted = georefmod.clear(controller.store, level)
        if deleted:
            controller._emit({"type": "field_georef", "level": level, "georef": None})
        return {"deleted": deleted}

    @app.get("/api/v1/field", dependencies=[Depends(require_read)])
    def field_info() -> dict[str, Any]:
        """Whether a field image is uploaded (the console asks before fetching it), and the levels."""
        return {"image": image_info(0), "levels": levelsmod.view(controller.store)}

    @app.get("/api/v1/field/image", dependencies=[Depends(require_read)])
    def field_image() -> Response:
        return get_image(0)

    @app.put("/api/v1/field/image", dependencies=[Depends(require_gm)])
    async def put_field_image(request: Request) -> dict[str, Any]:
        return await put_image(request, 0)

    @app.delete("/api/v1/field/image", dependencies=[Depends(require_gm)])
    def delete_field_image() -> dict[str, Any]:
        return delete_image(0)

    @app.get("/api/v1/field/georef", dependencies=[Depends(require_read)])
    def get_georef() -> dict[str, Any]:
        geo = georefmod.load(controller.store)
        return {"georef": geo.to_api() if geo else None}

    @app.put("/api/v1/field/georef", dependencies=[Depends(require_gm)])
    def put_georef(body: Any = Body(None)) -> dict[str, Any]:
        return put_level_georef(0, body)

    @app.delete("/api/v1/field/georef", dependencies=[Depends(require_gm)])
    def delete_georef() -> dict[str, Any]:
        return delete_level_georef(0)

    @app.get("/api/v1/field/levels", dependencies=[Depends(require_read)])
    def field_levels() -> dict[str, Any]:
        return levelsmod.view(controller.store)

    @app.put("/api/v1/field/levels", dependencies=[Depends(require_gm)])
    def put_field_levels(body: Any = Body(None)) -> dict[str, Any]:
        """Levels on or off, their number (2-10) and names (field_levels.py)."""
        meta = levelsmod.check(body, levels_meta())
        removed = levelsmod.save(controller.store, meta)
        out = levelsmod.view(controller.store)
        controller._emit({"type": "field_levels", "levels": out})
        controller._emit(FEATURES_CHANGED)  # which levels are in use, and the features of the levels that went
        return {**out, "removed": removed}

    @app.get("/api/v1/field/levels/{level}/image", dependencies=[Depends(require_read)])
    def level_image(level: int) -> Response:
        return get_image(level)

    @app.put("/api/v1/field/levels/{level}/image", dependencies=[Depends(require_gm)])
    async def put_level_image(level: int, request: Request) -> dict[str, Any]:
        return await put_image(request, level)

    @app.delete("/api/v1/field/levels/{level}/image", dependencies=[Depends(require_gm)])
    def delete_level_image(level: int) -> dict[str, Any]:
        return delete_image(level)

    @app.get("/api/v1/field/levels/{level}/georef", dependencies=[Depends(require_read)])
    def level_georef(level: int) -> dict[str, Any]:
        return get_level_georef(level)

    @app.put("/api/v1/field/levels/{level}/georef", dependencies=[Depends(require_gm)])
    def put_level_georef_route(level: int, body: Any = Body(None)) -> dict[str, Any]:
        return put_level_georef(level, body)

    @app.delete("/api/v1/field/levels/{level}/georef", dependencies=[Depends(require_gm)])
    def delete_level_georef_route(level: int) -> dict[str, Any]:
        return delete_level_georef(level)

    @app.post("/api/v1/field/levels/{level}/from-map", dependencies=[Depends(require_gm)])
    def field_from_map(level: int, body: Any = Body(None)) -> dict[str, Any]:
        """The field loaded from a map (field_map.py, MF-19 to MF-30): the plan the GM's browser drew, its
        map position from its edges and the field boundary, written together or not at all (MF-26)."""
        level_or_404(level, write=True)
        spec = fieldmapmod.check(body, levels_meta(), level)
        boundary = spec["boundary"]
        boundary.pop("level")
        if mapmod.boundary_id(controller.store, level) is None \
                and controller.store.count_map_features() >= mapmod.FEATURES_MAX:
            raise HTTPException(409, f"the field has {mapmod.FEATURES_MAX} map features: delete one first")
        geo = spec["georef"]
        points = json.dumps([p.to_json() for p in geo.points], separators=(",", ":"))
        grid = spec["grid"]
        more = ((gridmod.setting(level), gridmod.dump(grid)),) if grid is not None else ()
        fid, new = controller.store.set_field_from_map(level, spec["content_type"], spec["data"],
                                                       georefmod.setting(level), points, boundary, more)
        out = geo.to_api()
        controller._emit({"type": "field_image", "level": level})
        controller._emit({"type": "field_georef", "level": level, "georef": out})
        if grid is not None:
            controller._emit({"type": "field_grid", "level": level, "grid": grid})
        controller._emit(FEATURES_CHANGED)
        return {"level": level, "content_type": spec["content_type"], "bytes": len(spec["data"]), "georef": out,
                "boundary": mapmod.view(feature_or_404(fid)), "boundary_new": new,
                "grid": gridmod.load(controller.store, level)}

    # --- the field grid (field_grid.py, decisions MF-81 to MF-93) ----------------

    def get_grid(level: int) -> dict[str, Any]:
        level_or_404(level)
        return {"level": level, "grid": gridmod.load(controller.store, level)}

    def put_grid(level: int, body: Any) -> dict[str, Any]:
        """On or off, rows (A, B, ...) and columns (1, 2, ...); any token reads it, the GM sets it."""
        level_or_404(level, write=True)
        grid = gridmod.check(body, gridmod.load(controller.store, level))
        gridmod.save(controller.store, level, grid)
        controller._emit({"type": "field_grid", "level": level, "grid": grid})
        return {"level": level, "grid": grid}

    @app.get("/api/v1/field/grid", dependencies=[Depends(require_read)])
    def field_grid() -> dict[str, Any]:
        return get_grid(0)

    @app.put("/api/v1/field/grid", dependencies=[Depends(require_gm)])
    def put_field_grid(body: Any = Body(None)) -> dict[str, Any]:
        return put_grid(0, body)

    @app.get("/api/v1/field/levels/{level}/grid", dependencies=[Depends(require_read)])
    def level_grid(level: int) -> dict[str, Any]:
        return get_grid(level)

    @app.put("/api/v1/field/levels/{level}/grid", dependencies=[Depends(require_gm)])
    def put_level_grid(level: int, body: Any = Body(None)) -> dict[str, Any]:
        return put_grid(level, body)

    # --- map features (map_features.py, decisions MF-0 to MF-16) ----------------

    def feature_or_404(feature_id: int) -> dict[str, Any]:
        row = controller.store.map_feature(feature_id)
        if row is None:
            raise HTTPException(404, "no such map feature")
        return row

    @app.get("/api/v1/field/features")
    def field_features(v: Viewer = Depends(require_read)) -> dict[str, Any]:
        """What this token may see (MF-3): staff everything, a player their team's too, else everyone's."""
        return {"features": mapmod.visible(controller.store, v)}

    def one_boundary(data: dict[str, Any], except_id: Optional[int] = None) -> None:
        if data["type"] == mapmod.BOUNDARY and mapmod.boundary_id(controller.store, data["level"], except_id):
            raise HTTPException(409, "this level already has a field boundary: change that one")

    @app.post("/api/v1/field/features", status_code=201, dependencies=[Depends(require_gm)])
    def add_field_feature(body: Any = Body(None)) -> dict[str, Any]:
        data = mapmod.check(body, levels_meta())
        one_boundary(data)
        if controller.store.count_map_features() >= mapmod.FEATURES_MAX:
            raise HTTPException(409, f"the field has {mapmod.FEATURES_MAX} map features: delete one first")
        level = data.pop("level")
        fid = controller.store.add_map_feature(level, data)
        controller._emit(FEATURES_CHANGED)
        return mapmod.view(feature_or_404(fid))

    @app.put("/api/v1/field/features/{feature_id}", dependencies=[Depends(require_gm)])
    def put_field_feature(feature_id: int, body: Any = Body(None)) -> dict[str, Any]:
        feature_or_404(feature_id)
        data = mapmod.check(body, levels_meta())
        one_boundary(data, feature_id)
        controller.store.put_map_feature(feature_id, data.pop("level"), data)
        controller._emit(FEATURES_CHANGED)
        return mapmod.view(feature_or_404(feature_id))

    @app.delete("/api/v1/field/features/{feature_id}", dependencies=[Depends(require_gm)])
    def delete_field_feature(feature_id: int) -> dict[str, Any]:
        feature_or_404(feature_id)
        controller.store.delete_map_feature(feature_id)
        controller._emit(FEATURES_CHANGED)
        return {"deleted": True}

    # --- the indoor BLE beacon registry (beacons.py, decisions BLE-1 to BLE-9) -------------

    def beacon_or_404(beacon_id: str) -> dict[str, Any]:
        try:
            major, minor = beaconsmod.parse_id(beacon_id)
        except ControllerError:
            raise HTTPException(404, "no such beacon") from None
        row = controller.store.beacon(major, minor)
        if row is None:
            raise HTTPException(404, "no such beacon")
        return row

    @app.get("/api/v1/beacons")
    def beacons_list(v: Viewer = Depends(require_read)) -> JSONResponse:
        """Staff the whole registry; everyone else each beacon's id and uuid (what a phone listens for). The
        Field Boxes of the live game are in it as beacons of their own (box_beacons.py); staff also get the
        field's box-beacon setting."""
        live = controller.game
        game = controller.store.game(live["id"]) if live else None
        out: dict[str, Any] = {"beacons": boxbeacons.registry(controller, v),
                               "ble_interval_s": beaconsmod.interval(game)}
        if visibility.is_staff(v):
            out["box_beacons"] = boxbeacons.status(controller)
        return JSONResponse(out, headers=NO_STORE)

    @app.put("/api/v1/box-beacons", dependencies=[Depends(require_gm)])
    def box_beacons_put(body: Any = Body(None)) -> dict[str, Any]:
        """The field's setting: whether the boxes advertise (the next join says so to the boxes; the registry
        stops listing them at once)."""
        if not isinstance(body, dict) or set(body) != {"enabled"}:
            raise ControllerError('the body is {"enabled": true|false}')
        out = boxbeacons.set_enabled(controller, body["enabled"])
        controller._emit(BEACONS_CHANGED)
        return out

    @app.put("/api/v1/box-beacons/{node_id}", dependencies=[Depends(require_gm)])
    def box_beacon_put(node_id: int, body: Any = Body(None)) -> dict[str, Any]:
        out = boxbeacons.update_box(controller, node_id, body)
        controller._emit(BEACONS_CHANGED)
        return out

    @app.post("/api/v1/beacons", status_code=201, dependencies=[Depends(require_gm)])
    def beacon_add(body: Any = Body(None)) -> dict[str, Any]:
        data = beaconsmod.check(body, levels_meta())
        if controller.store.count_beacons() >= beaconsmod.BEACONS_MAX:
            raise HTTPException(409, f"the field has {beaconsmod.BEACONS_MAX} beacons: delete one first")
        major, minor, level = data.pop("major"), data.pop("minor"), data.pop("level")
        if not controller.store.add_beacon(major, minor, level, data):
            raise HTTPException(409, f"a beacon {major}:{minor} is already in the registry: change that one")
        controller._emit(BEACONS_CHANGED)
        return beaconsmod.view(beacon_or_404(beaconsmod.beacon_id(major, minor)))

    @app.put("/api/v1/beacons/{beacon_id}", dependencies=[Depends(require_gm)])
    def beacon_put(beacon_id: str, body: Any = Body(None)) -> dict[str, Any]:
        beacon_or_404(beacon_id)
        data = beaconsmod.check(body, levels_meta(), beacon_id)
        major, minor, level = data.pop("major"), data.pop("minor"), data.pop("level")
        controller.store.put_beacon(major, minor, level, data)
        controller._emit(BEACONS_CHANGED)
        return beaconsmod.view(beacon_or_404(beacon_id))

    @app.delete("/api/v1/beacons/{beacon_id}", dependencies=[Depends(require_gm)])
    def beacon_delete(beacon_id: str) -> dict[str, Any]:
        row = beacon_or_404(beacon_id)
        controller.store.delete_beacon(row["major"], row["minor"])
        controller._emit(BEACONS_CHANGED)
        return {"deleted": True}

    @app.get("/api/v1/atak", dependencies=[Depends(require_console)])
    def atak_status() -> dict[str, Any]:
        if controller.atak is None:
            return {"enabled": False}
        return controller.atak.status()

    @app.get("/api/v1/games/{game_id}/positions", dependencies=[Depends(require_read)])
    def positions(game_id: int) -> dict[str, Any]:
        controller.get_game(game_id)  # 404 for an unknown game
        return {str(k): v for k, v in controller.store.positions(game_id).items()}

    @app.put("/api/v1/games/{game_id}/positions/{node_id}", dependencies=[Depends(require_gm)])
    def put_position(game_id: int, node_id: int, body: Any = Body(None)) -> dict[str, Any]:
        controller.get_game(game_id)
        spec = body_map(body)
        if not 0 <= node_id <= 0xFFFE:
            raise ControllerError("node id: 0-65534")
        xy = []
        for name in ("x", "y"):
            v = spec.get(name)
            if isinstance(v, bool) or not isinstance(v, (int, float)) or not math.isfinite(v) \
                    or not 0.0 <= v <= 1.0:
                raise ControllerError(f"{name}: a number from 0 to 1 (fraction of the image)")
            xy.append(float(v))
        level = spec.get("level")  # absent or null: the level it is on (decision ML-4)
        if level is not None:
            if isinstance(level, bool) or not isinstance(level, int):
                raise ControllerError("level: a level in use, from 0")
            level_or_404(level, write=True)
        level = controller.store.set_position(game_id, node_id, xy[0], xy[1], level)
        msg = {"type": "position", "game": game_id, "node_id": node_id, "x": xy[0], "y": xy[1], "level": level}
        controller._emit(msg)
        if boxbeacons.is_live_box(controller, game_id, node_id):
            controller._emit(BEACONS_CHANGED)  # a box's beacon is its place: it moves with it (box_beacons.py)
        return msg

    # --- field and team branding (branding.py, decisions BR1-BR24) ----------------

    def public_read(request: Request) -> None:
        if not branding.rate.allow(client_of(request)):
            raise HTTPException(429, "too many requests from this address; wait a minute")

    def not_modified(request: Request, tag: str) -> bool:
        wanted = request.headers.get("if-none-match")
        if not wanted:
            return False
        return wanted.strip() == "*" or any(t.strip().removeprefix("W/") == tag for t in wanted.split(","))

    def image_response(request: Request, img: dict[str, Any], cache: str) -> Response:
        tag = etag(img["id"])
        headers = {"ETag": tag, "Cache-Control": cache, **IMAGE_HEADERS}
        if not_modified(request, tag):
            return Response(status_code=304, headers=headers)
        return Response(img["data"], media_type=img["content_type"], headers=headers)

    async def read_upload(request: Request, limit: int, what: str) -> tuple[bytes, str]:
        ctype = request.headers.get("content-type", "").split(";")[0].strip().lower()
        declared = request.headers.get("content-length")
        if declared is not None and declared.isdigit() and int(declared) > limit:
            raise HTTPException(413, f"the {what} is over {limit} bytes")
        data = bytearray()
        async for chunk in request.stream():
            data.extend(chunk)
            if len(data) > limit:
                raise HTTPException(413, f"the {what} is over {limit} bytes")
        return bytes(data), ctype

    def slot_of(slot: str) -> images.Limits:
        if slot not in SLOTS:
            raise HTTPException(404, "the field's branding images are 'logo' and 'wallpaper'")
        return SLOTS[slot]

    @app.get("/api/v1/field/branding")
    def field_branding(request: Request) -> Response:
        """No token: anyone who can reach the field's API (players before or right after check-in)."""
        public_read(request)
        view = branding.view()
        headers = {"ETag": view["etag"], "Cache-Control": "no-cache"}
        if not_modified(request, view["etag"]):
            return Response(status_code=304, headers=headers)
        return JSONResponse(view, headers=headers)

    @app.put("/api/v1/field/branding", dependencies=[Depends(require_gm)])
    def put_field_branding(body: Any = Body(None)) -> dict[str, Any]:
        return branding.set_field(body_map(body))

    @app.get("/api/v1/field/branding/{slot}")
    def field_branding_image(slot: str, request: Request) -> Response:
        slot_of(slot)
        public_read(request)
        img = branding.image(slot)
        if img is None:
            raise HTTPException(404, f"no {slot} uploaded")
        return image_response(request, img, "no-cache")

    @app.put("/api/v1/field/branding/{slot}", dependencies=[Depends(require_gm)])
    async def put_field_branding_image(slot: str, request: Request) -> dict[str, Any]:
        limits = slot_of(slot)
        data, ctype = await read_upload(request, limits.max_bytes, slot)
        return branding.put_image(slot, data, ctype)

    @app.delete("/api/v1/field/branding/{slot}", dependencies=[Depends(require_gm)])
    def delete_field_branding_image(slot: str) -> dict[str, Any]:
        slot_of(slot)
        return branding.delete_image(slot)

    @app.post("/api/v1/crests", dependencies=[Depends(require_gm)])
    async def post_crest(request: Request) -> JSONResponse:
        data, ctype = await read_upload(request, images.CREST.max_bytes, "crest")
        out, created = branding.add_crest(data, ctype)
        return JSONResponse(out, status_code=201 if created else 200)

    @app.get("/api/v1/crests/{crest_id}")
    def get_crest(crest_id: str, request: Request) -> Response:
        public_read(request)
        img = branding.crest(crest_id)
        if img is None:
            raise HTTPException(404, "no such crest")
        # A crest's id is its content's hash: the same URL never shows another image.
        return image_response(request, img, "public, max-age=31536000, immutable")

    @app.get("/api/v1/team-presets", dependencies=[Depends(require_console)])
    def team_presets() -> list[dict[str, Any]]:
        return branding.team_presets()

    @app.post("/api/v1/team-presets", status_code=201, dependencies=[Depends(require_gm)])
    def team_preset_add(body: Any = Body(None)) -> dict[str, Any]:
        return branding.save_team_preset(body_map(body))

    @app.put("/api/v1/team-presets/{preset_id}", dependencies=[Depends(require_gm)])
    def team_preset_put(preset_id: int, body: Any = Body(None)) -> dict[str, Any]:
        return branding.save_team_preset(body_map(body), preset_id)

    @app.delete("/api/v1/team-presets/{preset_id}", dependencies=[Depends(require_gm)])
    def team_preset_delete(preset_id: int) -> dict[str, Any]:
        return branding.delete_team_preset(preset_id)

    @app.get("/api/v1/games/{game_id}/teams")
    def game_teams(game_id: int, request: Request) -> dict[str, Any]:
        public_read(request)
        return branding.game_teams(game_id)

    @app.put("/api/v1/games/{game_id}/teams/{team}", dependencies=[Depends(require_gm)])
    def game_team_put(game_id: int, team: str, body: Any = Body(None)) -> dict[str, Any]:
        return controller.set_team_info(game_id, team, body_map(body))

    # --- the field CA (ADR-P3-9, P3-8) -------------------------------------------

    @app.get("/api/v1/controller/https")
    def field_https() -> JSONResponse:
        """No token: the HTTPS port (0: off). The console on plain HTTP asks it before it would send a token,
        which this controller refuses over HTTP (guard.py, FLD-4)."""
        return JSONResponse({"port": https_port}, headers=NO_STORE)

    @app.get("/api/v1/controller/ca")
    def field_ca() -> Response:
        """The field CA's certificate, no token: phones check it against the poster's or the join
        payload's fingerprint and pin it (protocol/checkin.md)."""
        if ca_pem is None:
            raise HTTPException(404, "HTTPS is off on this controller ([api] tls_port = 0)")
        import hashlib  # noqa: PLC0415

        from cryptography import x509  # noqa: PLC0415
        from cryptography.hazmat.primitives import serialization  # noqa: PLC0415

        der = x509.load_pem_x509_certificate(ca_pem).public_bytes(serialization.Encoding.DER)
        return Response(ca_pem, media_type="application/x-pem-file",
                        headers={"X-Atalaia-CA-SHA256": hashlib.sha256(der).hexdigest(),
                                 "Cache-Control": "no-cache"})

    # --- the I/O pod's settings over the radio (pod_config.py, protocol/pod-config.md) ---

    def pod_config() -> Any:
        if controller.pod_config is None:
            raise HTTPException(503, "pod settings are not set up on this controller")
        return controller.pod_config

    @app.get("/api/v1/pod-config", dependencies=[Depends(require_gm)])
    def pod_config_status() -> dict[str, Any]:
        return pod_config().status()

    @app.delete("/api/v1/pod-config", dependencies=[Depends(require_gm)])
    def pod_config_cancel() -> dict[str, Any]:
        return {"cancelled": pod_config().cancel()}

    @app.post("/api/v1/pod-config/{node_id}", dependencies=[Depends(require_gm)])
    def pod_config_push(node_id: int, body: Any = Body(None)) -> dict[str, Any]:
        return pod_config().push(node_id, body if body is not None else {})

    # --- firmware updates (firmware_updates.py, protocol/firmware-update.md) -----------

    def firmware() -> Any:
        if controller.firmware is None:
            raise HTTPException(503, "firmware updates are not set up on this controller")
        return controller.firmware

    @app.get("/api/v1/firmware", dependencies=[Depends(require_gm)])
    def firmware_status() -> dict[str, Any]:
        return firmware().status()

    @app.post("/api/v1/firmware", status_code=201, dependencies=[Depends(require_gm)])
    async def firmware_upload(request: Request, platform: str = "", version: str = "",
                              signature: str = "") -> dict[str, Any]:
        from .firmware_updates import SLOT_SIZE  # noqa: PLC0415

        data, _ = await read_upload(request, SLOT_SIZE, "firmware image")
        return firmware().add(data, platform, version, signature)

    @app.delete("/api/v1/firmware/updates", dependencies=[Depends(require_gm)])
    def firmware_cancel() -> dict[str, Any]:
        return {"cancelled": firmware().cancel()}

    @app.delete("/api/v1/firmware/{release_id}", dependencies=[Depends(require_gm)])
    def firmware_delete(release_id: str) -> dict[str, Any]:
        firmware().remove(release_id)
        return {"deleted": release_id}

    @app.post("/api/v1/firmware/{release_id}/install", dependencies=[Depends(require_gm)])
    def firmware_install(release_id: str, body: Any = Body(None)) -> dict[str, Any]:
        return firmware().install(release_id, body_map(body).get("nodes"))

    @app.get("/api/v1/firmware/{release_id}/release")
    def firmware_release_text(release_id: str) -> Response:
        """For the boxes, no token: the release's manifest and signature, which the box verifies."""
        return Response(firmware().release_text(release_id), media_type="text/plain; charset=utf-8",
                        headers={"Cache-Control": "no-store"})

    @app.get("/api/v1/firmware/{release_id}/image")
    def firmware_image(release_id: str) -> Response:
        from fastapi.responses import FileResponse  # noqa: PLC0415

        return FileResponse(firmware().image_path(release_id), media_type="application/octet-stream",
                            headers={"Cache-Control": "no-store"})

    @app.post("/api/v1/firmware/report")
    async def firmware_report(request: Request) -> dict[str, Any]:
        """A box's report on its update: no token, the live game's key signs it (an HMAC)."""
        from .firmware_updates import REPORT_MAX  # noqa: PLC0415

        data, _ = await read_upload(request, REPORT_MAX, "report")
        return firmware().report(data, request.headers.get("x-atalaia-mac"))

    # --- adopting boxes (protocol/adoption.md): GM only, never cached --------------------

    def adoption() -> Any:
        if controller.adoption is None:
            raise HTTPException(503, "adoption is not set up on this controller")
        return controller.adoption

    @app.get("/api/v1/adopt", dependencies=[Depends(require_gm)])
    def adopt_info() -> JSONResponse:
        return JSONResponse(adoption().info(), headers=NO_STORE)

    @app.post("/api/v1/adopt/card", dependencies=[Depends(require_gm)])
    def adopt_card() -> JSONResponse:
        """The NFC field card's bytes: the field join key, the field's master secret."""
        return JSONResponse(adoption().field_card(), headers=NO_STORE)

    @app.post("/api/v1/adopt/usb/scan", dependencies=[Depends(require_gm)])
    def adopt_usb_scan() -> JSONResponse:
        return JSONResponse(adoption().scan(), headers=NO_STORE)

    @app.post("/api/v1/adopt/usb", dependencies=[Depends(require_gm)])
    def adopt_usb(body: Any = Body(None)) -> JSONResponse:
        b = body_map(body)
        return JSONResponse(adoption().adopt_usb(b.get("port"), b.get("mac"), b.get("pin")), headers=NO_STORE)

    def pairing() -> Any:
        if controller.pairing is None:
            raise HTTPException(503, "pairing needs the field join key")
        return controller.pairing

    @app.get("/api/v1/adopt/pair", dependencies=[Depends(require_gm)])
    def adopt_pair_status() -> JSONResponse:
        return JSONResponse(pairing().status(), headers=NO_STORE)

    @app.post("/api/v1/adopt/pair/listen", dependencies=[Depends(require_gm)])
    def adopt_pair_listen() -> JSONResponse:
        return JSONResponse(pairing().listen(), headers=NO_STORE)

    @app.post("/api/v1/adopt/pair", dependencies=[Depends(require_gm)])
    def adopt_pair(body: Any = Body(None)) -> JSONResponse:
        b = body_map(body)
        return JSONResponse(pairing().pair(b.get("pair_id"), b.get("code")), headers=NO_STORE)

    # --- field check-in (ADR-P3-13, protocol/checkin.md) ------------------------------

    @app.get("/api/v1/checkin")
    def checkin_info(request: Request) -> JSONResponse:
        svc = need_checkin()
        if not svc.info_rate.allow(client_of(request)):
            raise HTTPException(429, "too many requests from this address; wait a minute")
        return JSONResponse(svc.info(), headers=NO_STORE)

    @app.get("/api/v1/checkin/challenge")
    def checkin_challenge(request: Request) -> JSONResponse:
        svc = need_checkin()
        if not svc.info_rate.allow(client_of(request)):
            raise HTTPException(429, "too many requests from this address; wait a minute")
        return JSONResponse(svc.challenge(), headers=NO_STORE)

    @app.post("/api/v1/checkin")
    def checkin_post(request: Request, body: Any = Body(None)) -> JSONResponse:
        out, created = need_checkin().check_in(body_map(body), client_of(request))
        return JSONResponse(out, status_code=201 if created else 200, headers=NO_STORE)

    @app.post("/api/v1/checkin/token")
    def checkin_token(v: Viewer = Depends(require_player)) -> JSONResponse:
        return JSONResponse(need_checkin().refresh_token(v), headers=NO_STORE)

    @app.get("/api/v1/checkin/me")
    def checkin_me(v: Viewer = Depends(require_player)) -> JSONResponse:
        return JSONResponse(need_checkin().me(v), headers=NO_STORE)

    @app.delete("/api/v1/checkin/me")
    def checkin_leave(v: Viewer = Depends(require_player)) -> dict[str, Any]:
        return need_checkin().leave(v)

    @app.put("/api/v1/checkin/me/replicas")
    def checkin_replicas(v: Viewer = Depends(require_player), body: Any = Body(None)) -> dict[str, Any]:
        return need_checkin().put_my_replicas(v, body_map(body))

    @app.put("/api/v1/checkin/me/position-sharing")
    def checkin_position_sharing(v: Viewer = Depends(require_player), body: Any = Body(None)) -> JSONResponse:
        return JSONResponse(need_checkin().set_position_sharing(v, body_map(body)), headers=NO_STORE)

    @app.put("/api/v1/checkin/me/marshal-key")
    def checkin_marshal_key(v: Viewer = Depends(require_player), body: Any = Body(None)) -> dict[str, Any]:
        if v.role != "marshal":
            raise HTTPException(403, "only a marshal registers a signing key (the GM gives the role)")
        return need_checkin().register_my_key(v, body_map(body))

    @app.get("/api/v1/games/{game_id}/checkins")
    def checkins_list(game_id: int, v: Viewer = Depends(require_read)) -> JSONResponse:
        return JSONResponse(need_checkin().list_checkins(v, game_id), headers=NO_STORE)

    @app.get("/api/v1/games/{game_id}/checkins.csv", dependencies=[Depends(require_gm)])
    def checkins_csv(game_id: int) -> Response:
        text = need_checkin().csv_export(game_id)
        return Response(text.encode("utf-8-sig"), media_type="text/csv; charset=utf-8",
                        headers={**NO_STORE,
                                 "Content-Disposition": f'attachment; filename="checkins-{game_id}.csv"'})

    @app.post("/api/v1/games/{game_id}/checkins/import", dependencies=[Depends(require_gm)])
    def checkins_import(game_id: int, body: Any = Body(None)) -> JSONResponse:
        try:
            answer = need_checkin().import_registrations(game_id, body_map(body))
        except checkinmod.ImportRefused as exc:
            out: dict[str, Any] = {"detail": exc.code}
            if exc.line is not None:
                out["line"] = exc.line
            return JSONResponse(out, status_code=exc.status, headers=NO_STORE)
        return JSONResponse(answer, headers=NO_STORE)

    @app.post("/api/v1/games/{game_id}/checkins", status_code=201)
    def checkins_manual(game_id: int, v: Viewer = Depends(require_read), body: Any = Body(None)) -> dict[str, Any]:
        return need_checkin().manual_checkin(v, game_id, body_map(body))

    @app.patch("/api/v1/games/{game_id}/checkins/{player_id}")
    def checkins_patch(game_id: int, player_id: str, v: Viewer = Depends(require_read),
                       body: Any = Body(None)) -> dict[str, Any]:
        return need_checkin().patch_checkin(v, game_id, player_id, body_map(body))

    @app.delete("/api/v1/games/{game_id}/checkins/{player_id}")
    def checkins_remove(game_id: int, player_id: str, v: Viewer = Depends(require_read)) -> dict[str, Any]:
        return need_checkin().remove_checkin(v, game_id, player_id)

    @app.post("/api/v1/games/{game_id}/checkins/ticket")
    def checkins_ticket(game_id: int, v: Viewer = Depends(require_read), body: Any = Body(None)) -> dict[str, Any]:
        return need_checkin().ticket_checkin(v, game_id, body_map(body))

    # --- the site server's schedule (plan phase 16, schedule.py) ------------------------------

    @app.get("/api/v1/schedule", dependencies=[Depends(require_console)])
    def schedule_list() -> JSONResponse:
        return JSONResponse(schedulemod.schedule(controller), headers=NO_STORE)

    @app.post("/api/v1/schedule/{scheduled_game_id}/game", status_code=201, dependencies=[Depends(require_gm)])
    def schedule_game(scheduled_game_id: str, body: Any = Body(None)) -> dict[str, Any]:
        return schedulemod.create_game(controller, scheduled_game_id, body if body is not None else {})

    @app.get("/api/v1/games/{game_id}/chrono-list")
    def chrono_list(game_id: int, v: Viewer = Depends(require_read)) -> JSONResponse:
        return JSONResponse(need_checkin().chrono_list(v, game_id), headers=NO_STORE)

    @app.post("/api/v1/games/{game_id}/checkin/open", dependencies=[Depends(require_gm)])
    def checkin_open(game_id: int) -> dict[str, Any]:
        return need_checkin().set_open(game_id, True)

    @app.post("/api/v1/games/{game_id}/checkin/close", dependencies=[Depends(require_gm)])
    def checkin_close(game_id: int) -> dict[str, Any]:
        return need_checkin().set_open(game_id, False)

    @app.post("/api/v1/games/{game_id}/tags")
    def player_tag(game_id: int, v: Viewer = Depends(require_read), body: Any = Body(None)) -> JSONResponse:
        return JSONResponse(player_tags.issue(controller, v, game_id, body_map(body)), headers=NO_STORE)

    @app.post("/api/v1/chrono/readings")
    def chrono_readings(v: Viewer = Depends(require_read), body: Any = Body(None)) -> dict[str, Any]:
        return need_checkin().upload_readings(v, body_map(body))

    @app.get("/api/v1/marshals", dependencies=[Depends(require_gm)])
    def marshals() -> list[dict[str, Any]]:
        return need_checkin().marshals()

    @app.post("/api/v1/marshals", status_code=201, dependencies=[Depends(require_gm)])
    def marshal_add(body: Any = Body(None)) -> dict[str, Any]:
        return need_checkin().add_marshal(body_map(body))

    @app.patch("/api/v1/marshals/{marshal_id}", dependencies=[Depends(require_gm)])
    def marshal_patch(marshal_id: str, body: Any = Body(None)) -> dict[str, Any]:
        return need_checkin().patch_marshal(marshal_id, body_map(body))

    @app.delete("/api/v1/marshals/{marshal_id}", dependencies=[Depends(require_gm)])
    def marshal_remove(marshal_id: str) -> dict[str, Any]:
        return need_checkin().remove_marshal(marshal_id)

    @app.get("/api/v1/checkin/settings", dependencies=[Depends(require_gm)])
    def checkin_settings() -> dict[str, Any]:
        return need_checkin().settings()

    @app.put("/api/v1/checkin/settings", dependencies=[Depends(require_gm)])
    def checkin_settings_put(body: Any = Body(None)) -> dict[str, Any]:
        return need_checkin().set_settings(body_map(body))

    @app.get("/api/v1/checkin/poster", dependencies=[Depends(require_gm)])
    def checkin_poster() -> dict[str, Any]:
        return need_checkin().poster()

    @app.put("/api/v1/checkin/poster", dependencies=[Depends(require_gm)])
    def checkin_poster_put(body: Any = Body(None)) -> dict[str, Any]:
        return need_checkin().set_poster(body_map(body))

    @app.post("/api/v1/checkin/poster/printed", dependencies=[Depends(require_gm)])
    def checkin_poster_printed() -> dict[str, Any]:
        return need_checkin().mark_poster_printed()

    @app.get("/api/v1/scoreboard-link", dependencies=[Depends(require_gm)])
    def scoreboard_link() -> JSONResponse:
        """The scoreboard's address with the read token, for the console's "share with players" QR code
        (decision PD13): http://<host>:<port>/scoreboard#token=<read token> for each address the poster
        lists (the app's Player > Follow a game takes it); then, when HTTPS is on, the poster's https
        addresses with the field CA's SHA-256 as ``&ca=<64 hex>`` in the fragment (never sent to the
        server), which the app fetches from /api/v1/controller/ca, checks and pins. Secret: never cached."""
        links = field_links("/scoreboard", auth.read_token, ca=True)
        return JSONResponse({"links": links}, headers=NO_STORE)

    def field_links(page: str, token: str, ca: bool) -> list[str]:
        """``<address><page>#token=<token>`` for every address of this controller the check-in poster lists
        (http on the API port, then https with ``&ca=`` when asked and the field has a CA)."""
        if checkin is None:
            return []
        hosts: list[str] = []
        fields = checkin.poster_fields()
        for u in fields["urls"]:
            host = url_host(u)
            if host and host not in hosts:
                hosts.append(host)
        links = [f"http://{'[' + h + ']' if ':' in h else h}:{controller.cfg.api_port}{page}#token={token}"
                 for h in hosts]
        if fields["ca_sha256"]:
            suffix = f"&ca={fields['ca_sha256'].hex()}" if ca else ""
            links += [f"{u}{page}#token={token}{suffix}" for u in fields["urls"]]
        return links

    # --- access tokens (access_tokens.py): the main GM token only ---------------------------------

    @app.exception_handler(acc.TokenError)
    async def token_error(request: Request, exc: acc.TokenError):
        return JSONResponse({"detail": str(exc)}, status_code=exc.status, headers=NO_STORE)

    @app.post("/api/v1/tokens", status_code=201, dependencies=[Depends(require_main_gm)])
    def token_create(body: Any = Body(None)) -> JSONResponse:
        """Makes an access token: {label, scope: read|gm|marshals, ttl_s?, game_id?}. The token is in this
        answer and nowhere else, ever; ``links`` are addresses that log a phone in (a QR code)."""
        made = controller.access_tokens.create(body_map(body))
        page = "/scoreboard" if made["scope"] == "read" else "/console/"
        made["links"] = field_links(page, made["token"], ca=made["scope"] == "read")
        return JSONResponse(made, status_code=201, headers=NO_STORE)

    @app.get("/api/v1/tokens", dependencies=[Depends(require_main_gm)])
    def token_list() -> JSONResponse:
        return JSONResponse({"tokens": controller.access_tokens.list(), "scopes": list(acc.SCOPES),
                             "default_ttl_s": acc.DEFAULT_TTL_S, "max_ttl_s": acc.MAX_TTL_S,
                             "min_ttl_s": acc.MIN_TTL_S}, headers=NO_STORE)

    @app.get("/api/v1/tokens/audit", dependencies=[Depends(require_main_gm)])
    def token_audit(limit: int = 200) -> JSONResponse:
        return JSONResponse({"audit": controller.access_tokens.audit(limit)}, headers=NO_STORE)

    @app.delete("/api/v1/tokens/{token_id}", dependencies=[Depends(require_main_gm)])
    def token_revoke(token_id: str) -> JSONResponse:
        return JSONResponse(controller.access_tokens.revoke(token_id), headers=NO_STORE)

    def own_or_gm(v: Viewer, player_id: str) -> None:
        if not (v.is_gm_token or (v.kind == "player" and v.player_id == player_id)):
            raise HTTPException(403, "the GM token, or the player's own token")

    @app.get("/api/v1/players/{player_id}/chrono")
    def player_chrono(player_id: str, v: Viewer = Depends(require_read)) -> JSONResponse:
        own_or_gm(v, player_id)
        return JSONResponse({"player_id": player_id, "readings": need_checkin().player_readings(player_id)},
                            headers=NO_STORE)

    @app.delete("/api/v1/players/{player_id}/chrono")
    def player_chrono_erase(player_id: str, v: Viewer = Depends(require_read)) -> dict[str, Any]:
        own_or_gm(v, player_id)
        return need_checkin().erase_chrono(player_id)  # other fields' copies of them too (S14-5)

    @app.delete("/api/v1/players/{player_id}", dependencies=[Depends(require_gm)])
    def player_erase(player_id: str, chrono: bool = False) -> dict[str, Any]:
        return need_checkin().erase_player(player_id, chrono_too=chrono)

    # --- player positions (ADR-P3-6) -------------------------------------------------

    @app.post("/api/v1/positions")
    def positions_post(v: Viewer = Depends(require_player), body: Any = Body(None)) -> dict[str, Any]:
        if players is None:
            raise HTTPException(503, "positions are not set up on this controller")
        return players.report(v, body)

    @app.get("/api/v1/positions")
    def positions_get(v: Viewer = Depends(require_read)) -> JSONResponse:
        if players is None:
            raise HTTPException(503, "positions are not set up on this controller")
        return JSONResponse({"positions": players.visible(v)}, headers=NO_STORE)

    # --- Android props on Wi-Fi (prop_link.py) ----------------------------------------

    @app.websocket("/api/v1/prop")
    async def prop_link(ws: WebSocket) -> None:
        links = controller.prop_links
        if links is None:
            await ws.close(code=4404)
            return
        await links.serve(ws)

    # --- the GM console and the scoreboard: static files, no build step -------

    if CONSOLE_DIR.is_dir():
        @app.get("/", include_in_schema=False)
        def root() -> RedirectResponse:
            return RedirectResponse("/console/")

        @app.get("/console", include_in_schema=False)
        def console_slash() -> RedirectResponse:
            return RedirectResponse("/console/")

        @app.get("/scoreboard", include_in_schema=False)
        def scoreboard() -> RedirectResponse:
            return RedirectResponse("/console/scoreboard.html")

        app.mount("/console", StaticFiles(directory=CONSOLE_DIR, html=True), name="console")

        @app.middleware("http")
        async def security_headers(request: Request, call_next):
            response = await call_next(request)
            if request.url.path.startswith("/console"):
                # The field's map-fetching setting (LEG-50): off, even the field-map page gets the strict headers,
                # so the browser reaches no map service from it whatever the page's script does.
                headers = (FIELD_MAP_HEADERS if request.url.path == FIELD_MAP_PAGE and controller.map_fetching_on()
                           else SECURITY_HEADERS)
                for k, v in headers.items():
                    response.headers.setdefault(k, v)
            return response

    @app.websocket("/api/v1/stream")
    async def stream(ws: WebSocket) -> None:
        # Authorization header, the token subprotocol or, deprecated, ?token= (stream_auth.py, LIVE2-1).
        stream_tok = stream_token(ws.scope)
        v = auth.viewer(stream_tok)
        if v is None:
            await ws.close(code=4401)
            return
        await ws.accept(subprotocol=accepted_subprotocol(ws.scope))
        queue = hub.subscribe(v)
        try:
            await ws.send_json(_snapshot(controller, v))

            async def sender() -> None:
                while True:
                    msg = await queue.get()
                    if msg is None:
                        await ws.close(code=4408)  # too slow: reconnect for a fresh snapshot
                        return
                    if isinstance(msg, tuple):  # ("close", code): e.g. 4409, fetch a new token
                        await ws.close(code=msg[1])
                        return
                    await ws.send_json(msg)

            async def receiver() -> None:
                while True:
                    msg = await ws.receive_json()
                    if isinstance(msg, dict) and msg.get("type") == "ping":
                        await ws.send_json({"type": "pong"})

            async def expiry() -> None:
                # An access token that expires or is revoked ends its open stream (within 5 s).
                if not (stream_tok and stream_tok.startswith(acc.PREFIX)):
                    await asyncio.Event().wait()
                while True:
                    await asyncio.sleep(acc.STREAM_RECHECK_S)
                    if auth.viewer(stream_tok) is None:
                        await ws.close(code=4401)
                        return

            tasks = [asyncio.ensure_future(sender()), asyncio.ensure_future(receiver()),
                     asyncio.ensure_future(expiry())]
            done, pending = await asyncio.wait(tasks, return_when=asyncio.FIRST_COMPLETED)
            for task in pending:
                task.cancel()
            for task in done:
                exc = task.exception()
                if exc is not None and not isinstance(exc, WebSocketDisconnect):
                    raise exc
        except WebSocketDisconnect:
            pass
        finally:
            hub.unsubscribe(queue)

    return app


# Same-origin only: no inline scripts or styles, nothing from other hosts
# (only the field-map page below reaches OpenStreetMap and the open orthophotos), images from blob: URLs; no location.
# The one exception: the two stylesheets Blockly 13.3.0 writes for the scenario blocks (its own
# and its renderer's), allowed by their SHA-256 only (console/src/lib/README.md, decision P5F-2).
BLOCKLY_STYLES = ("'sha256-m3jRF8xS4qsN1MRZbjUZslcyoZPGURDGaSwFOJRSdE4=' "
                  "'sha256-VymAkX6JbIfPZPWb3Hm9NWNojJOyx0onFcNRManOZfM='")
SECURITY_HEADERS = {
    "Content-Security-Policy": ("default-src 'self'; script-src 'self'; "
                                f"style-src 'self' {BLOCKLY_STYLES}; "
                                "img-src 'self' blob: data:; connect-src 'self'; "
                                "manifest-src 'self'; worker-src 'self'; frame-ancestors 'none'; "
                                "base-uri 'none'; form-action 'none'"),
    "X-Content-Type-Options": "nosniff",
    "Referrer-Policy": "no-referrer",
    # No console page may ask the browser for the device's location, except the field-map page (MF-43).
    "Permissions-Policy": "geolocation=()",
}

# The one page that may reach the internet: *Load the field from a map* (field_map.py, MF-27), run in the
# GM's browser while setting the game up. Only it, and only these origins: OpenStreetMap's tiles as
# images to find the field (img-src), the Overpass API for the area's OSM data (connect-src), and
# OpenStreetMap's Nominatim to find a place by its name (connect-src, MF-44). When the main Overpass
# instance is busy, one other public instance from the OSM wiki's list (MF-51). The open orthophotos
# (console/src/components/ortho-sources.js: the DGT's, MF-25 and MF-54; IGN España's, IGN France's and
# PDOK's, MF-65 to MF-72; Belgium's regions', Luxembourg's, Switzerland's, eleven German Länder's,
# Poland's and Czechia's, MF-73 to MF-80; Austria's basemap.at, MF-94 to MF-99; Baden-Württemberg's LGL,
# MF-100 to MF-105): each WMS origin both as images, the map's *Ortofoto* tiles (img-src), and as a
# connection, the one picture fetched for the drawn image so the canvas stays exportable (connect-src; each
# sends Access-Control-Allow-Origin, * or the page's
# own origin); a WMTS on an origin of its own only as images (FIELD_MAP_ORTHO_TILES, MF-79), except a source
# with only a WMTS, whose tiles are also fetched to stitch the drawn image (here with the WMS, MF-97). It
# alone may ask for the GM's location (geolocation=(self), MF-43), which only moves its map and is sent
# nowhere.
# Scripts stay same-origin; the rest of the console stays same-origin only.
FIELD_MAP_PAGE = "/console/field-map.html"
FIELD_MAP_ORTHOPHOTOS = (
    "https://ortos.dgterritorio.gov.pt", "https://www.ign.es", "https://data.geopf.fr", "https://service.pdok.nl",
    "https://wms.ngi.be", "https://geo.api.vlaanderen.be", "https://geoservices.wallonie.be",
    "https://wms.geoportail.lu", "https://wms.geo.admin.ch", "https://gdi.berlin.de", "https://isk.geobasis-bb.de",
    "https://geoservices.bayern.de", "https://geodienste.bremen.de", "https://www.gds-srv.hessen.de",
    "https://www.geodaten-mv.de", "https://www.wms.nrw.de", "https://geo4.service24.rlp.de",
    "https://geoportal.saarland.de", "https://geodienste.sachsen.de", "https://www.geoproxy.geoportal-th.de",
    "https://mapy.geoportal.gov.pl", "https://ags.cuzk.gov.cz", "https://mapsneu.wien.gv.at",
    "https://owsproxy.lgl-bw.de")
FIELD_MAP_ORTHO_TILES = ("https://wmts1.geoportail.lu", "https://wmts.geo.admin.ch", "https://www.wmts.nrw.de")
FIELD_MAP_ORIGINS = {"tiles": "https://tile.openstreetmap.org", "overpass": "https://overpass-api.de",
                     "search": "https://nominatim.openstreetmap.org", "overpass_2": "https://overpass.private.coffee",
                     **{f"orthophoto_{i}": origin for i, origin in enumerate(FIELD_MAP_ORTHOPHOTOS)},
                     **{f"ortho_tiles_{i}": origin for i, origin in enumerate(FIELD_MAP_ORTHO_TILES)}}
_ORTHOPHOTOS = " ".join(FIELD_MAP_ORTHOPHOTOS)
_ORTHO_TILES = " ".join(FIELD_MAP_ORTHO_TILES)
FIELD_MAP_HEADERS = {
    **SECURITY_HEADERS,
    "Content-Security-Policy": ("default-src 'self'; script-src 'self'; style-src 'self'; "
                                f"img-src 'self' blob: data: {FIELD_MAP_ORIGINS['tiles']} {_ORTHOPHOTOS} {_ORTHO_TILES}; "
                                f"connect-src 'self' {FIELD_MAP_ORIGINS['overpass']} "
                                f"{FIELD_MAP_ORIGINS['overpass_2']} {_ORTHOPHOTOS} {FIELD_MAP_ORIGINS['search']}; "
                                "manifest-src 'self'; worker-src 'self'; frame-ancestors 'none'; "
                                "base-uri 'none'; form-action 'none'"),
    "Permissions-Policy": "geolocation=(self)",
}


def _reason(spec: dict[str, Any]) -> str:
    reason = spec.get("reason", "")
    if not isinstance(reason, str) or len(reason) > 64:
        raise ControllerError("reason: text up to 64 characters")
    return reason


HELLO_EVENTS = 100
# A map feature was added, changed or deleted (or the levels in use changed): make_route sends each
# connection the features it may see (MF-10). Routing marks never leave the controller (ws.py).
FEATURES_CHANGED = {"type": "map_features", "_map_features": True}
# The beacon registry changed: every connection is told to read it again, staff for the console and players for
# their phone's scan (BLE-20). The message carries nothing: each reads what its own token may see.
BEACONS_CHANGED = {"type": "beacons", "_beacons": True}


def _snapshot(controller: Controller, viewer: Optional[Viewer] = None) -> dict[str, Any]:
    """The first message on the stream: the live game, its score, nodes and its latest events,
    so a client that connects mid-game shows what already happened (item 4 of plan phase E).
    A player's connection also gets its own check-in and the positions it may see."""
    status = controller.status()
    game_id = status["live_game"]
    events = []
    staff = visibility.is_staff(viewer, game_id)
    if game_id:
        events = [{k: e.get(k) for k in ("node", "seq", "t", "type", "team", "squad", "prio", "data")}
                  for e in controller.store.events(game_id)[-HELLO_EVENTS:]]
        if not staff:
            events = [controller.event_for(viewer, game_id, e) for e in events]
    game = controller.get_game(game_id) if game_id else None
    out: dict[str, Any] = {
        "type": "hello",
        "game": game if game is None or staff else controller.players_game(game, viewer),
        "score": controller.score(game_id) if game_id else None,
        "nodes": controller.nodes(game_id) if game_id else [],
        "events": events,
    }
    if controller.branding is not None:
        out["branding"] = controller.branding.view()  # public: the field's name, images, accent
    if viewer is None or viewer.kind != "player":
        out["status"] = status
        return out
    out["status"] = {"live_game": game_id}
    svc = controller.checkin
    if svc is not None and viewer.game_id is not None:
        game = controller.store.game(viewer.game_id)
        row = controller.store.checkin(viewer.game_id, viewer.player_id)
        if game is not None and row is not None:
            out["me"] = svc.with_house_rules({**svc.row_view(game, row), "stale_token": viewer.stale})
    if controller.positions is not None:
        out["positions"] = controller.positions.visible(viewer)
    return out


def make_route(controller: Controller) -> Callable[[Any, dict[str, Any]], Any]:
    """Who gets which stream message (decision PE6; ws.py)."""

    def route(v: Optional[Viewer], msg: dict[str, Any]) -> Any:
        if v is None:
            return None
        if msg.get("_staff") or "_player" in msg:
            game = msg.get("game")
            staff = v.is_staff and (v.kind != "player" or v.game_id == game)
            own = v.kind == "player" and v.player_id is not None and v.player_id == msg.get("_player") \
                and v.game_id == game
            if not staff and not own:
                return None
            out = public(msg)
            if own and msg.get("_assignment"):
                # The GM changed this player's team, squad or role: fetch a new token and reconnect.
                return [out, ("close", 4409)]
            return out
        if msg.get("_position"):
            pos = controller.positions
            return public(msg) if pos is not None and pos.can_see(v, msg["position"]) else None
        if msg.get("_positions_refresh"):
            pos = controller.positions
            if pos is None or v.kind == "read":
                return None
            return {"type": "positions", "game": msg.get("game"), "positions": pos.visible(v, msg.get("game"))}
        if msg.get("_beacons"):
            return {"type": "beacons"}  # "read GET /api/v1/beacons again": no data, so nothing to filter
        if msg.get("_map_features"):
            # Each connection gets the features it may see, whole (MF-10): never another team's or the staff's.
            return {"type": "map_features", "features": mapmod.visible(controller.store, v)}
        if v.kind == "player" and msg.get("type") not in PLAYER_TYPES:
            return None
        out = public(msg)
        # Decision M5-1: gm_only event data and game parameters to staff only; a scenario's
        # objectives to the players they are for (P4R24).
        if out.get("type") == "event" and isinstance(out.get("event"), dict) \
                and not visibility.is_staff(v, out.get("game")):
            out["event"] = controller.event_for(v, out.get("game"), out["event"])
        elif out.get("type") == "game" and isinstance(out.get("game"), dict) \
                and not visibility.is_staff(v, out["game"].get("id")):
            out["game"] = controller.players_game(out["game"], v)
        return out

    return route


def _mode_of(controller: Controller, mode_id: Any) -> Any:
    pkg = controller.modes.get(mode_id) if isinstance(mode_id, str) else None
    return pkg.mode if pkg else None
