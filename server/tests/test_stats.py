# SPDX-FileCopyrightText: 2026 The Atalaia contributors
# SPDX-License-Identifier: AGPL-3.0-or-later
"""The player's lifetime stats and achievements (increment 11 of RFC 0000; PRF-1, PRF-22, PRF-23, PRF-25, STS-*):

- the counting rule from event fixtures (``contributions``), with no database;
- an ended game counted through the real sync endpoints: games, results, time, respawns, heals, tags, VIP, money, chrono;
- idempotence across re-syncs, duplicates and a second copy of the game's metadata, and the difference a late event makes;
- **the self-reported negative test**: entries a player noted down, in any shape, change no counter and earn nothing, and
  the counting module can reach no table of them;
- a reset, the 90-day purge (counters stay, the ledger goes), erasure, the export and the account merge;
- the catalogue in four languages, and who sees which achievements.

Hosted isolation is in ``test_tenants``.

    python3 tools/docker_server.py test tests.test_stats
"""

from __future__ import annotations

import inspect
import io
import json
import unittest
import uuid
import zipfile
from datetime import datetime, timedelta, timezone
from types import SimpleNamespace
from typing import Any, Optional

from atalaia_server import achievements, personal_data
from atalaia_server.models import FieldPlayerId
from atalaia_server.services import stats as svc
from atalaia_server.stats_models import COUNTERS

from .base import PASSWORD, AppTestCase
from .test_sync import GAME, META, SyncTestCase, adjustment, envelope, event

A, B, C = "p-aaaaaaaaaaaa", "p-bbbbbbbbbbbb", "p-cccccccccccc"  # the field's pseudonymous ids (A and B have accounts)
NOBODY = "p-zzzzzzzzzzzz"
META_STARTED = META["started_at"]  # when the synced game started, to the second


def ev(eid: int, etype: str, team: Optional[str] = None, **data: Any) -> dict[str, Any]:
    return event(eid, node=0, etype=etype, team=team, data=data)


def checkin(eid: int, player: str, team: str) -> dict[str, Any]:
    return ev(eid, "player.checkin", team, player=player)


def end(eid: int) -> dict[str, Any]:
    return ev(eid, "game.end", None)


def rows_of(events: list[dict[str, Any]]) -> list[tuple[Any, ...]]:
    """The tuples ``contributions`` reads, as the database would give them."""
    return [(e["t"], e["id"], e["type"], e["team"], e["data"]) for e in sorted(events, key=lambda e: (e["t"], e["id"]))]


GAME_OBJ = SimpleNamespace(mode_id="org.atalaia.domination", duration_ms=600_000)

PLAY = [checkin(1, A, "red"), checkin(2, B, "blue"), checkin(3, NOBODY, "blue"),
        ev(10, "player.respawn", "red", player=A, lives_left=1),
        ev(11, "medic.heal", "red", player=A, player_heals_used=1),
        ev(12, "medic.heal", "red", player=A, player_heals_used=2),
        ev(13, "kill.confirmed", "red", player=B, owner="blue"),
        ev(14, "kill.denied", "blue", player=B, owner="blue"),
        ev(15, "vip.extracted", "red", player=A),
        ev(16, "money.collected", "red", player=A, amount=30),
        ev(17, "money.deposited", "red", player=A, amount=20),
        ev(18, "chrono.checkin", None, player=B, replica="r-1"),
        adjustment(20, "red", 10)]


class CountingRuleTests(unittest.TestCase):
    def test_a_game_from_its_events(self) -> None:
        got = svc.contributions(GAME_OBJ, rows_of(PLAY), "red")
        self.assertEqual(set(got), {A, B, NOBODY})
        a = got[A]
        self.assertEqual((a["games_played"], a["wins"], a["losses"], a["draws"], a["time_played_ms"]),
                         (1, 1, 0, 0, 600_000))
        self.assertEqual((a["respawns"], a["heals_received"], a["vip_extractions"], a["money_collected"],
                          a["money_deposited"]), (1, 2, 1, 30, 20))
        b = got[B]
        self.assertEqual((b["wins"], b["losses"], b["tags_lost"], b["tags_recovered"], b["chrono_passes"]),
                         (0, 1, 1, 1, 1))
        self.assertTrue(a["respawn_game"])  # somebody respawned: the game had respawns

    def test_a_draw_and_no_winner(self) -> None:
        got = svc.contributions(GAME_OBJ, rows_of([checkin(1, A, "red")]), None)
        self.assertEqual((got[A]["wins"], got[A]["losses"], got[A]["draws"]), (0, 0, 1))

    def test_the_latest_checkin_gives_the_team(self) -> None:
        events = [checkin(1, A, "red"), checkin(5, A, "blue")]
        self.assertEqual(svc.contributions(GAME_OBJ, rows_of(events), "blue")[A]["wins"], 1)

    def test_an_event_for_a_player_who_never_checked_in_counts_for_no_one(self) -> None:
        got = svc.contributions(GAME_OBJ, rows_of([ev(1, "medic.heal", "red", player=A)]), "red")
        self.assertEqual(got, {})

    def test_bad_amounts_and_ids_are_ignored(self) -> None:
        events = [checkin(1, A, "red"), ev(2, "money.collected", "red", player=A, amount=True),
                  ev(3, "money.collected", "red", player=A, amount="9"),
                  ev(4, "money.collected", "red", player=A, amount=-5), ev(5, "medic.heal", "red", player=7),
                  ev(6, "medic.heal", "red")]
        got = svc.contributions(GAME_OBJ, rows_of(events), "red")[A]
        self.assertEqual((got["money_collected"], got["heals_received"]), (0, 0))

    def test_the_join_of_two_ids_of_one_account_counts_the_game_once(self) -> None:
        parts = svc.contributions(GAME_OBJ, rows_of([checkin(1, A, "red"), checkin(2, C, "red"),
                                                     ev(3, "medic.heal", "red", player=A),
                                                     ev(4, "medic.heal", "red", player=C)]), "red")
        joined = svc.join([parts[A], parts[C]])
        self.assertEqual((joined["games_played"], joined["wins"], joined["heals_received"], joined["time_played_ms"]),
                         (1, 1, 2, 600_000))

    def test_the_catalogue(self) -> None:
        self.assertEqual(len(achievements.BY_ID), len(achievements.CATALOGUE))
        for a in achievements.CATALOGUE:
            with self.subTest(a=a.id):
                self.assertIn(a.tier, achievements.TIERS)
                self.assertLessEqual(len(a.id), 64)
                self.assertEqual(set(a.texts), set(achievements.LANGUAGES))
                for lang in achievements.LANGUAGES:
                    name, description = a.texts[lang]
                    self.assertTrue(name.strip() and description.strip())
                if a.kind == "stat":
                    self.assertIn(a.stat, COUNTERS)
        self.assertEqual(achievements.language("zh-TW"), "zh-tw")
        self.assertEqual(achievements.language("pt_PT"), "pt")
        self.assertEqual(achievements.language("fr"), "en")
        self.assertEqual(achievements.language(None), "en")

    def test_portuguese_terms(self) -> None:
        for a in achievements.CATALOGUE:
            for text in a.texts["pt"]:
                for bad in ("marshall", "esquadrão", "esquadra", "Último Elemento".lower()):
                    self.assertNotIn(bad, text.lower())

    def test_the_rules(self) -> None:
        stats = {name: 0 for name in COUNTERS}
        self.assertEqual(achievements.earned_by(stats, None), [])
        stats.update(games_played=10, wins=1, heals_received=5)
        self.assertEqual({a.id for a in achievements.earned_by(stats, None)},
                         {"first_game", "games_10", "first_win", "heals_5"})
        game = {"games_played": 1, "respawns": 0, "respawn_game": True}
        self.assertIn("no_respawn", {a.id for a in achievements.earned_by(stats, game)})
        for game in ({**game, "respawns": 1}, {**game, "respawn_game": False}, {**game, "games_played": 0}):
            self.assertNotIn("no_respawn", {a.id for a in achievements.earned_by(stats, game)})


class StatsTestCase(SyncTestCase):
    async def asyncSetUp(self) -> None:
        await super().asyncSetUp()
        self.ua, self.name_a = await self.player("ana", A)
        self.ub, self.name_b = await self.player("bruno", B)

    async def player(self, name: str, pid: str) -> tuple[uuid.UUID, str]:
        user_id, username, _ = await self.make_user(name)
        async with self.app.state.sessionmaker() as db:
            db.add(FieldPlayerId(field_id=self.field_id, player_id=pid, user_id=user_id))
            await db.commit()
        return user_id, username

    async def stats(self, user_id: uuid.UUID) -> dict[str, Any]:
        row = (await self.fetch("SELECT * FROM player_stats WHERE user_id = $1", user_id))
        return dict(row[0]) if row else {}

    async def earned(self, user_id: uuid.UUID) -> set[str]:
        return {r["achievement_id"] for r in await self.fetch(
            "SELECT achievement_id FROM player_achievements WHERE user_id = $1", user_id)}

    async def play(self, events: Optional[list[dict[str, Any]]] = None, ended: bool = True) -> str:
        game = await self.make_game()
        await self.events(list(events if events is not None else PLAY) + ([end(99)] if ended else []))
        return game

    async def api(self, name: str, path: str, method: str = "GET", **kw: Any) -> Any:
        return await self.client.request(method, path, headers=await self.auth(name), **kw)


class CountingTests(StatsTestCase):
    async def test_an_ended_game_is_counted_for_the_accounts_that_played_it(self) -> None:
        game = await self.play()
        a, b = await self.stats(self.ua), await self.stats(self.ub)
        self.assertEqual({k: a[k] for k in COUNTERS},
                         {"games_played": 1, "wins": 1, "losses": 0, "draws": 0, "time_played_ms": 0, "respawns": 1,
                          "heals_received": 2, "tags_lost": 0, "tags_recovered": 0, "vip_extractions": 1,
                          "money_collected": 30, "money_deposited": 20, "chrono_passes": 0})
        self.assertEqual((b["games_played"], b["wins"], b["losses"], b["tags_lost"], b["tags_recovered"],
                          b["chrono_passes"]), (1, 0, 1, 1, 1, 1))
        self.assertIsNotNone(a["first_game_at"])
        self.assertEqual(await self.count("player_stats"), 2)  # the id nobody holds counts for no one
        ledger = await self.fetch("SELECT user_id, game FROM player_stat_games")
        self.assertEqual({(r["user_id"], str(r["game"])) for r in ledger}, {(self.ua, game), (self.ub, game)})
        self.assertEqual(await self.earned(self.ua), {"first_game", "first_win", "first_vip"})
        self.assertEqual(await self.earned(self.ub), {"first_game", "first_chrono", "no_respawn"})

    async def test_a_game_that_has_not_ended_counts_for_nobody(self) -> None:
        await self.play(ended=False)
        self.assertEqual((await self.count("player_stats"), await self.count("player_stat_games")), (0, 0))
        await self.events([end(99)], after=13)
        self.assertEqual(await self.count("player_stats"), 2)

    async def test_the_time_played_is_the_games_duration(self) -> None:
        game = await self.make_game(duration_ms=1_800_000)
        await self.events(PLAY + [end(99)])
        self.assertEqual((await self.stats(self.ua))["time_played_ms"], 1_800_000)
        self.assertTrue(game)

    async def test_an_ended_state_from_the_metadata_counts_too(self) -> None:
        await self.make_game()
        await self.events(PLAY)
        self.assertEqual(await self.count("player_stats"), 0)  # still running
        await self.make_game(state="ended", ended_at=1792000900.0)
        self.assertEqual((await self.stats(self.ua))["games_played"], 1)

    async def test_two_games_add_up(self) -> None:
        await self.play()
        await self.make_game(game={"game_id": 7, "game_seed": 7})
        await self.post("events", envelope(game={"game_id": 7, "game_seed": 7}, after_id=0,
                                           events=[checkin(1, A, "red"), end(2)]))
        a = await self.stats(self.ua)
        self.assertEqual((a["games_played"], a["draws"], a["wins"]), (2, 1, 1))


class IdempotenceTests(StatsTestCase):
    async def test_a_resync_changes_nothing(self) -> None:
        await self.play()
        before = (await self.stats(self.ua), await self.stats(self.ub), await self.earned(self.ua))
        for _ in range(3):
            answer = await self.events(PLAY + [end(99)])
            self.assertEqual(answer["inserted"], 0)
        await self.make_game(state="ended")
        await self.make_game(state="ended")
        after = (await self.stats(self.ua), await self.stats(self.ub), await self.earned(self.ua))
        self.assertEqual({k: v for k, v in before[0].items() if k != "updated_at"},
                         {k: v for k, v in after[0].items() if k != "updated_at"})
        self.assertEqual(before[1]["games_played"], after[1]["games_played"])
        self.assertEqual(before[2], after[2])
        self.assertEqual(after[0]["games_played"], 1)

    async def test_a_late_event_changes_the_counters_by_its_difference(self) -> None:
        game = await self.play()
        self.assertEqual((await self.stats(self.ua))["heals_received"], 2)
        await self.events([ev(130, "medic.heal", "red", player=A), ev(131, "kill.confirmed", "red", player=A)], after=99)
        a = await self.stats(self.ua)
        self.assertEqual((a["heals_received"], a["tags_lost"], a["games_played"], a["wins"]), (3, 1, 1, 1))
        row = await self.fetch("SELECT contribution FROM player_stat_games WHERE user_id = $1 AND game = $2::uuid",
                               self.ua, game)
        self.assertEqual(json.loads(row[0]["contribution"])["heals_received"], 3)

    async def test_a_late_checkin_counts_the_player_then(self) -> None:
        await self.play([checkin(1, A, "red"), ev(2, "medic.heal", "red", player=B), adjustment(3, "red", 5)])
        self.assertEqual(await self.stats(self.ub), {})
        await self.events([checkin(104, B, "blue")], after=99)
        b = await self.stats(self.ub)
        self.assertEqual((b["games_played"], b["losses"], b["heals_received"]), (1, 1, 1))

    async def test_a_late_score_change_moves_the_result_by_the_difference(self) -> None:
        await self.play([checkin(1, A, "red"), checkin(2, B, "blue"), adjustment(3, "red", 5)])
        self.assertEqual((await self.stats(self.ua))["wins"], 1)
        await self.events([adjustment(104, "blue", 50)], after=99)  # the totals change: blue now leads
        a, b = await self.stats(self.ua), await self.stats(self.ub)
        self.assertEqual((a["wins"], a["losses"], b["wins"], b["losses"]), (0, 1, 1, 0))

    async def test_concurrent_looking_batches_in_either_order_end_the_same(self) -> None:
        await self.make_game()
        await self.events([end(1)])
        await self.events([{**e, "id": e["id"] + 100, "seq": e["id"] + 100} for e in PLAY], after=1)  # its log after its end
        a = await self.stats(self.ua)
        self.assertEqual((a["games_played"], a["wins"], a["heals_received"]), (1, 1, 2))

    async def test_a_game_rule_achievement_is_withdrawn_by_a_late_respawn(self) -> None:
        await self.play([checkin(1, A, "red"), ev(2, "player.respawn", "red", player=B), adjustment(3, "red", 5)])
        self.assertIn("no_respawn", await self.earned(self.ua))
        await self.events([ev(104, "player.respawn", "red", player=A)], after=99)
        earned = await self.earned(self.ua)
        self.assertNotIn("no_respawn", earned)
        self.assertIn("first_game", earned)  # what the counters earned stays


class SelfReportedNeverCountsTests(StatsTestCase):
    """RFC section 14: an uploaded session full of self-reported hits changes no counter."""

    async def test_entries_a_player_noted_down_change_no_counter_and_earn_nothing(self) -> None:
        await self.play([checkin(1, A, "red")])
        before = await self.stats(self.ua)
        noted = [{"kind": "self", "type": t, "count": 100} for t in ("hit", "kill", "note", "heal", "respawn")]
        # In every shape a hand-noted entry could reach a game's log: events of the app's own types, a "self" flag, and
        # recorded types with a self-reported marker. Only the types the controllers and boxes log are counted.
        shapes = [ev(140 + i, t, "red", player=A, self_reported=True, amount=500)
                  for i, t in enumerate(("hit.noted", "kill.noted", "note.added", "self.hit", "self.kill", "session.entry"))]
        await self.events(shapes, after=99)
        self.assertEqual(await self.stats(self.ua), before)
        self.assertEqual(await self.earned(self.ua), {"first_game"})
        self.assertTrue(noted)

    async def test_an_uploaded_personal_session_changes_no_counter_and_earns_nothing(self) -> None:
        """RFC 0000 increments 10 and 11 together: a real session uploaded through ``POST /me/sessions``, with entries the
        player noted down (and the events the phone saw), matched to the very game that is then counted, moves no counter,
        no ledger row and no achievement, however often the game is counted again."""
        await self.play()
        stats_before, earned_before = await self.stats(self.ua), await self.earned(self.ua)
        ledger_before = await self.fetch("SELECT user_id, game, contribution FROM player_stat_games ORDER BY user_id")
        api_before = (await self.api(self.name_a, "/api/v1/me/stats")).json()
        ach_before = (await self.api(self.name_a, "/api/v1/me/achievements")).json()
        self.assertEqual(earned_before, {"first_game", "first_win", "first_vip"})

        started = datetime.fromtimestamp(META_STARTED, timezone.utc)
        noted = [{"kind": "self", "type": t, "at": 1_792_000_200_000 + i, "data": {"count": 100, "amount": 500}}
                 for i, t in enumerate(("hit", "kill", "note", "healed", "respawned"))]
        seen = [{"kind": "recorded", "type": t, "at": 1_792_000_100_000 + 1000 * i, "game_ms": 1000 * (i + 1), "team": "red", "data": {"player": A, "amount": 500}}
                for i, t in enumerate(("medic.heal", "player.respawn", "vip.extracted", "money.collected"))]
        body = {"local_id": str(uuid.uuid4()), "started_at": started.isoformat(),
                "ended_at": (started + timedelta(minutes=50)).isoformat(), "title": "Diario",
                "game_radio_id": GAME["game_id"], "player_id": A,
                "summary": {"game_name": "Domingo", "team": "red", "totals": {"red": 99, "blue": 0}},
                "entries": noted + seen}
        r = await self.api(self.name_a, "/api/v1/me/sessions", "POST", json=body)
        self.assertEqual(r.status_code, 201, r.text)
        self.assertTrue(r.json()["matched"], r.text)  # the diary is tied to the game the counters came from
        self.assertEqual(await self.count("personal_sessions"), 1)

        # Count the game again in every way it can be: directly, by a re-sync, and by a late event of someone else.
        async with self.app.state.sessionmaker() as db:
            game_id = (await self.fetch("SELECT id FROM games"))[0]["id"]
            await svc.count_game(db, game_id)
            await db.commit()
        await self.events([checkin(1, A, "red")] + PLAY[1:] + [end(99)])
        await self.api(self.name_a, "/api/v1/me/sessions")  # listing re-matches a session

        self.assertEqual(await self.stats(self.ua), stats_before)
        self.assertEqual(await self.earned(self.ua), earned_before)
        self.assertEqual(await self.fetch("SELECT user_id, game, contribution FROM player_stat_games ORDER BY user_id"),
                         ledger_before)
        self.assertEqual((await self.api(self.name_a, "/api/v1/me/stats")).json(), api_before)
        self.assertEqual((await self.api(self.name_a, "/api/v1/me/achievements")).json(), ach_before)
        self.assertEqual(await self.count("player_stats"), 2)

    async def test_the_counting_reaches_no_table_of_self_reported_entries(self) -> None:
        source = inspect.getsource(svc) + inspect.getsource(achievements)
        for word in ("personal_session", "PersonalSession", "entries"):
            self.assertNotIn(word, source)
        self.assertEqual(set(svc.COUNTED) & {"hit", "kill", "note"}, set())
        # The one table the counters are read from is the synced events.
        self.assertIn("GameEvent", source)

    async def test_the_endpoints_take_nothing_from_the_player(self) -> None:
        for method, path in (("POST", "/api/v1/me/stats"), ("PUT", "/api/v1/me/stats"), ("PATCH", "/api/v1/me/stats"),
                             ("POST", "/api/v1/me/achievements"), ("PUT", "/api/v1/me/achievements")):
            with self.subTest(path=path, method=method):
                r = await self.api(self.name_a, path, method, json={"games_played": 99})
                self.assertEqual(r.status_code, 405)
        self.assertEqual(await self.stats(self.ua), {})


class ResetPurgeErasureTests(StatsTestCase):
    async def test_a_reset_zeroes_the_counters_and_a_game_ended_before_it_is_not_counted_again(self) -> None:
        await self.play()
        r = await self.api(self.name_a, "/api/v1/me/stats/reset", "POST")
        self.assertEqual(r.status_code, 200, r.text)
        self.assertEqual({k: r.json()[k] for k in COUNTERS}, {k: 0 for k in COUNTERS})
        self.assertIsNotNone(r.json()["reset_at"])
        self.assertEqual(await self.count("player_stat_games"), 1)  # B's only
        await self.events([ev(140, "medic.heal", "red", player=A)], after=99)  # a late event of the old game
        self.assertEqual((await self.stats(self.ua))["games_played"], 0)
        self.assertEqual((await self.stats(self.ub))["games_played"], 1)  # B did not reset
        self.assertIn("first_win", await self.earned(self.ua))  # achievements stay
        audit = await self.fetch("SELECT details FROM audit_log WHERE action = 'stats_reset'")
        self.assertEqual(len(audit), 1)

    async def test_a_game_that_ends_after_the_reset_is_counted(self) -> None:
        await self.api(self.name_a, "/api/v1/me/stats/reset", "POST")
        await self.fetch("UPDATE player_stats SET reset_at = '2020-01-01' WHERE user_id = $1", self.ua)
        await self.play()
        self.assertEqual((await self.stats(self.ua))["games_played"], 1)

    async def test_the_purge_deletes_the_ledger_with_the_game_and_keeps_the_counters(self) -> None:
        await self.play()
        self.assertEqual(await self.count("player_stat_games"), 2)
        async with self.app.state.sessionmaker() as db:
            await personal_data.purge(db, datetime.now(timezone.utc) + timedelta(days=400))
        self.assertEqual(await self.count("games"), 0)
        self.assertEqual(await self.count("player_stat_games"), 0)
        a = await self.stats(self.ua)
        self.assertEqual((a["games_played"], a["wins"], a["heals_received"]), (1, 1, 2))  # kept beyond the 90 days
        self.assertEqual(await self.earned(self.ua), {"first_game", "first_win", "first_vip"})
        self.assertTrue(await self.fetch("SELECT 1 FROM player_achievements WHERE game IS NULL AND user_id = $1",
                                         self.ua))  # the game is unlinked, the achievement stays

    async def test_erasure_deletes_all_of_it(self) -> None:
        await self.play()
        async with self.app.state.sessionmaker() as db:
            await personal_data.erase(db, self.ua)
            await db.commit()
        for table in ("player_stats", "player_stat_games", "player_achievements"):
            self.assertEqual(len(await self.fetch(f"SELECT 1 FROM {table} WHERE user_id = $1", self.ua)), 0, table)
        self.assertEqual(await self.count("player_stats"), 1)  # B's stays

    async def test_the_account_deletion_through_the_api_removes_the_stats(self) -> None:
        await self.play()
        r = await self.api(self.name_a, "/api/v1/me", "DELETE", json={"password": PASSWORD})
        self.assertEqual(r.status_code, 204, r.text)
        self.assertEqual(len(await self.fetch("SELECT 1 FROM player_stats WHERE user_id = $1", self.ua)), 0)

    async def test_access_and_export(self) -> None:
        await self.play()
        r = await self.api(self.name_a, "/api/v1/me/data")
        data = r.json()
        self.assertEqual(data["player_stats"]["games_played"], 1)
        self.assertEqual(len(data["player_stats"]["per_game"]), 1)
        self.assertEqual({a["achievement_id"] for a in data["player_achievements"]},
                         {"first_game", "first_win", "first_vip"})
        r = await self.api(self.name_a, "/api/v1/me/export")
        with zipfile.ZipFile(io.BytesIO(r.content)) as zf:
            files = {n.removeprefix("export/"): zf.read(n) for n in zf.namelist()}
        self.assertEqual(json.loads(files["stats.json"]), data["player_stats"])
        self.assertEqual(json.loads(files["achievements.json"]), data["player_achievements"])
        self.assertNotIn(str(self.ub).encode(), b"".join(files.values()))  # nothing of B anywhere

    async def test_an_account_that_never_played_has_zeros_and_no_row(self) -> None:
        r = await self.api(self.name_a, "/api/v1/me/stats")
        self.assertEqual(r.status_code, 200)
        self.assertEqual({k: r.json()[k] for k in COUNTERS}, {k: 0 for k in COUNTERS})
        self.assertEqual(r.headers["cache-control"], "no-store")
        self.assertEqual(await self.count("player_stats"), 0)

    async def test_a_merge_adds_the_counters(self) -> None:
        await self.play()
        await self.make_game(game={"game_id": 8, "game_seed": 8})
        await self.post("events", envelope(game={"game_id": 8, "game_seed": 8}, after_id=0,
                                           events=[checkin(1, A, "red"), checkin(2, B, "red"),
                                                   ev(3, "medic.heal", "red", player=B), end(4)]))
        async with self.app.state.sessionmaker() as db:
            await svc.merge(db, self.ua, self.ub)
            await db.commit()
        a = await self.stats(self.ua)
        # Both accounts played both games: each game counts once (A's result stays: game 1 won, game 8 a draw), and B's
        # event counts (the heal) are added.
        self.assertEqual((a["games_played"], a["wins"], a["losses"], a["draws"], a["heals_received"]), (2, 1, 0, 1, 3))
        self.assertEqual(len(await self.fetch("SELECT 1 FROM player_stats WHERE user_id = $1", self.ub)), 0)
        self.assertEqual(await self.count("player_stat_games"), 2)
        self.assertEqual(len(await self.fetch("SELECT 1 FROM player_stat_games WHERE user_id = $1", self.ub)), 0)


class ApiTests(StatsTestCase):
    async def test_the_catalogue_in_four_languages(self) -> None:
        await self.play()
        seen = {}
        for lang in ("pt", "en", "de", "zh-tw", "zh-TW", "fr", None):
            r = await self.api(self.name_a, "/api/v1/me/achievements" + (f"?lang={lang}" if lang else ""))
            self.assertEqual(r.status_code, 200, r.text)
            body = r.json()
            self.assertEqual(len(body["achievements"]), len(achievements.CATALOGUE))
            seen[lang] = {a["id"]: a for a in body["achievements"]}
        self.assertEqual(seen["pt"]["first_game"]["name"], "Primeiro jogo")
        self.assertEqual(seen["en"]["first_game"]["name"], "First game")
        self.assertEqual(seen["de"]["first_game"]["name"], "Erstes Spiel")
        self.assertEqual(seen["zh-tw"]["first_game"]["name"], "第一場遊戲")
        self.assertEqual(seen["zh-TW"]["first_game"]["name"], "第一場遊戲")
        self.assertEqual(seen["fr"]["first_game"]["name"], "First game")
        got = seen["en"]
        self.assertTrue(got["first_game"]["earned"])
        self.assertFalse(got["games_10"]["earned"])
        self.assertEqual(got["games_10"]["progress"], {"stat": "games_played", "have": 1, "need": 10})
        self.assertIsNone(got["no_respawn"]["progress"])

    async def test_every_route_needs_a_login(self) -> None:
        for method, path in (("GET", "/api/v1/me/stats"), ("POST", "/api/v1/me/stats/reset"),
                             ("GET", "/api/v1/me/achievements"), ("GET", f"/api/v1/profiles/{self.ua}/achievements")):
            with self.subTest(path=path):
                self.assertEqual((await self.client.request(method, path)).status_code, 401)

    async def test_shown_achievements_are_for_signed_in_accounts_with_a_call_sign_only(self) -> None:
        await self.play()
        url = f"/api/v1/profiles/{self.ua}/achievements"
        # No call sign: no public presence.
        r = await self.api(self.name_b, url)
        self.assertEqual((r.status_code, r.json()["detail"]), (404, "profile_not_found"))
        own = await self.api(self.name_a, url)
        self.assertEqual({a["id"] for a in own.json()["achievements"]}, {"first_game", "first_win", "first_vip"})
        r = await self.api(self.name_a, "/api/v1/me/profile", "PATCH", json={"call_sign": "Falcão"})
        self.assertEqual(r.status_code, 200, r.text)
        shown = await self.api(self.name_b, url)
        self.assertEqual({a["id"] for a in shown.json()["achievements"]}, {"first_game", "first_win", "first_vip"})
        self.assertTrue(all(a["earned"] and "progress" not in a and "hidden" not in a
                            for a in shown.json()["achievements"]))
        # A hidden one is not shown to others, but still the player's own.
        r = await self.api(self.name_a, "/api/v1/me/profile", "PATCH", json={"hidden_achievements": ["first_vip"]})
        self.assertEqual(r.status_code, 200, r.text)
        shown = await self.api(self.name_b, url)
        self.assertEqual({a["id"] for a in shown.json()["achievements"]}, {"first_game", "first_win"})
        mine = {a["id"]: a for a in (await self.api(self.name_a, "/api/v1/me/achievements")).json()["achievements"]}
        self.assertTrue(mine["first_vip"]["earned"] and mine["first_vip"]["hidden"])
        # Another account's counters are nobody's but its own.
        self.assertNotIn("games_played", shown.text)
        # An account that does not exist or never set a profile.
        r = await self.api(self.name_a, f"/api/v1/profiles/{uuid.uuid4()}/achievements")
        self.assertEqual(r.status_code, 404)
        # Without a signed-in account: refused.
        r = await self.client.get(url)
        self.assertEqual(r.status_code, 401)
        # Clearing the call sign takes the presence away again.
        await self.api(self.name_a, "/api/v1/me/profile", "PATCH", json={"call_sign": None})
        self.assertEqual((await self.api(self.name_b, url)).status_code, 404)

    async def test_the_stats_endpoint_gives_the_counters(self) -> None:
        await self.play()
        r = await self.api(self.name_a, "/api/v1/me/stats")
        body = r.json()
        self.assertEqual((body["games_played"], body["wins"], body["respawns"], body["money_collected"]), (1, 1, 1, 30))
        self.assertEqual(set(body), set(COUNTERS) | {"first_game_at", "last_game_at", "reset_at"})
        self.assertIsNone(body["reset_at"])


if __name__ == "__main__":
    unittest.main()
