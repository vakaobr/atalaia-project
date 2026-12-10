# SPDX-FileCopyrightText: 2026 The Atalaia contributors
# SPDX-License-Identifier: AGPL-3.0-or-later
"""Game sessions and tracks a player uploads to their account (increment 10 of RFC 0000; PRF-21, TRK-*, UPL-*): the
upload, list, get and delete endpoints, the body limits, the matching to the server's own copy of the game, the
retention and the field's setting, and the personal-data plumbing (access, export, erasure, purge, the account
merge, the field's data export). Hosted isolation: ``test_tenants``.

    python3 tools/docker_server.py test tests.test_personal_sessions
"""

from __future__ import annotations

import io
import json
import unittest
import unittest.mock
import uuid
import zipfile
from datetime import datetime, timedelta, timezone
from pathlib import Path
from typing import Any, Optional

from atalaia_server import personal_data
from atalaia_server.api import account_merge
from atalaia_server.body_limit import TRACK_LIMIT, limit_for
from atalaia_server.models import User
from atalaia_server.services import personal_sessions as svc

from .base import PASSWORD, AppTestCase
from .test_feeds import SchemaChecker
from .test_field_export import ExportCase

VECTORS = json.loads((Path(__file__).resolve().parents[2] / "protocol" / "vectors" / "session_upload.json")
                     .read_text(encoding="utf-8"))
NOW = datetime.now(timezone.utc).replace(microsecond=0)
START = NOW - timedelta(hours=3)


def iso(t: datetime) -> str:
    return t.isoformat()


def entry(kind: str = "self", type_: str = "hit", at: int = 1_700_000_000_000, **more: Any) -> dict[str, Any]:
    return {"kind": kind, "type": type_, "at": at, **more}


def session(local_id: Optional[uuid.UUID] = None, **more: Any) -> dict[str, Any]:
    body: dict[str, Any] = {"local_id": str(local_id or uuid.uuid4()), "started_at": iso(START),
                            "ended_at": iso(START + timedelta(minutes=50)), "title": "Domingo no bosque",
                            "summary": {"game_name": "Domingo", "team": "red", "totals": {"red": 5, "blue": 3}},
                            "entries": [entry(), entry("recorded", "medic.heal", game_ms=61000, team="red",
                                                       data={"player": "p-abcdefghijkl"})]}
    body.update(more)
    return body


def point(t: int, lat: float = 38.7, lon: float = -9.1, **more: Any) -> dict[str, Any]:
    return {"t": t, "lat": lat, "lon": lon, **more}


TRACK = [point(1_700_000_000_000 + 5000 * i, 38.7 + i * 1e-5, -9.1, acc=4.0, alt=30.5, level=0) for i in range(6)]


class SessionTestCase(AppTestCase):
    async def player(self, name: str) -> tuple[uuid.UUID, dict[str, str]]:
        user_id, username, _ = await self.make_user(name)
        return user_id, await self.auth(username)

    async def field(self, name: str = "Campo Tejo") -> uuid.UUID:
        return (await self.fetch("INSERT INTO fields (name, slug) VALUES ($1, $2) RETURNING id",
                                 name, name.lower().replace(" ", "-")))[0][0]

    async def game(self, field_id: uuid.UUID, radio_id: int = 4242, started: datetime = START,
                   players: tuple[str, ...] = ("p-abcdefghijkl",), seed: Optional[int] = None) -> uuid.UUID:
        game = (await self.fetch(
            "INSERT INTO games (field_id, game_id, game_seed, name, mode_id, teams, state, controller_created_at, "
            "started_at, ended_at) VALUES ($1, $2, $3, 'Jogo do servidor', 'org.atalaia.domination', "
            "'[\"red\", \"blue\"]', 'ended', $4, $4, $5) RETURNING id",
            field_id, radio_id, seed if seed is not None else int(uuid.uuid4().int % 4_000_000_000), started,
            started + timedelta(minutes=45)))[0][0]
        for i, pid in enumerate(players):
            await self.fetch("INSERT INTO game_events (game, node_id, seq, game_time_ms, event_type, priority, data) "
                             "VALUES ($1, 0, $2, 10, 'player.checkin', 'normal', $3::jsonb)", game, i + 1,
                             json.dumps({"player": pid}))
        return game

    async def claim(self, user_id: uuid.UUID, field_id: uuid.UUID, player_id: str = "p-abcdefghijkl") -> None:
        await self.fetch("INSERT INTO field_player_ids (field_id, player_id, user_id) VALUES ($1, $2, $3)",
                         field_id, player_id, user_id)

    async def up(self, who: dict[str, str], **more: Any):
        return await self.client.post("/api/v1/me/sessions", headers=who, json=session(**more))

    async def put_track(self, who: dict[str, str], session_id: str, points: Any = None):
        return await self.client.put(f"/api/v1/me/sessions/{session_id}/track", headers=who,
                                     json={"points": TRACK if points is None else points})


class UploadTests(SessionTestCase):
    async def test_every_route_needs_a_login(self) -> None:
        sid = uuid.uuid4()
        for method, path in (("POST", "/api/v1/me/sessions"), ("GET", "/api/v1/me/sessions"),
                             ("GET", f"/api/v1/me/sessions/{sid}"), ("DELETE", f"/api/v1/me/sessions/{sid}"),
                             ("PUT", f"/api/v1/me/sessions/{sid}/track"),
                             ("DELETE", f"/api/v1/me/sessions/{sid}/track"),
                             ("GET", f"/api/v1/fields/{sid}/profile-settings"),
                             ("PUT", f"/api/v1/fields/{sid}/profile-settings")):
            with self.subTest(route=f"{method} {path}"):
                self.assertEqual((await self.client.request(method, path)).status_code, 401)

    async def test_upload_list_get_and_delete(self) -> None:
        _, who = await self.player("rita")
        r = await self.up(who)
        self.assertEqual(r.status_code, 201, r.text)
        self.assertEqual(r.headers["cache-control"], "no-store")
        body = r.json()
        self.assertEqual((body["matched"], body["game"], body["has_track"], body["title"]),
                         (False, None, False, "Domingo no bosque"))
        self.assertNotIn("entries", body)
        listed = (await self.client.get("/api/v1/me/sessions", headers=who)).json()["sessions"]
        self.assertEqual([s["id"] for s in listed], [body["id"]])
        self.assertNotIn("entries", listed[0])
        got = (await self.client.get(f"/api/v1/me/sessions/{body['id']}", headers=who)).json()
        self.assertEqual([(e["kind"], e["type"]) for e in got["entries"]], [("self", "hit"), ("recorded", "medic.heal")])
        self.assertEqual(got["summary"]["totals"], {"red": 5, "blue": 3})
        r = await self.client.delete(f"/api/v1/me/sessions/{body['id']}", headers=who)
        self.assertEqual(r.status_code, 204)
        self.assertEqual((await self.client.get(f"/api/v1/me/sessions/{body['id']}", headers=who)).status_code, 404)
        self.assertEqual((await self.fetch("SELECT count(*) FROM personal_sessions"))[0][0], 0)

    async def test_a_retry_with_the_same_local_id_is_the_same_session(self) -> None:
        _, who = await self.player("rita")
        local = uuid.uuid4()
        first = await self.up(who, local_id=local)
        again = await self.up(who, local_id=local, title="Mudou")
        self.assertEqual((first.status_code, again.status_code), (201, 200))
        self.assertEqual(first.json()["id"], again.json()["id"])
        self.assertEqual(again.json()["title"], "Mudou")
        self.assertEqual((await self.fetch("SELECT count(*) FROM personal_sessions"))[0][0], 1)
        # the same phone id under another account is another session
        _, other = await self.player("bruno")
        self.assertEqual((await self.up(other, local_id=local)).status_code, 201)

    async def test_the_session_upload_never_carries_a_track(self) -> None:
        _, who = await self.player("rita")
        for key in ("track", "points", "track_points"):
            with self.subTest(key=key):
                r = await self.up(who, **{key: TRACK})
                self.assertEqual(r.status_code, 422)
        self.assertEqual((await self.fetch("SELECT count(*) FROM personal_session_tracks"))[0][0], 0)
        self.assertEqual((await self.fetch("SELECT count(*) FROM personal_sessions"))[0][0], 0)

    async def test_bad_bodies(self) -> None:
        _, who = await self.player("rita")
        bad = {
            "unknown key": {"nope": 1},
            "unknown entry kind": {"entries": [entry("health", "hit")]},
            "unknown self type": {"entries": [entry("self", "kill_streak")]},
            "unknown entry key": {"entries": [{**entry(), "hr": 80}]},
            "entry data too big": {"entries": [entry("recorded", "x", data={"a": "x" * 3000})]},
            "note too long": {"entries": [entry("self", "note", note="x" * 201)]},
            "naive time": {"started_at": "2026-12-10T10:00:00"},
            "ends before it starts": {"ended_at": iso(START - timedelta(minutes=1))},
            "lasts days": {"ended_at": iso(START + timedelta(days=3))},
            "starts in the future": {"started_at": iso(NOW + timedelta(days=5)), "ended_at": None},
            "radio id out of range": {"game_radio_id": 70000},
            "summary too large": {"summary": {"x": "y" * 9000}},
            "title too long": {"title": "x" * 61},
            "bad local id": {"local_id": "not-a-uuid"},
        }
        for name, change in bad.items():
            with self.subTest(name):
                r = await self.client.post("/api/v1/me/sessions", headers=who, json=session(**change))
                self.assertEqual(r.status_code, 422, (name, r.text))
        self.assertEqual((await self.fetch("SELECT count(*) FROM personal_sessions"))[0][0], 0)

    async def test_the_entry_limits(self) -> None:
        _, who = await self.player("rita")
        ok = [entry("recorded", "e", at=i) for i in range(2000)] + [entry("self", "hit", at=i) for i in range(1000)]
        self.assertEqual((await self.up(who, entries=ok)).status_code, 201)
        r = await self.up(who, entries=ok + [entry("self", "hit")])
        self.assertEqual((r.status_code, r.json()["detail"]), (422, "too_many_entries"))
        r = await self.up(who, entries=[entry("recorded", "e", at=i) for i in range(2001)])
        self.assertEqual((r.status_code, r.json()["detail"]), (422, "too_many_entries"))

    async def test_a_session_past_its_retention_is_refused(self) -> None:
        _, who = await self.player("rita")
        old = START - timedelta(days=400)
        r = await self.up(who, started_at=iso(old), ended_at=iso(old + timedelta(hours=1)))
        self.assertEqual((r.status_code, r.json()["detail"]), (422, "session_too_old"))
        ok = START - timedelta(days=360)
        self.assertEqual((await self.up(who, started_at=iso(ok), ended_at=iso(ok + timedelta(hours=1)))).status_code, 201)

    async def test_the_number_of_sessions_per_account_is_capped(self) -> None:
        _, who = await self.player("rita")
        with unittest.mock.patch.object(svc, "MAX_SESSIONS_PER_ACCOUNT", 2):
            self.assertEqual((await self.up(who)).status_code, 201)
            self.assertEqual((await self.up(who)).status_code, 201)
            r = await self.up(who)
            self.assertEqual((r.status_code, r.json()["detail"]), (409, "too_many_sessions"))
            # an update of one it has is not a new one
            first = (await self.client.get("/api/v1/me/sessions", headers=who)).json()["sessions"][0]
            self.assertEqual((await self.up(who, local_id=first["local_id"])).status_code, 200)

    async def test_a_session_is_the_accounts_own(self) -> None:
        _, rita = await self.player("rita")
        _, bruno = await self.player("bruno")
        sid = (await self.up(rita)).json()["id"]
        await self.put_track(rita, sid)
        self.assertEqual((await self.client.get("/api/v1/me/sessions", headers=bruno)).json(), {"sessions": []})
        for method, path in (("GET", f"/api/v1/me/sessions/{sid}"), ("DELETE", f"/api/v1/me/sessions/{sid}"),
                             ("DELETE", f"/api/v1/me/sessions/{sid}/track")):
            r = await self.client.request(method, path, headers=bruno)
            self.assertEqual((r.status_code, r.json()["detail"]), (404, "session_not_found"), (method, path))
        self.assertEqual((await self.put_track(bruno, sid)).status_code, 404)
        self.assertEqual((await self.fetch("SELECT count(*) FROM personal_session_tracks"))[0][0], 1)

    async def test_the_audit_log_holds_no_content(self) -> None:
        _, who = await self.player("rita")
        sid = (await self.up(who, title="Segredo do bosque")).json()["id"]
        await self.put_track(who, sid, [point(1_700_000_000_000, 38.123456, -9.654321)])
        await self.client.delete(f"/api/v1/me/sessions/{sid}/track", headers=who)
        await self.client.delete(f"/api/v1/me/sessions/{sid}", headers=who)
        rows = await self.fetch("SELECT action, details FROM audit_log WHERE action LIKE 'personal_%' ORDER BY id")
        self.assertEqual([r["action"] for r in rows], ["personal_session_uploaded", "personal_track_uploaded",
                                                       "personal_track_deleted", "personal_session_deleted"])
        text = json.dumps([dict(r) for r in await self.fetch("SELECT * FROM audit_log")], default=str)
        for secret in ("Segredo", "38.1234", "9.6543", "medic.heal", "p-abcdefghijkl"):
            self.assertNotIn(secret, text)


class TrackTests(SessionTestCase):
    async def test_upload_replace_and_delete_a_track(self) -> None:
        _, who = await self.player("rita")
        sid = (await self.up(who)).json()["id"]
        r = await self.put_track(who, sid)
        self.assertEqual((r.status_code, r.json()["point_count"]), (200, 6))
        got = (await self.client.get(f"/api/v1/me/sessions/{sid}", headers=who)).json()
        self.assertEqual((got["has_track"], got["track_points"]), (True, 6))
        self.assertNotIn('"lat"', json.dumps(got))  # the coordinates are not in the session's answer
        self.assertEqual((await self.put_track(who, sid, TRACK[:2])).json()["point_count"], 2)  # replaced
        self.assertEqual((await self.fetch("SELECT count(*), min(point_count) FROM personal_session_tracks"))[0][:], (1, 2))
        self.assertEqual((await self.client.delete(f"/api/v1/me/sessions/{sid}/track", headers=who)).status_code, 204)
        self.assertFalse((await self.client.get(f"/api/v1/me/sessions/{sid}", headers=who)).json()["has_track"])
        self.assertEqual((await self.client.delete(f"/api/v1/me/sessions/{sid}/track", headers=who)).status_code, 204)
        await self.put_track(who, sid)
        await self.client.delete(f"/api/v1/me/sessions/{sid}", headers=who)  # with the session
        self.assertEqual((await self.fetch("SELECT count(*) FROM personal_session_tracks"))[0][0], 0)

    async def test_a_stored_track_round_trips(self) -> None:
        _, who = await self.player("rita")
        sid = (await self.up(who)).json()["id"]
        pts = TRACK + [{"t": 1_700_000_100_000, "beacon": "1:2", "room": "Sala 3", "level": 1}]
        await self.put_track(who, sid, pts)
        blob = (await self.fetch("SELECT points FROM personal_session_tracks"))[0][0]
        self.assertEqual(svc.unpack(blob), pts)

    async def test_bad_points_are_refused(self) -> None:
        _, who = await self.player("rita")
        sid = (await self.up(who)).json()["id"]
        bad = {
            "empty": [], "not a list": "x", "no time": [{"lat": 1.0, "lon": 1.0}],
            "lat without lon": [{"t": 1, "lat": 1.0}], "lat out of range": [point(1, 91.0)],
            "lon out of range": [point(1, 1.0, 181.0)], "text coordinate": [point(1, "x")],
            "bool": [point(1, True)], "no place": [{"t": 1}], "a heart rate": [point(1, hr=80)],
            "unknown key": [point(1, speed=3)], "negative time": [point(-1)], "text time": [point("1")],
            "long beacon": [{"t": 1, "beacon": "x" * 33}], "level text": [point(1, level="2")],
            "not an object": [[1, 2]],
        }
        for name, points in bad.items():
            with self.subTest(name):
                r = await self.client.put(f"/api/v1/me/sessions/{sid}/track", headers=who, json={"points": points})
                self.assertEqual(r.status_code, 422, (name, r.text))
        self.assertEqual((await self.client.put(f"/api/v1/me/sessions/{sid}/track", headers=who,
                                                json={"points": TRACK, "x": 1})).status_code, 422)
        self.assertEqual((await self.fetch("SELECT count(*) FROM personal_session_tracks"))[0][0], 0)

    async def test_the_limit_is_20000_points_and_2_mib(self) -> None:
        _, who = await self.player("rita")
        sid = (await self.up(who)).json()["id"]
        full = [point(1_700_000_000_000 + i, 38.7 + i * 1e-6, -9.1, acc=3.5) for i in range(20000)]
        raw = json.dumps({"points": full}).encode()
        self.assertLess(len(raw), TRACK_LIMIT)  # the most points a track may have fit the route's limit
        r = await self.client.put(f"/api/v1/me/sessions/{sid}/track", headers={**who, "Content-Type": "application/json"},
                                  content=raw)
        self.assertEqual((r.status_code, r.json()["point_count"]), (200, 20000))
        r = await self.put_track(who, sid, full + [point(1)])
        self.assertEqual(r.status_code, 422)
        # a body over 2 MiB is refused unread (413) whatever it holds
        pad = b'{"points": [], "pad": "' + b"x" * (2 * 1024 * 1024 + 70 * 1024) + b'"}'
        r = await self.client.put(f"/api/v1/me/sessions/{sid}/track", headers={**who, "Content-Type": "application/json"},
                                  content=pad)
        self.assertEqual((r.status_code, r.json()["detail"]), (413, "body_too_large"))
        self.assertEqual((await self.fetch("SELECT point_count FROM personal_session_tracks"))[0][0], 20000)

    def test_the_body_limits_by_route(self) -> None:
        sid = uuid.uuid4()
        self.assertEqual(limit_for("PUT", f"/api/v1/me/sessions/{sid}/track"), TRACK_LIMIT)
        self.assertGreaterEqual(TRACK_LIMIT, 2 * 1024 * 1024)
        self.assertLess(limit_for("POST", "/api/v1/me/sessions"), TRACK_LIMIT)  # the session itself: the default
        self.assertLess(limit_for("PUT", f"/api/v1/me/sessions/{sid}/health"), TRACK_LIMIT)

    async def test_a_session_body_over_the_default_is_refused(self) -> None:
        _, who = await self.player("rita")
        r = await self.client.post("/api/v1/me/sessions", headers={**who, "Content-Type": "application/json"},
                                   content=b'{"pad": "' + b"x" * (1024 * 1024 + 70 * 1024) + b'"}')
        self.assertEqual((r.status_code, r.json()["detail"]), (413, "body_too_large"))


class BodySchemaChecker(SchemaChecker):
    """The feed's checker with the few keywords the upload schema adds."""

    KNOWN = SchemaChecker.KNOWN | {"additionalProperties", "maximum", "minItems", "maxItems"}
    TYPES = {**SchemaChecker.TYPES, "number": (int, float)}

    def check(self, value: Any, schema: dict[str, Any], path: str = "$") -> list[str]:
        errors = super().check(value, schema, path)
        if "$ref" in schema:
            return errors
        if isinstance(value, dict) and schema.get("additionalProperties") is False:
            errors += [f"{path}: {k} is not allowed" for k in set(value) - set(schema.get("properties", {}))]
        if isinstance(value, (int, float)) and not isinstance(value, bool):
            if "minimum" in schema and value < schema["minimum"]:
                errors.append(f"{path}: below the minimum")
            if "maximum" in schema and value > schema["maximum"]:
                errors.append(f"{path}: above the maximum")
        if isinstance(value, list):
            if len(value) < schema.get("minItems", 0) or len(value) > schema.get("maxItems", 10 ** 9):
                errors.append(f"{path}: number of items")
        return errors


class SchemaTests(unittest.TestCase):
    """``schemas/session-upload-v1.schema.json`` and the shared vectors say the same."""

    def setUp(self) -> None:
        schema = json.loads((Path(__file__).resolve().parents[1] / "schemas" / "session-upload-v1.schema.json")
                            .read_text(encoding="utf-8"))
        self.checker = BodySchemaChecker(schema)
        self.defs = schema["$defs"]

    def test_the_vectors_validate(self) -> None:
        for case in VECTORS["cases"]:
            with self.subTest(case["name"]):
                self.assertEqual(self.checker.check(case["upload"], self.defs["session"]), [])
                if case["track"] is not None:
                    self.assertEqual(self.checker.check(case["track"], self.defs["track"]), [])

    def test_what_the_schema_can_say_is_refused(self) -> None:
        base = VECTORS["cases"][0]["upload"]
        for bad in ({"track": []}, {"points": []}, {"game_radio_id": 70000}, {"title": "x" * 61},
                    {"entries": [{"kind": "self", "type": "note", "at": 1, "note": "x" * 201}]},
                    {"entries": [{"kind": "recorded", "type": "x", "at": 1, "hr": 80}]}):
            with self.subTest(bad=list(bad)):
                self.assertTrue(self.checker.check({**base, **bad}, self.defs["session"]))
        for points in ([{"t": 1, "lat": 1.0, "lon": 1.0, "hr": 80}], [{"t": 1, "lat": 91.0, "lon": 1.0}], []):
            self.assertTrue(self.checker.check({"points": points}, self.defs["track"]))


class SharedVectorTests(SessionTestCase):
    """``protocol/vectors/session_upload.json``: what the app sends is accepted, and what the server must refuse is."""

    @staticmethod
    def recent(body: dict[str, Any]) -> dict[str, Any]:
        """The vector's times moved so that the session started three hours ago (the retention would refuse old
        ones); the entries' own clocks are left as they are."""
        out = dict(body)
        start = datetime.fromisoformat(body["started_at"].replace("Z", "+00:00"))
        shift = START - start
        out["started_at"] = iso(START)
        if body.get("ended_at"):
            out["ended_at"] = iso(datetime.fromisoformat(body["ended_at"].replace("Z", "+00:00")) + shift)
        return out

    async def test_every_upload_and_track_of_the_vectors_is_accepted(self) -> None:
        _, who = await self.player("rita")
        for case in VECTORS["cases"]:
            with self.subTest(case["name"]):
                body = self.recent({**case["upload"], "local_id": str(uuid.uuid4())})
                r = await self.client.post("/api/v1/me/sessions", headers=who, json=body)
                self.assertEqual(r.status_code, 201, r.text)
                self.assertEqual(len((await self.client.get(f"/api/v1/me/sessions/{r.json()['id']}", headers=who)
                                      ).json()["entries"]), len(case["upload"]["entries"]))
                if case["track"] is not None:
                    t = await self.client.put(f"/api/v1/me/sessions/{r.json()['id']}/track", headers=who,
                                              json=case["track"])
                    self.assertEqual((t.status_code, t.json()["point_count"]), (200, len(case["track"]["points"])), t.text)

    async def test_every_invalid_one_is_refused(self) -> None:
        _, who = await self.player("rita")
        base = self.recent(VECTORS["cases"][0]["upload"])
        for bad in VECTORS["invalid_uploads"]:
            with self.subTest(bad["reason"]):
                r = await self.client.post("/api/v1/me/sessions", headers=who, json={**base, **bad["change"]})
                self.assertEqual(r.status_code, 422, r.text)
        sid = (await self.client.post("/api/v1/me/sessions", headers=who, json=base)).json()["id"]
        for bad in VECTORS["invalid_tracks"]:
            with self.subTest(bad["reason"]):
                r = await self.put_track(who, sid, bad["points"])
                self.assertEqual(r.status_code, 422, r.text)

    def test_no_upload_of_the_vectors_has_a_track(self) -> None:
        for case in VECTORS["cases"]:
            for key in ("track", "points", "lat", "lon"):
                self.assertNotIn(key, json.dumps(case["upload"]), case["name"])


class MatchingTests(SessionTestCase):
    """PRF-21: field, the game's radio id, the start within 10 minutes and one of the account's player ids in the
    game's events. The phone's own words about the field are never trusted."""

    async def setUp_world(self) -> tuple[uuid.UUID, uuid.UUID, dict[str, str], uuid.UUID]:
        field = await self.field()
        user_id, who = await self.player("rita")
        await self.claim(user_id, field)
        game = await self.game(field)
        return field, user_id, who, game

    async def test_a_session_finds_its_game(self) -> None:
        field, _, who, game = await self.setUp_world()
        r = await self.up(who, game_radio_id=4242, player_id="p-abcdefghijkl")
        body = r.json()
        self.assertEqual((r.status_code, body["matched"], body["field_id"]), (201, True, str(field)))
        self.assertEqual(body["game"]["id"], str(game))
        self.assertEqual(body["game"]["name"], "Jogo do servidor")  # the server's copy, not the phone's "Domingo"
        self.assertEqual(body["summary"]["game_name"], "Domingo")
        row = (await self.fetch("SELECT game, field_id, game_radio_id FROM personal_sessions"))[0]
        self.assertEqual((row[0], row[1], row[2]), (game, field, 4242))

    async def test_without_naming_the_player_id_any_of_the_accounts_ids_will_do(self) -> None:
        _, _, who, game = await self.setUp_world()
        self.assertEqual((await self.up(who, game_radio_id=4242)).json()["game"]["id"], str(game))

    async def test_the_start_may_differ_by_ten_minutes_and_no_more(self) -> None:
        _, _, who, game = await self.setUp_world()
        for minutes, matched in ((0, True), (9, True), (10, True), (-10, True), (11, False), (-11, False), (90, False)):
            with self.subTest(minutes=minutes):
                at = START + timedelta(minutes=minutes)
                r = await self.up(who, game_radio_id=4242, started_at=iso(at), ended_at=iso(at + timedelta(minutes=30)))
                self.assertEqual(r.json()["matched"], matched)

    async def test_the_radio_id_must_be_the_games(self) -> None:
        _, _, who, _ = await self.setUp_world()
        self.assertFalse((await self.up(who, game_radio_id=4243)).json()["matched"])
        self.assertFalse((await self.up(who)).json()["matched"])  # no radio id: a game started by hand

    async def test_the_games_events_must_name_one_of_the_accounts_player_ids(self) -> None:
        field = await self.field()
        user_id, who = await self.player("rita")
        await self.claim(user_id, field)
        await self.game(field, players=("p-someoneelse1",))  # a game she was not in
        self.assertFalse((await self.up(who, game_radio_id=4242)).json()["matched"])
        # named as owner or holder counts too
        other = await self.game(field, radio_id=77)
        await self.fetch("DELETE FROM game_events WHERE game = $1", other)
        await self.fetch("INSERT INTO game_events (game, node_id, seq, game_time_ms, event_type, priority, data) "
                         "VALUES ($1, 0, 1, 5, 'flag.capture', 'normal', '{\"holder\": \"p-abcdefghijkl\"}')", other)
        self.assertEqual((await self.up(who, game_radio_id=77)).json()["game"]["id"], str(other))

    async def test_a_player_id_of_another_account_does_not_match(self) -> None:
        field = await self.field()
        _, who = await self.player("rita")
        marta, _ = await self.player("marta")
        await self.claim(marta, field)  # the id in the game's events is Marta's
        await self.game(field)
        self.assertFalse((await self.up(who, game_radio_id=4242)).json()["matched"])
        self.assertFalse((await self.up(who, game_radio_id=4242, player_id="p-abcdefghijkl")).json()["matched"])

    async def test_the_player_id_the_phone_names_must_be_the_accounts_own(self) -> None:
        field = await self.field()
        user_id, who = await self.player("rita")
        await self.claim(user_id, field)
        await self.game(field)
        r = await self.up(who, game_radio_id=4242, player_id="p-zzzzzzzzzzzz")
        self.assertFalse(r.json()["matched"])

    async def test_another_fields_game_does_not_match(self) -> None:
        field_a, field_b = await self.field("Campo A"), await self.field("Campo B")
        user_id, who = await self.player("rita")
        await self.claim(user_id, field_a)
        await self.game(field_b)  # same radio id, same time, same player id string, at a field she has no id at
        self.assertFalse((await self.up(who, game_radio_id=4242)).json()["matched"])

    async def test_the_nearest_start_wins(self) -> None:
        field = await self.field()
        user_id, who = await self.player("rita")
        await self.claim(user_id, field)
        far = await self.game(field, started=START - timedelta(minutes=8), seed=1)
        near = await self.game(field, started=START + timedelta(minutes=2), seed=2)
        self.assertNotEqual(far, near)
        self.assertEqual((await self.up(who, game_radio_id=4242)).json()["game"]["id"], str(near))

    async def test_the_field_of_a_session_with_no_game(self) -> None:
        # a single field on the server: it is the session's; two fields: none, unless a player id says which
        _, who = await self.player("rita")
        only = await self.field("Campo Unico")
        self.assertEqual((await self.up(who)).json()["field_id"], str(only))
        second = await self.field("Campo Dois")
        self.assertIsNone((await self.up(who)).json()["field_id"])
        user_id = (await self.fetch("SELECT id FROM users WHERE username = 'rita'"))[0][0]
        await self.claim(user_id, second)
        r = await self.up(who, player_id="p-abcdefghijkl")
        self.assertEqual(r.json()["field_id"], str(second))

    async def test_a_game_that_syncs_later_is_matched_when_listed(self) -> None:
        field = await self.field()
        user_id, who = await self.player("rita")
        await self.claim(user_id, field)
        sid = (await self.up(who, game_radio_id=4242)).json()
        self.assertFalse(sid["matched"])
        game = await self.game(field)  # the controller's sync arrives
        listed = (await self.client.get("/api/v1/me/sessions", headers=who)).json()["sessions"]
        self.assertEqual((listed[0]["matched"], listed[0]["game"]["id"]), (True, str(game)))
        self.assertEqual((await self.fetch("SELECT game FROM personal_sessions"))[0][0], game)
        # and when it is read, or uploaded again, for a session that was not matched yet
        sid2 = (await self.up(who, game_radio_id=4242, started_at=iso(START - timedelta(minutes=2)))).json()
        self.assertTrue(sid2["matched"])

    async def test_a_late_match_is_found_when_one_session_is_read(self) -> None:
        field = await self.field()
        user_id, who = await self.player("rita")
        await self.claim(user_id, field)
        sid = (await self.up(who, game_radio_id=4242)).json()["id"]
        game = await self.game(field)
        got = (await self.client.get(f"/api/v1/me/sessions/{sid}", headers=who)).json()
        self.assertEqual(got["game"]["id"], str(game))

    async def test_nothing_the_phone_sends_changes_the_servers_game(self) -> None:
        """The recorded view of a game is the server's own: a session full of self-reported hits and invented
        recorded events changes no event, no score and no game."""
        field, _, who, game = await self.setUp_world()
        before = [tuple(r) for r in await self.fetch("SELECT game, seq, event_type, data::text FROM game_events")]
        scores = [tuple(r) for r in await self.fetch("SELECT * FROM game_node_scores")]
        entries = [entry("self", "hit", at=i) for i in range(50)] + [
            entry("recorded", "flag.capture", at=i, team="red", data={"holder": "p-abcdefghijkl"}) for i in range(50)]
        r = await self.up(who, game_radio_id=4242, entries=entries)
        self.assertTrue(r.json()["matched"])
        self.assertEqual([tuple(r) for r in await self.fetch("SELECT game, seq, event_type, data::text FROM game_events")], before)
        self.assertEqual([tuple(r) for r in await self.fetch("SELECT * FROM game_node_scores")], scores)
        self.assertEqual((await self.fetch("SELECT name, state FROM games"))[0][:], ("Jogo do servidor", "ended"))


class PersonalDataTests(SessionTestCase):
    async def seed(self, name: str = "rita") -> tuple[uuid.UUID, dict[str, str], str]:
        user_id, who = await self.player(name)
        sid = (await self.up(who)).json()["id"]
        await self.put_track(who, sid, TRACK + [{"t": 1_700_000_100_000, "beacon": "1:2", "room": "Sala 3"}])
        return user_id, who, sid

    async def test_access_holds_the_sessions_and_not_the_coordinates(self) -> None:
        _, who, sid = await self.seed()
        data = (await self.client.get("/api/v1/me/data", headers=who)).json()
        self.assertEqual([s["id"] for s in data["personal_sessions"]], [sid])
        self.assertEqual(len(data["personal_sessions"][0]["entries"]), 2)
        self.assertEqual((data["personal_sessions"][0]["has_track"], data["personal_sessions"][0]["track_points"]), (True, 7))

    async def test_export_has_the_tracks_as_gpx_and_json(self) -> None:
        _, who, sid = await self.seed()
        r = await self.client.get("/api/v1/me/export", headers=who)
        with zipfile.ZipFile(io.BytesIO(r.content)) as zf:
            names = set(zf.namelist())
            self.assertIn("export/personal_sessions.json", names)
            self.assertIn(f"export/personal_sessions/{sid}.gpx", names)
            self.assertIn(f"export/personal_sessions/{sid}.track.json", names)
            listed = json.loads(zf.read("export/personal_sessions.json"))
            gpx = zf.read(f"export/personal_sessions/{sid}.gpx").decode()
            points = json.loads(zf.read(f"export/personal_sessions/{sid}.track.json"))
        self.assertEqual([s["id"] for s in listed], [sid])
        self.assertEqual(gpx.count("<trkpt"), 6)  # the beacon point is not GPS
        self.assertIn('lat="38.7000000" lon="-9.1000000"', gpx)
        self.assertEqual(len(points), 7)
        self.assertIn("Sala 3", json.dumps(points))

    async def test_export_of_an_account_without_sessions(self) -> None:
        _, who = await self.player("rita")
        with zipfile.ZipFile(io.BytesIO((await self.client.get("/api/v1/me/export", headers=who)).content)) as zf:
            self.assertEqual(json.loads(zf.read("export/personal_sessions.json")), [])
            self.assertFalse([n for n in zf.namelist() if "personal_sessions/" in n])

    async def test_erasure_deletes_sessions_and_tracks_and_only_the_accounts_own(self) -> None:
        await self.seed("marta")
        _, who, _ = await self.seed("rita")
        r = await self.client.request("DELETE", "/api/v1/me", json={"password": PASSWORD}, headers=who)
        self.assertEqual(r.status_code, 204, r.text)
        self.assertEqual((await self.fetch("SELECT count(*) FROM personal_sessions"))[0][0], 1)
        self.assertEqual((await self.fetch("SELECT count(*) FROM personal_session_tracks"))[0][0], 1)

    async def test_the_purge_follows_the_fields_retention(self) -> None:
        field, field2 = await self.field("Campo A"), await self.field("Campo B")
        user_id, who = await self.player("rita")
        await self.claim(user_id, field)

        async def put(title: str, days_ago: int, field_id: Optional[uuid.UUID]) -> uuid.UUID:
            ended = NOW - timedelta(days=days_ago)
            sid = (await self.fetch(
                "INSERT INTO personal_sessions (user_id, local_id, field_id, started_at, ended_at, title) "
                "VALUES ($1, gen_random_uuid(), $2, $3, $4, $5) RETURNING id", user_id, field_id,
                ended - timedelta(hours=1), ended, title))[0][0]
            await self.fetch("INSERT INTO personal_session_tracks (session_id, points, point_count) VALUES ($1, $2, 1)",
                             sid, svc.pack([point(1)]))
            return sid

        await put("A 364", 364, field)       # default 365: stays
        await put("A 366", 366, field)       # gone
        await put("B 40", 40, field2)        # B keeps 30 days only: gone
        await put("B 20", 20, field2)        # stays
        await put("none 364", 364, None)     # no field: the default
        await put("none 366", 366, None)     # gone
        await self.fetch("INSERT INTO field_profile_settings (field_id, personal_retention_days) VALUES ($1, 30)", field2)
        async with self.app.state.sessionmaker() as db:
            counts = await personal_data.purge(db, NOW, dry_run=True)
        self.assertEqual(counts["personal_sessions"], 3)
        self.assertEqual((await self.fetch("SELECT count(*) FROM personal_sessions"))[0][0], 6)
        async with self.app.state.sessionmaker() as db:
            self.assertEqual((await personal_data.purge(db, NOW))["personal_sessions"], 3)
        left = sorted(r[0] for r in await self.fetch("SELECT title FROM personal_sessions"))
        self.assertEqual(left, ["A 364", "B 20", "none 364"])
        self.assertEqual((await self.fetch("SELECT count(*) FROM personal_session_tracks"))[0][0], 3)  # with the session

    async def test_a_session_with_no_end_ages_from_its_start(self) -> None:
        user_id, _ = await self.player("rita")
        await self.fetch("INSERT INTO personal_sessions (user_id, local_id, started_at) VALUES ($1, gen_random_uuid(), $2)",
                         user_id, NOW - timedelta(days=400))
        async with self.app.state.sessionmaker() as db:
            self.assertEqual((await personal_data.purge(db, NOW))["personal_sessions"], 1)

    async def test_the_account_merge_keeps_a_and_moves_the_rest(self) -> None:
        a, who_a = await self.player("ana")
        b, who_b = await self.player("bruno")
        same = uuid.uuid4()
        await self.up(who_a, local_id=same)
        await self.up(who_b, local_id=same)       # the same phone's upload to both accounts
        sid_b = (await self.up(who_b)).json()["id"]
        await self.put_track(who_b, sid_b)
        async with self.app.state.sessionmaker() as db:
            ua, ub = await db.get(User, a), await db.get(User, b)
            await account_merge.merge_into(db, ua, ub)
            await db.commit()
        rows = await self.fetch("SELECT user_id, count(*) FROM personal_sessions GROUP BY user_id")
        self.assertEqual([(r[0], r[1]) for r in rows], [(a, 2)])
        self.assertEqual((await self.fetch("SELECT count(*) FROM personal_session_tracks"))[0][0], 1)

    async def test_no_staff_route_shows_a_session_or_track(self) -> None:
        """A field's admin in a TOTP session, who sees staff pages and the field's rows, has no route to a player's
        session: the player's own routes answer 404 to anyone else, and the settings carry no session."""
        field = await self.field()
        _, who, sid = await self.seed()
        admin_id, name, secret = await self.make_user(with_totp=True)
        await self.fetch("INSERT INTO user_field_roles (user_id, field_id, role_id) VALUES ($1, $2, 7)", admin_id, field)
        staff = await self.auth(name, secret=secret)
        self.assertEqual((await self.client.get(f"/api/v1/me/sessions/{sid}", headers=staff)).status_code, 404)
        self.assertEqual((await self.client.get("/api/v1/me/sessions", headers=staff)).json(), {"sessions": []})
        body = (await self.client.get(f"/api/v1/fields/{field}/profile-settings", headers=staff)).text
        self.assertNotIn(sid, body)
        pages = ("/staff/account", f"/staff/fields/{field}/settings", f"/staff/fields/{field}/history")
        for page in pages:
            r = await self.client.get(page, headers=staff)
            self.assertNotIn("Domingo no bosque", r.text)
            self.assertNotIn("38.7", r.text)


class SettingsTests(SessionTestCase):
    async def staff(self, field: uuid.UUID, role_id: int) -> dict[str, str]:
        user_id, name, secret = await self.make_user(with_totp=True)
        await self.fetch("INSERT INTO user_field_roles (user_id, field_id, role_id) VALUES ($1, $2, $3)",
                         user_id, field, role_id)
        return await self.auth(name, secret=secret)

    async def test_the_retention_setting(self) -> None:
        field = await self.field()
        admin, gm = await self.staff(field, 7), await self.staff(field, 5)
        url = f"/api/v1/fields/{field}/profile-settings"
        self.assertEqual((await self.client.get(url, headers=admin)).json(),
                         {"field_id": str(field), "personal_retention_days": 365, "kudos_enabled": True,
                          "leaderboards_enabled": True, "default": True})
        self.assertEqual((await self.client.put(url, headers=admin, json={"personal_retention_days": 90})).json(),
                         {"field_id": str(field), "personal_retention_days": 90, "kudos_enabled": True,
                          "leaderboards_enabled": True, "default": False})
        self.assertEqual((await self.client.get(url, headers=gm)).json()["personal_retention_days"], 90)
        self.assertEqual((await self.client.put(url, headers=gm, json={"personal_retention_days": 30})).status_code, 403)
        self.assertEqual((await self.client.put(url, headers=admin, json={"personal_retention_days": 91})).status_code, 200)
        for bad in (29, 3654, "x", None):
            with self.subTest(bad=bad):
                self.assertEqual((await self.client.put(url, headers=admin, json={"personal_retention_days": bad})).status_code, 422)
        self.assertEqual((await self.client.put(url, headers=admin, json={"personal_retention_days": 30, "health_enabled": True})).status_code, 422)
        _, player = await self.player("rita")
        self.assertEqual((await self.client.get(url, headers=player)).status_code, 403)
        self.assertEqual((await self.client.get(f"/api/v1/fields/{uuid.uuid4()}/profile-settings", headers=admin)).status_code, 403)
        audit = await self.fetch("SELECT details FROM audit_log WHERE action = 'profile_settings_updated' ORDER BY id")
        self.assertEqual([json.loads(r["details"]) for r in audit],
                         [{"personal_retention_days": 90}, {"personal_retention_days": 91}])

    async def test_a_shorter_retention_applies_to_uploads_and_the_purge(self) -> None:
        field = await self.field()
        user_id, who = await self.player("rita")
        await self.claim(user_id, field)
        await self.fetch("INSERT INTO field_profile_settings (field_id, personal_retention_days) VALUES ($1, 30)", field)
        old = NOW - timedelta(days=45)
        r = await self.up(who, player_id="p-abcdefghijkl", started_at=iso(old), ended_at=iso(old + timedelta(hours=1)))
        self.assertEqual((r.status_code, r.json()["detail"]), (422, "session_too_old"))
        recent = (await self.up(who, player_id="p-abcdefghijkl")).json()
        self.assertEqual(recent["expires_at"][:10], (START + timedelta(minutes=50, days=30)).date().isoformat())


class FieldExportTests(ExportCase):
    async def test_the_fields_data_export_includes_sessions_and_tracks(self) -> None:
        user_id, name, _ = await self.make_user("rita")
        who = await self.auth(name)
        await self.fetch("INSERT INTO field_player_ids (field_id, player_id, user_id) VALUES ($1, 'p-abcdefghijkl', $2)",
                         self.field_id, user_id)
        sid = (await self.client.post("/api/v1/me/sessions", headers=who, json=session(player_id="p-abcdefghijkl"))).json()["id"]
        await self.client.put(f"/api/v1/me/sessions/{sid}/track", headers=who, json={"points": TRACK})
        r = await self.client.get(self.url(), headers=await self.admin())
        self.assertEqual(r.status_code, 200, r.text)
        files = self.archive(r.content)
        manifest = json.loads(files["manifest.json"])
        by_name = {d["name"]: d for d in manifest["datasets"]}
        self.assertEqual((by_name["personal_sessions"]["rows"], by_name["personal_session_tracks"]["rows"]), (1, 1))
        row = json.loads(files["data/personal_sessions.jsonl"].decode().splitlines()[0])
        self.assertEqual(row["id"], sid)
        self.assertEqual(by_name["field_profile_settings"]["rows"], 0)


if __name__ == "__main__":
    unittest.main()
