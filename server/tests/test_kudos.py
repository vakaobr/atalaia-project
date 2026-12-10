# SPDX-FileCopyrightText: 2026 The Atalaia contributors
# SPDX-License-Identifier: AGPL-3.0-or-later
"""Kudos and the notification inbox (increment 12 of RFC 0000; PRF-27, PRF-28, KUD-*):

- the candidates list: accounts that played the game, show a call sign and accept kudos; never a player id, never a
  player without an account;
- the window (the game ended, at most 7 days ago) and the uniqueness (once per giver, receiver and game), with the
  refusals' codes; no text anywhere;
- privacy: a player id with no account, an account without a call sign and one that turned kudos off all answer the same
  403 ``not_in_game``; a game the caller did not play is the same 403;
- the switches (the player's, the field's), the inbox (kudos received, achievements earned) with ``read``;
- retention (kudos 365 days, the inbox 90), erasure in both directions, export, account merge.

Hosted isolation is in ``test_tenants``.

    python3 tools/docker_server.py test tests.test_kudos
"""

from __future__ import annotations

import io
import json
import uuid
import zipfile
from datetime import datetime, timedelta, timezone
from typing import Any, Optional

from atalaia_server import personal_data
from atalaia_server.services import kudos as kudos_svc

from .test_stats import A, B, C, NOBODY, PLAY, StatsTestCase, checkin, end, ev
from .test_sync import adjustment


# The game of the tests: A (red), B and C (blue and red), and a player id nobody holds; events in id order.
MATCH = PLAY[:3] + [checkin(4, C, "red")] + PLAY[3:]


class KudosTestCase(StatsTestCase):
    async def asyncSetUp(self) -> None:
        await super().asyncSetUp()
        self.uc, self.name_c = await self.player("carla", C)
        self.ud, self.name_d, _ = await self.make_user("daniel")  # an account that never played
        for name, call_sign in ((self.name_a, "Ana"), (self.name_b, "Bruno"), (self.name_c, "Carla"),
                                (self.name_d, "Daniel")):
            r = await self.api(name, "/api/v1/me/profile", "PATCH", json={"call_sign": call_sign})
            self.assertEqual(r.status_code, 200, r.text)

    async def match(self) -> str:
        """A game A, B and C played (and NOBODY, who has no account), ended."""
        return await self.play(MATCH)

    async def candidates(self, name: str, game: str) -> Any:
        return await self.api(name, f"/api/v1/games/{game}/kudos-candidates")

    async def give(self, name: str, game: str, to: uuid.UUID) -> Any:
        return await self.api(name, f"/api/v1/games/{game}/kudos/{to}", "POST")

    async def age(self, game: str, days: float) -> None:
        """The game ended ``days`` days ago."""
        when = datetime.now(timezone.utc) - timedelta(days=days)
        await self.fetch("UPDATE games SET ended_at = $1, updated_at = $1 WHERE id = $2::uuid", when, game)

    async def inbox(self, name: str, lang: str = "en") -> dict[str, Any]:
        return (await self.api(name, f"/api/v1/me/notifications?lang={lang}")).json()


class CandidatesTests(KudosTestCase):
    async def test_the_accounts_that_played_with_a_call_sign(self) -> None:
        game = await self.match()
        r = await self.candidates(self.name_a, game)
        self.assertEqual(r.status_code, 200, r.text)
        body = r.json()
        self.assertEqual(body["game"], game)
        self.assertTrue(body["open"] and body["can_give"])
        self.assertEqual({(c["call_sign"], c["given"]) for c in body["candidates"]},
                         {("Bruno", False), ("Carla", False)})  # not oneself, not Daniel (did not play)
        self.assertEqual({c["user_id"] for c in body["candidates"]}, {str(self.ub), str(self.uc)})
        self.assertIsNotNone(body["window_ends_at"])

    async def test_a_player_without_an_account_is_never_there_and_no_player_id_is_shown(self) -> None:
        game = await self.match()
        text = (await self.candidates(self.name_a, game)).text
        for secret in (NOBODY, A, B, C, "p-"):
            self.assertNotIn(secret, text)

    async def test_who_has_no_call_sign_or_turned_kudos_off_is_not_listed(self) -> None:
        game = await self.match()
        await self.api(self.name_b, "/api/v1/me/profile", "PATCH", json={"kudos_receive": False})
        await self.api(self.name_c, "/api/v1/me/profile", "PATCH", json={"call_sign": None})
        body = (await self.candidates(self.name_a, game)).json()
        self.assertEqual(body["candidates"], [])

    async def test_a_game_the_caller_did_not_play_or_that_does_not_exist_is_the_same_403(self) -> None:
        game = await self.match()
        for path in (f"/api/v1/games/{game}/kudos-candidates", f"/api/v1/games/{uuid.uuid4()}/kudos-candidates"):
            r = await self.api(self.name_d, path)
            self.assertEqual((r.status_code, r.json()["detail"]), (403, "not_in_game"), path)

    async def test_the_candidates_know_what_was_given_and_the_window(self) -> None:
        game = await self.match()
        await self.give(self.name_a, game, self.ub)
        body = (await self.candidates(self.name_a, game)).json()
        self.assertEqual({c["call_sign"]: c["given"] for c in body["candidates"]}, {"Bruno": True, "Carla": False})
        await self.age(game, 8)
        body = (await self.candidates(self.name_a, game)).json()
        self.assertFalse(body["open"])

    async def test_a_game_that_has_not_ended_is_not_open(self) -> None:
        game = await self.play(MATCH, ended=False)
        body = (await self.candidates(self.name_a, game)).json()
        self.assertEqual((body["open"], body["window_ends_at"]), (False, None))
        r = await self.give(self.name_a, game, self.ub)
        self.assertEqual((r.status_code, r.json()["detail"]), (409, "game_not_ended"))

    async def test_can_give_is_false_without_a_call_sign_or_with_giving_off(self) -> None:
        game = await self.match()
        await self.api(self.name_a, "/api/v1/me/profile", "PATCH", json={"kudos_give": False})
        self.assertFalse((await self.candidates(self.name_a, game)).json()["can_give"])

    async def test_the_field_can_switch_kudos_off(self) -> None:
        game = await self.match()
        await self.fetch("INSERT INTO field_profile_settings (field_id, kudos_enabled) VALUES ($1, false)", self.field_id)
        r = await self.candidates(self.name_a, game)
        self.assertEqual((r.status_code, r.json()["detail"]), (404, "kudos_disabled"))
        r = await self.give(self.name_a, game, self.ub)
        self.assertEqual((r.status_code, r.json()["detail"]), (404, "kudos_disabled"))
        self.assertEqual(await self.count("kudos"), 0)

    async def test_every_route_needs_a_login(self) -> None:
        for method, path in (("GET", f"/api/v1/games/{uuid.uuid4()}/kudos-candidates"),
                             ("POST", f"/api/v1/games/{uuid.uuid4()}/kudos/{uuid.uuid4()}"),
                             ("GET", "/api/v1/me/kudos"), ("GET", "/api/v1/me/notifications"),
                             ("POST", "/api/v1/me/notifications/read")):
            r = await self.client.request(method, path)
            self.assertEqual(r.status_code, 401, path)


class WindowAndUniquenessTests(KudosTestCase):
    async def test_a_kudos_is_made_once_per_giver_receiver_and_game(self) -> None:
        game = await self.match()
        r = await self.give(self.name_a, game, self.ub)
        self.assertEqual(r.status_code, 201, r.text)
        self.assertEqual(r.json()["call_sign"], "Bruno")
        self.assertEqual(set(r.json()), {"id", "receiver", "call_sign", "created_at"})  # no text, no game, no giver
        again = await self.give(self.name_a, game, self.ub)
        self.assertEqual((again.status_code, again.json()["detail"]), (409, "kudos_given"))
        self.assertEqual(await self.count("kudos"), 1)
        # The other direction, and another receiver, are their own kudos.
        self.assertEqual((await self.give(self.name_b, game, self.ua)).status_code, 201)
        self.assertEqual((await self.give(self.name_a, game, self.uc)).status_code, 201)
        self.assertEqual(await self.count("kudos"), 3)

    async def test_a_second_game_is_a_new_kudos(self) -> None:
        game = await self.match()
        await self.give(self.name_a, game, self.ub)
        await self.make_game(game={"game_id": 7, "game_seed": 7})
        from .test_sync import envelope  # noqa: PLC0415
        await self.post("events", envelope(game={"game_id": 7, "game_seed": 7}, after_id=0,
                                           events=[checkin(1, A, "red"), checkin(2, B, "red"), end(3)]))
        second = (await self.fetch("SELECT id FROM games WHERE game_id = 7"))[0]["id"]
        self.assertEqual((await self.give(self.name_a, str(second), self.ub)).status_code, 201)
        self.assertEqual(await self.count("kudos"), 2)

    async def test_the_window_is_seven_days_after_the_game(self) -> None:
        game = await self.match()
        await self.age(game, 6.9)
        self.assertEqual((await self.give(self.name_a, game, self.ub)).status_code, 201)
        await self.age(game, 7.1)
        r = await self.give(self.name_a, game, self.uc)
        self.assertEqual((r.status_code, r.json()["detail"]), (410, "kudos_window_closed"))
        self.assertEqual(await self.count("kudos"), 1)

    async def test_the_refusals(self) -> None:
        game = await self.match()
        r = await self.give(self.name_a, game, self.ua)
        self.assertEqual((r.status_code, r.json()["detail"]), (422, "kudos_self"))
        r = await self.give(self.name_d, game, self.ub)  # an account that did not play
        self.assertEqual((r.status_code, r.json()["detail"]), (403, "not_in_game"))
        await self.api(self.name_a, "/api/v1/me/profile", "PATCH", json={"kudos_give": False})
        r = await self.give(self.name_a, game, self.ub)
        self.assertEqual((r.status_code, r.json()["detail"]), (403, "kudos_give_off"))
        await self.api(self.name_a, "/api/v1/me/profile", "PATCH", json={"kudos_give": True, "call_sign": None})
        r = await self.give(self.name_a, game, self.ub)
        self.assertEqual((r.status_code, r.json()["detail"]), (403, "call_sign_required"))
        self.assertEqual(await self.count("kudos"), 0)

    async def test_who_is_no_account_or_does_not_accept_kudos_answers_as_someone_who_did_not_play(self) -> None:
        game = await self.match()
        await self.api(self.name_b, "/api/v1/me/profile", "PATCH", json={"kudos_receive": False})
        answers = []
        for target in (self.ub,                          # an account that turned kudos off
                       self.ud,                          # an account that did not play
                       uuid.uuid4()):                    # no account at all (a player id has none to name)
            r = await self.give(self.name_a, game, target)
            answers.append((r.status_code, r.text))
        self.assertEqual(len(set(answers)), 1, answers)
        self.assertEqual(answers[0][0], 403)

    async def test_a_receiver_without_a_call_sign_cannot_be_chosen(self) -> None:
        game = await self.match()
        await self.api(self.name_c, "/api/v1/me/profile", "PATCH", json={"call_sign": None})
        r = await self.give(self.name_a, game, self.uc)
        self.assertEqual((r.status_code, r.json()["detail"]), (403, "not_in_game"))

    async def test_the_endpoint_takes_no_text(self) -> None:
        game = await self.match()
        r = await self.api(self.name_a, f"/api/v1/games/{game}/kudos/{self.ub}", "POST", json={"text": "hello"})
        self.assertEqual(r.status_code, 201)  # a body is ignored: there is nowhere to keep it
        row = (await self.fetch("SELECT * FROM kudos"))[0]
        self.assertEqual(set(row.keys()), {"id", "giver", "receiver", "game", "game_radio_id", "created_at", "seen_at"})

    async def test_the_audit_log_holds_ids_only(self) -> None:
        game = await self.match()
        await self.give(self.name_a, game, self.ub)
        rows = await self.fetch("SELECT details FROM audit_log WHERE action = 'kudos_given'")
        self.assertEqual(len(rows), 1)
        self.assertNotIn("Bruno", str(rows[0]["details"]))
        self.assertNotIn(str(self.ub), str(rows[0]["details"]))


class InboxTests(KudosTestCase):
    async def test_kudos_and_an_achievement_reach_the_inbox_with_current_names(self) -> None:
        game = await self.match()  # A, B and C earn first_game on counting
        before = await self.inbox(self.name_b)
        self.assertEqual({n["kind"] for n in before["notifications"]}, {"achievement_earned"})
        await self.give(self.name_a, game, self.ub)
        body = await self.inbox(self.name_b)
        kinds = [n["kind"] for n in body["notifications"]]
        self.assertEqual(kinds.count("kudos_received"), 1)
        kudos = next(n for n in body["notifications"] if n["kind"] == "kudos_received")
        self.assertEqual(kudos["text"], {"call_sign": "Ana"})
        self.assertEqual(set(kudos["payload"]), {"kudos", "game"})  # ids only, no name stored
        achievements = {n["payload"]["achievement_id"]: n["text"]["achievement"] for n in body["notifications"]
                        if n["kind"] == "achievement_earned"}
        self.assertIn("first_kudos", achievements)  # "first kudos received"
        self.assertEqual(achievements["first_kudos"], "First kudos")
        self.assertEqual(body["unread"], len(body["notifications"]))
        pt = await self.inbox(self.name_b, "pt")
        self.assertIn("Primeiros kudos", {n["text"].get("achievement") for n in pt["notifications"]})
        self.assertNotIn("Ana", json.dumps(await self.fetch("SELECT payload::text FROM notifications"), default=str))

    async def test_a_second_kudos_does_not_repeat_the_achievement(self) -> None:
        game = await self.match()
        await self.give(self.name_a, game, self.ub)
        await self.give(self.name_c, game, self.ub)
        body = await self.inbox(self.name_b)
        self.assertEqual(sum(1 for n in body["notifications"] if n["kind"] == "kudos_received"), 2)
        self.assertEqual(sum(1 for n in body["notifications"]
                             if n["payload"].get("achievement_id") == "first_kudos"), 1)

    async def test_a_resync_adds_no_achievement_note(self) -> None:
        await self.match()
        n = (await self.inbox(self.name_a))["notifications"]
        await self.events(MATCH + [end(99)])
        self.assertEqual(len((await self.inbox(self.name_a))["notifications"]), len(n))

    async def test_a_cleared_call_sign_leaves_no_name_behind(self) -> None:
        game = await self.match()
        await self.give(self.name_a, game, self.ub)
        await self.api(self.name_a, "/api/v1/me/profile", "PATCH", json={"call_sign": None})
        kudos = next(n for n in (await self.inbox(self.name_b))["notifications"] if n["kind"] == "kudos_received")
        self.assertEqual(kudos["text"], {"call_sign": None})

    async def test_read_some_or_all_and_only_ones_own(self) -> None:
        game = await self.match()
        await self.give(self.name_a, game, self.ub)
        notes = (await self.inbox(self.name_b))["notifications"]
        first = notes[0]["id"]
        r = await self.api(self.name_a, "/api/v1/me/notifications/read", "POST", json={"ids": [first]})  # not A's
        self.assertEqual(r.status_code, 200)
        self.assertEqual((await self.inbox(self.name_b))["unread"], len(notes))
        r = await self.api(self.name_b, "/api/v1/me/notifications/read", "POST", json={"ids": [first]})
        self.assertEqual(r.json()["unread"], len(notes) - 1)
        r = await self.api(self.name_b, "/api/v1/me/notifications/read", "POST")
        self.assertEqual(r.json()["unread"], 0)
        body = await self.inbox(self.name_b)
        self.assertTrue(all(n["read_at"] for n in body["notifications"]))
        seen = (await self.api(self.name_b, "/api/v1/me/kudos")).json()["received"]
        self.assertTrue(all(k["seen"] for k in seen))

    async def test_the_limit_and_the_order(self) -> None:
        await self.match()
        body = (await self.api(self.name_a, "/api/v1/me/notifications?limit=1")).json()
        self.assertEqual(len(body["notifications"]), 1)
        r = await self.api(self.name_a, "/api/v1/me/notifications?limit=0")
        self.assertEqual(r.status_code, 422)

    async def test_my_kudos_both_directions(self) -> None:
        game = await self.match()
        await self.give(self.name_a, game, self.ub)
        await self.give(self.name_b, game, self.ua)
        mine = (await self.api(self.name_a, "/api/v1/me/kudos")).json()
        self.assertEqual([k["from_call_sign"] for k in mine["received"]], ["Bruno"])
        self.assertEqual([k["to_call_sign"] for k in mine["given"]], ["Bruno"])
        self.assertEqual(mine["received"][0]["game"]["name"], "Domingo")
        other = (await self.api(self.name_d, "/api/v1/me/kudos")).json()
        self.assertEqual(other, {"received": [], "given": []})  # nothing of other accounts


class RetentionErasureExportMergeTests(KudosTestCase):
    async def test_kudos_after_365_days_and_the_inbox_after_90(self) -> None:
        game = await self.match()
        await self.give(self.name_a, game, self.ub)
        self.assertGreater(await self.count("notifications"), 0)
        async with self.app.state.sessionmaker() as db:
            counts = await personal_data.purge(db, datetime.now(timezone.utc) + timedelta(days=100))
        self.assertGreater(counts["notifications"], 0)
        self.assertEqual((await self.count("notifications"), await self.count("kudos")), (0, 1))
        async with self.app.state.sessionmaker() as db:
            counts = await personal_data.purge(db, datetime.now(timezone.utc) + timedelta(days=400))
        self.assertEqual((counts["kudos"], await self.count("kudos")), (1, 0))

    async def test_the_game_going_unlinks_the_kudos_which_stay(self) -> None:
        game = await self.match()
        await self.give(self.name_a, game, self.ub)
        async with self.app.state.sessionmaker() as db:
            await personal_data.purge(db, datetime.now(timezone.utc) + timedelta(days=100))
        self.assertEqual(await self.count("games"), 0)
        row = (await self.fetch("SELECT game, game_radio_id FROM kudos"))[0]
        self.assertIsNone(row["game"])
        self.assertIsNotNone(row["game_radio_id"])
        mine = (await self.api(self.name_b, "/api/v1/me/kudos")).json()["received"]
        self.assertEqual((len(mine), mine[0]["game"]), (1, None))

    async def test_erasure_removes_kudos_in_both_directions_and_the_inbox(self) -> None:
        game = await self.match()
        await self.give(self.name_a, game, self.ub)
        await self.give(self.name_b, game, self.uc)
        await self.give(self.name_c, game, self.ua)
        async with self.app.state.sessionmaker() as db:
            await personal_data.erase(db, self.ub)
            await db.commit()
        self.assertEqual({(r["giver"], r["receiver"]) for r in await self.fetch("SELECT giver, receiver FROM kudos")},
                         {(self.uc, self.ua)})
        self.assertEqual(len(await self.fetch("SELECT 1 FROM notifications WHERE user_id = $1", self.ub)), 0)
        self.assertGreater(await self.count("notifications"), 0)  # the others' inboxes stay

    async def test_access_and_export_hold_both_directions_with_call_signs(self) -> None:
        game = await self.match()
        await self.give(self.name_a, game, self.ub)
        await self.give(self.name_b, game, self.ua)
        data = (await self.api(self.name_a, "/api/v1/me/data")).json()
        self.assertEqual([k["from_call_sign"] for k in data["kudos"]["received"]], ["Bruno"])
        self.assertEqual([k["to_call_sign"] for k in data["kudos"]["given"]], ["Bruno"])
        self.assertTrue(data["notifications"])
        self.assertEqual(data["leaderboards"], [])
        r = await self.api(self.name_a, "/api/v1/me/export")
        with zipfile.ZipFile(io.BytesIO(r.content)) as zf:
            files = {n.removeprefix("export/"): zf.read(n) for n in zf.namelist()}
        self.assertEqual(json.loads(files["kudos.json"]), data["kudos"])
        self.assertEqual(json.loads(files["notifications.json"]), data["notifications"])
        self.assertEqual(json.loads(files["leaderboards.json"]), [])
        self.assertNotIn(str(self.uc).encode(), b"".join(files.values()))

    async def test_a_merge_moves_kudos_and_the_inbox(self) -> None:
        game = await self.match()
        await self.give(self.name_b, game, self.uc)   # B -> C
        await self.give(self.name_a, game, self.uc)   # A -> C
        await self.give(self.name_a, game, self.ub)   # A -> B: becomes a kudos to oneself, so it goes
        await self.give(self.name_c, game, self.ub)   # C -> B
        async with self.app.state.sessionmaker() as db:
            await kudos_svc.merge(db, self.ua, self.ub)  # B into A
            await db.commit()
        rows = {(r["giver"], r["receiver"]) for r in await self.fetch("SELECT giver, receiver FROM kudos")}
        self.assertEqual(rows, {(self.ua, self.uc), (self.uc, self.ua)})  # the twin A -> C kept once
        self.assertEqual(await self.count("kudos"), 2)
        self.assertEqual(len(await self.fetch("SELECT 1 FROM notifications WHERE user_id = $1", self.ub)), 0)
