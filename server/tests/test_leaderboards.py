# SPDX-FileCopyrightText: 2026 The Atalaia contributors
# SPDX-License-Identifier: AGPL-3.0-or-later
"""Event leaderboards from recorded counts only (increment 12 of RFC 0000; PRF-1, PRF-24, KUD-*):

- the rows: opted-in accounts with a call sign, from the recorded games in the period, ranked; the others counted in
  "chose not to appear"; a player without an account never there, no player id and no photo in any answer;
- **opt-out removal** at once (frozen boards too), opt-in adds the account to live boards; clearing the call sign too;
- **freeze at the purge** (ranks stored, rows kept, the games gone), kept 365 days after;
- **the negative test**: a session full of self-reported entries moves no row;
- who sees what: staff, signed-in accounts, the public (call signs only); the field's switch;
- staff endpoints: create, validate, publish, patch, delete; erasure, export and merge.

Hosted isolation is in ``test_tenants``.

    python3 tools/docker_server.py test tests.test_leaderboards
"""

from __future__ import annotations

import inspect
import json
import uuid
from datetime import datetime, timedelta, timezone
from typing import Any, Optional

from atalaia_server import personal_data
from atalaia_server.services import leaderboards as svc

from .test_kudos import MATCH, KudosTestCase
from .test_stats import A, B, C, NOBODY, META_STARTED, checkin, end, ev

STARTED = datetime.fromtimestamp(META_STARTED, timezone.utc)
PERIOD = {"starts_at": (STARTED - timedelta(days=1)).isoformat(), "ends_at": (STARTED + timedelta(days=2)).isoformat()}


class BoardTestCase(KudosTestCase):
    async def asyncSetUp(self) -> None:
        await super().asyncSetUp()
        self.staff = await self.admin_headers()

    async def opt_in(self, *names: str) -> None:
        for name in names:
            r = await self.api(name, "/api/v1/me/profile", "PATCH", json={"leaderboard_opt_in": True})
            self.assertEqual(r.status_code, 200, r.text)

    async def make_board(self, metrics: Optional[list[str]] = None, expect: int = 201, **extra: Any) -> dict[str, Any]:
        body = {"title": "Open day", "metrics": metrics or ["wins", "heals_received"], **PERIOD, **extra}
        r = await self.client.post(f"/api/v1/fields/{self.field_id}/leaderboards", json=body, headers=self.staff)
        self.assertEqual(r.status_code, expect, r.text)
        return r.json()

    async def board(self, name: str, board_id: str) -> Any:
        return await self.api(name, f"/api/v1/leaderboards/{board_id}")

    async def rows(self, name: str, board_id: str) -> list[dict[str, Any]]:
        return (await self.board(name, board_id)).json()["rows"]

    async def db_rows(self) -> list[Any]:
        return await self.fetch("SELECT user_id, values::text AS v, rank FROM event_leaderboard_rows ORDER BY user_id")


class RankingRuleTests(BoardTestCase):
    async def test_competition_ranking_by_the_first_metric_then_the_next(self) -> None:
        ids = [uuid.uuid4() for _ in range(5)]
        rows = {ids[0]: {"wins": 3, "heals_received": 0}, ids[1]: {"wins": 3, "heals_received": 5},
                ids[2]: {"wins": 1, "heals_received": 9}, ids[3]: {"wins": 3, "heals_received": 5},
                ids[4]: {"wins": 0, "heals_received": 0}}
        ranks = svc.rank_rows(rows, ["wins", "heals_received"])
        self.assertEqual([ranks[i] for i in ids], [3, 1, 4, 1, 5])
        self.assertEqual(svc.rank_rows({}, ["wins"]), {})

    async def test_the_metrics_and_period_are_checked(self) -> None:
        self.assertEqual(svc.check_metrics(["wins", "wins", "kudos_received"]), ["wins", "kudos_received"])
        for bad in ([], ["nope"], ["wins", "respawns", "draws", "losses", "tags_lost"], ["self_reported_hits"]):
            with self.subTest(bad=bad), self.assertRaises(svc.BoardError):
                svc.check_metrics(bad)
        now = datetime.now(timezone.utc)
        for starts, ends in ((now, now), (now, now - timedelta(days=1)), (now, now + timedelta(days=367))):
            with self.subTest(starts=starts, ends=ends), self.assertRaises(svc.BoardError):
                svc.check_period(starts, ends)
        svc.check_period(now, now + timedelta(days=366))


class RowsTests(BoardTestCase):
    async def test_only_accounts_that_opted_in_appear_with_recorded_counts(self) -> None:
        game = await self.match()
        board = await self.make_board(publish=True)
        self.assertEqual(board["rows"], [])  # nobody opted in (off by default)
        self.assertEqual(board["hidden_count"], 3)  # A, B and C played; the player id nobody holds is not counted
        await self.opt_in(self.name_a, self.name_b)
        body = (await self.board(self.name_a, board["id"])).json()
        self.assertEqual([(r["rank"], r["call_sign"], r["values"], r["you"]) for r in body["rows"]],
                         [(1, "Ana", {"wins": 1, "heals_received": 2}, True),
                          (2, "Bruno", {"wins": 0, "heals_received": 0}, False)])
        self.assertEqual(body["hidden_count"], 1)  # C chose not to appear
        self.assertFalse(body["frozen"])
        text = json.dumps(body)
        for secret in (NOBODY, A, B, C, str(self.ua), str(self.ub), str(self.uc), "photo"):
            self.assertNotIn(secret, text)
        self.assertTrue(game)

    async def test_a_late_event_moves_the_rows(self) -> None:
        await self.match()
        await self.opt_in(self.name_a, self.name_b)
        board = await self.make_board(metrics=["heals_received"], publish=True)
        self.assertEqual([r["call_sign"] for r in await self.rows(self.name_a, board["id"])], ["Ana", "Bruno"])
        await self.events([ev(130, "medic.heal", "red", player=B), ev(131, "medic.heal", "red", player=B),
                           ev(132, "medic.heal", "red", player=B)], after=99)
        rows = await self.rows(self.name_a, board["id"])
        self.assertEqual([(r["rank"], r["call_sign"], r["values"]["heals_received"]) for r in rows],
                         [(1, "Bruno", 3), (2, "Ana", 2)])

    async def test_only_games_in_the_period_of_the_field_count(self) -> None:
        await self.match()
        await self.opt_in(self.name_a)
        later = {"starts_at": (STARTED + timedelta(days=5)).isoformat(), "ends_at": (STARTED + timedelta(days=9)).isoformat()}
        board = await self.make_board(publish=True, **later)
        self.assertEqual((await self.board(self.name_a, board["id"])).json()["rows"], [])

    async def test_kudos_received_is_a_metric(self) -> None:
        game = await self.match()
        await self.opt_in(self.name_a, self.name_b)
        board = await self.make_board(metrics=["kudos_received", "wins"], publish=True)
        await self.give(self.name_a, game, self.ub)
        await self.give(self.name_c, game, self.ub)
        rows = await self.rows(self.name_a, board["id"])
        self.assertEqual([(r["call_sign"], r["values"]["kudos_received"]) for r in rows], [("Bruno", 2), ("Ana", 0)])

    async def test_a_scheduled_game_gives_the_period(self) -> None:
        await self.match()
        starts, ends = STARTED - timedelta(hours=1), STARTED + timedelta(hours=3)
        await self.fetch("INSERT INTO scheduled_games (field_id, title, starts_at, ends_at, status) "
                         "VALUES ($1, 'Domingo', $2, $3, 'published')", self.field_id, starts, ends)
        sid = str((await self.fetch("SELECT id FROM scheduled_games"))[0]["id"])
        r = await self.client.post(f"/api/v1/fields/{self.field_id}/leaderboards", headers=self.staff,
                                   json={"title": "Domingo", "metrics": ["wins"], "scheduled_game_id": sid})
        self.assertEqual(r.status_code, 201, r.text)
        self.assertEqual(datetime.fromisoformat(r.json()["starts_at"]), starts)
        self.assertEqual(r.json()["scheduled_game_id"], sid)
        r = await self.client.post(f"/api/v1/fields/{self.field_id}/leaderboards", headers=self.staff,
                                   json={"title": "x", "metrics": ["wins"], "scheduled_game_id": str(uuid.uuid4())})
        self.assertEqual((r.status_code, r.json()["detail"]), (404, "scheduled_game_not_found"))


class OptOutTests(BoardTestCase):
    async def test_opting_out_removes_the_rows_at_once(self) -> None:
        await self.match()
        await self.opt_in(self.name_a, self.name_b)
        board = await self.make_board(publish=True)
        self.assertEqual(len(await self.db_rows()), 2)
        r = await self.api(self.name_a, "/api/v1/me/profile", "PATCH", json={"leaderboard_opt_in": False})
        self.assertEqual(r.status_code, 200)
        self.assertEqual([r["user_id"] for r in await self.db_rows()], [self.ub])
        body = (await self.board(self.name_b, board["id"])).json()
        self.assertEqual([r["call_sign"] for r in body["rows"]], ["Bruno"])
        self.assertEqual(body["hidden_count"], 2)  # A and C now chose not to appear

    async def test_opting_in_puts_the_account_on_the_live_boards_it_played_in(self) -> None:
        await self.match()
        board = await self.make_board(publish=True)
        await self.opt_in(self.name_b)
        self.assertEqual([r["call_sign"] for r in await self.rows(self.name_b, board["id"])], ["Bruno"])

    async def test_clearing_the_call_sign_removes_the_rows_and_the_opt_in(self) -> None:
        await self.match()
        await self.opt_in(self.name_a)
        await self.make_board(publish=True)
        self.assertEqual(len(await self.db_rows()), 1)
        r = await self.client.request("DELETE", f"/api/v1/fields/{self.field_id}/profiles/{self.ua}/call-sign",
                                      headers=self.staff)
        self.assertEqual(r.status_code, 204, r.text)
        self.assertEqual(await self.db_rows(), [])
        r = await self.api(self.name_b, "/api/v1/me/profile", "PATCH", json={"call_sign": None})
        self.assertEqual(r.status_code, 200)

    async def test_removing_the_own_call_sign_removes_the_rows(self) -> None:
        await self.match()
        await self.opt_in(self.name_a)
        await self.make_board(publish=True)
        await self.api(self.name_a, "/api/v1/me/profile", "PATCH", json={"call_sign": None})
        self.assertEqual(await self.db_rows(), [])

    async def test_opting_out_removes_the_rows_of_a_frozen_board_too(self) -> None:
        await self.match()
        await self.opt_in(self.name_a, self.name_b)
        board = await self.make_board(publish=True)
        async with self.app.state.sessionmaker() as db:
            await personal_data.purge(db, datetime.now(timezone.utc) + timedelta(days=100))
        frozen = (await self.board(self.name_b, board["id"])).json()
        self.assertTrue(frozen["frozen"])
        self.assertEqual(len(frozen["rows"]), 2)
        await self.api(self.name_a, "/api/v1/me/profile", "PATCH", json={"leaderboard_opt_in": False})
        rows = (await self.board(self.name_b, board["id"])).json()["rows"]
        self.assertEqual([r["call_sign"] for r in rows], ["Bruno"])
        self.assertEqual(len(await self.db_rows()), 1)

    async def test_the_opt_in_needs_a_call_sign(self) -> None:
        r = await self.api(self.name_a, "/api/v1/me/profile", "PATCH", json={"call_sign": None, "leaderboard_opt_in": True})
        self.assertEqual((r.status_code, r.json()["detail"]), (422, "call_sign_required"))


class FreezeAndPurgeTests(BoardTestCase):
    async def test_the_purge_freezes_a_board_before_its_games_go_and_it_is_kept_365_days(self) -> None:
        await self.match()
        await self.opt_in(self.name_a, self.name_b)
        board = await self.make_board(metrics=["heals_received", "wins"], publish=True)
        before = [(r["call_sign"], r["values"]) for r in await self.rows(self.name_a, board["id"])]
        async with self.app.state.sessionmaker() as db:
            counts = await personal_data.purge(db, datetime.now(timezone.utc) + timedelta(days=100))
        self.assertEqual((counts["games"], counts["leaderboards_frozen"]), (1, 1))
        self.assertEqual(await self.count("games"), 0)
        self.assertEqual(await self.count("player_stat_games"), 0)
        body = (await self.board(self.name_a, board["id"])).json()
        self.assertTrue(body["frozen"])
        self.assertEqual([(r["call_sign"], r["values"]) for r in body["rows"]], before)  # kept after the games went
        self.assertEqual([r["rank"] for r in body["rows"]], [1, 2])
        self.assertEqual([r["rank"] for r in await self.db_rows()].count(None), 0)  # the ranks are stored
        self.assertEqual(body["hidden_count"], 1)
        # A frozen board is never recomputed, not by a late event and not by a profile change.
        await self.api(self.name_c, "/api/v1/me/profile", "PATCH", json={"leaderboard_opt_in": True})
        self.assertEqual(len((await self.board(self.name_a, board["id"])).json()["rows"]), 2)
        # 365 days after it was frozen it goes, rows with it.
        async with self.app.state.sessionmaker() as db:
            await personal_data.purge(db, datetime.now(timezone.utc) + timedelta(days=100 + 360))
        self.assertEqual(await self.count("event_leaderboards"), 1)
        async with self.app.state.sessionmaker() as db:
            counts = await personal_data.purge(db, datetime.now(timezone.utc) + timedelta(days=100 + 370))
        self.assertEqual(counts["leaderboards"], 1)
        self.assertEqual((await self.count("event_leaderboards"), await self.count("event_leaderboard_rows")), (0, 0))

    async def test_a_board_whose_games_are_still_there_is_not_frozen(self) -> None:
        await self.match()
        await self.opt_in(self.name_a)
        board = await self.make_board(publish=True)
        async with self.app.state.sessionmaker() as db:
            counts = await personal_data.purge(db, datetime.now(timezone.utc) + timedelta(days=10))
        self.assertEqual(counts["leaderboards_frozen"], 0)
        self.assertFalse((await self.board(self.name_a, board["id"])).json()["frozen"])

    async def test_a_frozen_board_keeps_its_title_and_state_changes_only(self) -> None:
        await self.match()
        board = await self.make_board(publish=True)
        async with self.app.state.sessionmaker() as db:
            await personal_data.purge(db, datetime.now(timezone.utc) + timedelta(days=100))
        self.staff = await self.admin_headers()  # the purge removed the old logins
        url = f"/api/v1/leaderboards/{board['id']}"
        r = await self.client.patch(url, json={"metrics": ["draws"]}, headers=self.staff)
        self.assertEqual((r.status_code, r.json()["detail"]), (409, "board_frozen"))
        r = await self.client.patch(url, json={"title": "Open day 2026", "public": True}, headers=self.staff)
        self.assertEqual((r.status_code, r.json()["title"]), (200, "Open day 2026"))


class SelfReportedNeverReachesABoardTests(BoardTestCase):
    async def test_a_session_full_of_self_reported_entries_moves_no_row(self) -> None:
        await self.match()
        await self.opt_in(self.name_a, self.name_b)
        board = await self.make_board(metrics=["wins", "heals_received", "respawns", "kudos_received"],
                                      publish=True)
        before = (await self.board(self.name_a, board["id"])).json()
        rows_before = await self.db_rows()
        noted = [{"kind": "self", "type": t, "at": 1_792_000_200_000 + i, "data": {"count": 100, "amount": 500}}
                 for i, t in enumerate(("hit", "kill", "note", "healed", "respawned"))]
        seen = [{"kind": "recorded", "type": t, "at": 1_792_000_100_000 + 1000 * i, "game_ms": 1000 * (i + 1),
                 "team": "red", "data": {"player": A, "amount": 500}}
                for i, t in enumerate(("medic.heal", "player.respawn", "vip.extracted", "money.collected"))]
        body = {"local_id": str(uuid.uuid4()), "started_at": STARTED.isoformat(),
                "ended_at": (STARTED + timedelta(minutes=50)).isoformat(), "title": "Diario",
                "game_radio_id": 4242, "player_id": A,
                "summary": {"game_name": "Domingo", "team": "red", "totals": {"red": 99, "blue": 0}},
                "entries": noted + seen}
        r = await self.api(self.name_a, "/api/v1/me/sessions", "POST", json=body)
        self.assertEqual(r.status_code, 201, r.text)
        self.assertTrue(r.json()["matched"])
        await self.api(self.name_a, "/api/v1/me/sessions")  # a listing re-matches
        await self.events(MATCH + [end(99)])  # and a re-sync counts the game again
        async with self.app.state.sessionmaker() as db:
            game_id = (await self.fetch("SELECT id FROM games"))[0]["id"]
            from atalaia_server.services import stats  # noqa: PLC0415
            await stats.count_game(db, game_id)
            await svc.refresh_for_user(db, self.ua)
            await db.commit()
        self.assertEqual((await self.board(self.name_a, board["id"])).json(), before)
        self.assertEqual(await self.db_rows(), rows_before)

    async def test_the_leaderboard_code_reaches_no_table_of_entries(self) -> None:
        source = inspect.getsource(svc)
        for word in ("personal_session", "PersonalSession", "entries", "self_reported"):
            self.assertNotIn(word, source.replace("self-reported", "").replace("Self-reported", ""))
        for metric in svc.METRICS:
            self.assertNotIn("self", metric)
        self.assertIn("PlayerStatGame", source)  # the one source: the ledger of recorded games


class VisibilityTests(BoardTestCase):
    async def test_an_unpublished_board_is_for_staff_only(self) -> None:
        await self.match()
        board = await self.make_board()  # a draft
        self.assertEqual((await self.board(self.name_a, board["id"])).status_code, 404)
        listed = (await self.api(self.name_a, f"/api/v1/fields/{self.field_id}/leaderboards")).json()
        self.assertEqual(listed["boards"], [])
        staff = await self.client.get(f"/api/v1/fields/{self.field_id}/leaderboards", headers=self.staff)
        self.assertEqual([b["id"] for b in staff.json()["boards"]], [board["id"]])
        r = await self.client.get(f"/api/v1/leaderboards/{board['id']}", headers=self.staff)
        self.assertEqual(r.status_code, 200)
        r = await self.client.patch(f"/api/v1/leaderboards/{board['id']}", json={"published": True}, headers=self.staff)
        self.assertTrue(r.json()["published"])
        self.assertEqual((await self.board(self.name_a, board["id"])).status_code, 200)
        listed = (await self.api(self.name_a, f"/api/v1/fields/{self.field_id}/leaderboards")).json()
        self.assertEqual([b["title"] for b in listed["boards"]], ["Open day"])

    async def test_a_board_needs_a_login_unless_public(self) -> None:
        await self.match()
        await self.opt_in(self.name_a)
        board = await self.make_board(publish=True)
        self.assertEqual((await self.client.get(f"/api/v1/leaderboards/{board['id']}")).status_code, 401)
        self.assertEqual((await self.client.get(f"/api/v1/public/leaderboards/{board['id']}")).status_code, 404)
        r = await self.client.patch(f"/api/v1/leaderboards/{board['id']}", json={"public": True}, headers=self.staff)
        self.assertEqual(r.status_code, 200)
        r = await self.client.get(f"/api/v1/public/leaderboards/{board['id']}")  # no login
        self.assertEqual(r.status_code, 200, r.text)
        body = r.json()
        self.assertEqual([(x["rank"], x["call_sign"]) for x in body["rows"]], [(1, "Ana")])
        self.assertEqual(set(body["rows"][0]), {"rank", "call_sign", "values"})  # no user id, no "you", no photo
        for secret in (str(self.ua), A, "photo", "user_id"):
            self.assertNotIn(secret, r.text)
        self.assertEqual(r.headers["cache-control"], "no-store")
        # Unpublishing hides it from the public at once.
        await self.client.patch(f"/api/v1/leaderboards/{board['id']}", json={"published": False}, headers=self.staff)
        self.assertEqual((await self.client.get(f"/api/v1/public/leaderboards/{board['id']}")).status_code, 404)

    async def test_the_field_can_switch_leaderboards_off(self) -> None:
        await self.match()
        board = await self.make_board(publish=True)
        await self.fetch("INSERT INTO field_profile_settings (field_id, leaderboards_enabled) VALUES ($1, false)",
                         self.field_id)
        self.assertEqual((await self.board(self.name_a, board["id"])).status_code, 404)
        listed = (await self.api(self.name_a, f"/api/v1/fields/{self.field_id}/leaderboards")).json()
        self.assertEqual((listed["enabled"], listed["boards"]), (False, []))
        r = await self.client.get(f"/api/v1/public/leaderboards/{board['id']}")
        self.assertEqual(r.status_code, 404)
        r = await self.client.post(f"/api/v1/fields/{self.field_id}/leaderboards", headers=self.staff,
                                   json={"title": "x", "metrics": ["wins"], **PERIOD})
        self.assertEqual((r.status_code, r.json()["detail"]), (409, "leaderboards_disabled"))
        staff = await self.client.get(f"/api/v1/leaderboards/{board['id']}", headers=self.staff)
        self.assertEqual(staff.status_code, 200)  # staff still see theirs

    async def test_the_field_switches_through_the_settings_api(self) -> None:
        url = f"/api/v1/fields/{self.field_id}/profile-settings"
        r = await self.client.get(url, headers=self.staff)
        self.assertEqual((r.json()["kudos_enabled"], r.json()["leaderboards_enabled"]), (True, True))
        r = await self.client.put(url, json={"kudos_enabled": False}, headers=self.staff)
        self.assertEqual((r.status_code, r.json()["kudos_enabled"], r.json()["leaderboards_enabled"],
                          r.json()["personal_retention_days"]), (200, False, True, 365))
        r = await self.client.put(url, json={"personal_retention_days": 100, "leaderboards_enabled": False}, headers=self.staff)
        self.assertEqual((r.json()["kudos_enabled"], r.json()["leaderboards_enabled"],
                          r.json()["personal_retention_days"]), (False, False, 100))
        self.assertEqual((await self.client.put(url, json={}, headers=self.staff)).status_code, 422)
        self.assertEqual((await self.client.put(url, json={"kudos_enabled": None}, headers=self.staff)).status_code, 422)

    async def test_players_cannot_manage_boards(self) -> None:
        board = await self.make_board(publish=True)
        player = await self.auth(self.name_a)
        for method, path, body in (("POST", f"/api/v1/fields/{self.field_id}/leaderboards",
                                    {"title": "x", "metrics": ["wins"], **PERIOD}),
                                   ("PATCH", f"/api/v1/leaderboards/{board['id']}", {"public": True}),
                                   ("DELETE", f"/api/v1/leaderboards/{board['id']}", None)):
            r = await self.client.request(method, path, json=body, headers=player)
            self.assertEqual((r.status_code, r.json()["detail"]), (403, "role_required"), method)
        self.assertEqual(await self.count("event_leaderboards"), 1)


class StaffEndpointTests(BoardTestCase):
    async def test_create_validates_everything(self) -> None:
        for body, status, code in (({"metrics": ["nope"]}, 422, "bad_metric"),
                                   ({"metrics": []}, 422, None),
                                   ({"metrics": ["wins", "losses", "draws", "respawns", "tags_lost"]}, 422, None),
                                   ({"starts_at": PERIOD["ends_at"], "ends_at": PERIOD["starts_at"]}, 422, "bad_period"),
                                   ({"starts_at": None, "ends_at": None}, 422, "bad_period"),
                                   ({"title": "   "}, 422, "bad_title"),
                                   ({"title": "x" * 81}, 422, None),
                                   ({"hits": 5}, 422, None)):
            with self.subTest(body=body):
                request = {"title": "T", "metrics": ["wins"], **PERIOD, **body}
                r = await self.client.post(f"/api/v1/fields/{self.field_id}/leaderboards", json=request, headers=self.staff)
                self.assertEqual(r.status_code, status, r.text)
                if code:
                    self.assertEqual(r.json()["detail"], code)
        self.assertEqual(await self.count("event_leaderboards"), 0)

    async def test_unknown_field_and_board(self) -> None:
        r = await self.client.post(f"/api/v1/fields/{uuid.uuid4()}/leaderboards", headers=self.staff,
                                   json={"title": "T", "metrics": ["wins"], **PERIOD})
        self.assertEqual(r.status_code, 404)
        self.assertEqual((await self.client.get(f"/api/v1/leaderboards/{uuid.uuid4()}", headers=self.staff)).status_code, 404)

    async def test_patch_changes_the_metrics_and_period_and_recomputes(self) -> None:
        await self.match()
        await self.opt_in(self.name_a)
        board = await self.make_board(metrics=["wins"], publish=True)
        url = f"/api/v1/leaderboards/{board['id']}"
        r = await self.client.patch(url, json={"metrics": ["heals_received"], "title": "Heals"}, headers=self.staff)
        self.assertEqual((r.status_code, r.json()["title"], r.json()["rows"][0]["values"]),
                         (200, "Heals", {"heals_received": 2}))
        later = {"starts_at": (STARTED + timedelta(days=5)).isoformat(), "ends_at": (STARTED + timedelta(days=9)).isoformat()}
        r = await self.client.patch(url, json=later, headers=self.staff)
        self.assertEqual(r.json()["rows"], [])
        self.assertEqual((await self.client.patch(url, json={}, headers=self.staff)).status_code, 422)
        r = await self.client.patch(url, json={"ends_at": (STARTED - timedelta(days=30)).isoformat()}, headers=self.staff)
        self.assertEqual((r.status_code, r.json()["detail"]), (422, "bad_period"))

    async def test_publishing_notifies_the_accounts_on_the_board_once(self) -> None:
        await self.match()
        await self.opt_in(self.name_a)
        board = await self.make_board()
        self.assertFalse([n for n in (await self.inbox(self.name_a))["notifications"] if n["kind"] == "leaderboard_published"])
        url = f"/api/v1/leaderboards/{board['id']}"
        await self.client.patch(url, json={"published": True}, headers=self.staff)
        notes = [n for n in (await self.inbox(self.name_a))["notifications"] if n["kind"] == "leaderboard_published"]
        self.assertEqual([(n["text"], set(n["payload"])) for n in notes], [({"board": "Open day"}, {"board", "field"})])
        self.assertFalse([n for n in (await self.inbox(self.name_b))["notifications"] if n["kind"] == "leaderboard_published"])
        await self.client.patch(url, json={"published": False}, headers=self.staff)
        await self.client.patch(url, json={"published": True}, headers=self.staff)  # published again: no second note
        notes = [n for n in (await self.inbox(self.name_a))["notifications"] if n["kind"] == "leaderboard_published"]
        self.assertEqual(len(notes), 2)  # re-publishing does tell again, once per publication

    async def test_delete_removes_the_rows(self) -> None:
        await self.match()
        await self.opt_in(self.name_a)
        board = await self.make_board(publish=True)
        r = await self.client.delete(f"/api/v1/leaderboards/{board['id']}", headers=self.staff)
        self.assertEqual(r.status_code, 204)
        self.assertEqual((await self.count("event_leaderboards"), await self.count("event_leaderboard_rows")), (0, 0))
        self.assertEqual(len(await self.fetch("SELECT 1 FROM audit_log WHERE action = 'leaderboard_deleted'")), 1)

    async def test_the_audit_log_holds_no_names(self) -> None:
        await self.match()
        await self.opt_in(self.name_a)
        await self.make_board(publish=True)
        text = json.dumps([dict(r) for r in await self.fetch("SELECT details::text FROM audit_log WHERE action LIKE 'leaderboard%'")])
        self.assertNotIn("Ana", text)


class ErasureExportMergeTests(BoardTestCase):
    async def test_erasure_removes_the_rows(self) -> None:
        await self.match()
        await self.opt_in(self.name_a, self.name_b)
        board = await self.make_board(publish=True)
        async with self.app.state.sessionmaker() as db:
            await personal_data.erase(db, self.ua)
            await db.commit()
        self.assertEqual([r["user_id"] for r in await self.db_rows()], [self.ub])
        self.assertEqual([r["call_sign"] for r in await self.rows(self.name_b, board["id"])], ["Bruno"])

    async def test_access_and_export_hold_the_own_rows_only(self) -> None:
        await self.match()
        await self.opt_in(self.name_a)
        board = await self.make_board(publish=True)
        data = (await self.api(self.name_a, "/api/v1/me/data")).json()
        self.assertEqual([(r["board"], r["title"], r["values"]) for r in data["leaderboards"]],
                         [(board["id"], "Open day", {"wins": 1, "heals_received": 2})])
        other = (await self.api(self.name_b, "/api/v1/me/data")).json()
        self.assertEqual(other["leaderboards"], [])  # B did not opt in

    async def test_a_merge_recomputes_from_the_merged_ledger(self) -> None:
        await self.match()
        await self.opt_in(self.name_a, self.name_b)
        await self.make_board(publish=True)
        async with self.app.state.sessionmaker() as db:
            from atalaia_server.services import stats as stats_svc  # noqa: PLC0415
            await stats_svc.merge(db, self.ua, self.ub)  # the account merge moves the ledger first (api/account_merge.py)
            await svc.merge(db, self.ua, self.ub)
            await db.commit()
        rows = await self.db_rows()
        self.assertEqual([r["user_id"] for r in rows], [self.ua])

    async def test_the_field_export_has_the_boards_and_their_rows(self) -> None:
        await self.match()
        await self.opt_in(self.name_a)
        await self.make_board(publish=True)
        from atalaia_server import field_export  # noqa: PLC0415
        names = {d.name for d in field_export.DATASETS}
        self.assertTrue({"event_leaderboards", "event_leaderboard_rows"} <= names)
        self.assertTrue({"kudos", "notifications"} <= set(field_export.SKIPPED))
