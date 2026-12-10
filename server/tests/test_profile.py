# SPDX-FileCopyrightText: 2026 The Atalaia contributors
# SPDX-License-Identifier: AGPL-3.0-or-later
"""The player's profile on the site server (increment 9 of RFC 0000; decisions PRF-3 to PRF-5, PRO-*): call sign
rules and uniqueness, the switches, the photo and its checks, who may see it, staff clearing a call sign, and the
personal-data plumbing (access, export, erasure, the account merge). Hosted isolation: ``test_tenants``.

    python3 tools/docker_server.py test tests.test_profile
"""

from __future__ import annotations

import io
import json
import unittest
import uuid
import zipfile
from pathlib import Path

from atalaia_server import personal_data
from atalaia_server.services import profile as svc

from .base import PASSWORD, AppTestCase
from .pngs import png


VECTORS = json.loads((Path(__file__).resolve().parents[2] / "protocol" / "vectors" / "call_sign.json")
                     .read_text(encoding="utf-8"))


class CallSignRuleTests(unittest.TestCase):
    def test_the_shared_vectors(self) -> None:
        for text in VECTORS["valid"]:
            with self.subTest(valid=text):
                svc.check_call_sign(text)
        for text in VECTORS["invalid"]:
            with self.subTest(invalid=text):
                with self.assertRaises(svc.ProfileError):
                    svc.check_call_sign(text)
        for a, b in VECTORS["same_key"]:
            self.assertEqual(svc.key_of(a), svc.key_of(b), (a, b))
        for a, b in VECTORS["different_key"]:
            self.assertNotEqual(svc.key_of(a), svc.key_of(b), (a, b))

    def test_accepted_call_signs(self) -> None:
        for text in ("Ana", "Zé-Tó", "Lobo_01", "A.B", "Dr Who", "Ñandú", "李小龍", "Сергей", "ab", "x" * 24,
                     "Ｆｕｌｌ"):
            with self.subTest(text=text):
                call_sign, key = svc.check_call_sign(text)
                self.assertEqual(call_sign, svc.normalise(text))
                self.assertTrue(key)

    def test_refused_call_signs(self) -> None:
        for text in ("", "a", "x" * 25, " Ana", "Ana ", "Ana  Dois", "Ana!", "Ana@home", "😀😀", "a\tb", "Ana\n",
                     "́ab", "ab​", "<b>", "a/b"):
            with self.subTest(text=text):
                with self.assertRaises(svc.ProfileError) as caught:
                    svc.check_call_sign(text)
                self.assertEqual((caught.exception.status, caught.exception.code), (422, "bad_call_sign"))

    def test_the_key_ignores_case_and_width_and_composition(self) -> None:
        keys = {svc.check_call_sign(t)[1] for t in ("Ana", "ANA", "ana", "Ａｎａ", "aNa")}
        self.assertEqual(len(keys), 1)
        self.assertEqual(svc.key_of("Straße"), svc.key_of("STRASSE"))  # case folding, not lower()
        self.assertEqual(svc.key_of("José"), svc.key_of("José"))  # composed or not
        self.assertEqual(svc.key_of("İ"), svc.key_of("i̇"))
        self.assertNotEqual(svc.key_of("Ana"), svc.key_of("Anna"))
        self.assertNotEqual(svc.key_of("a b"), svc.key_of("a-b"))

    def test_the_length_counts_after_normalisation(self) -> None:
        svc.check_call_sign("é" * 24)  # 24 letters once composed
        with self.assertRaises(svc.ProfileError):
            svc.check_call_sign("Ａ" * 25)

    def test_hidden_achievements(self) -> None:
        self.assertEqual(svc.check_hidden(["a", "b", "a"]), ["a", "b"])
        for bad in ([""], ["x" * 65], ["a\x00"], [str(i) for i in range(201)]):
            with self.assertRaises(svc.ProfileError):
                svc.check_hidden(bad)


class ProfileTestCase(AppTestCase):
    async def player(self, name: str) -> dict[str, str]:
        await self.make_user(name)
        return await self.auth(name)

    async def patch(self, who: dict[str, str], **body: object):
        return await self.client.patch("/api/v1/me/profile", headers=who, json=body)

    async def photo(self, who: dict[str, str], data: bytes, content_type: str = "image/png", ack: bool = True):
        return await self.client.put("/api/v1/me/profile/photo", params={"acknowledged": "true"} if ack else {},
                                     headers={**who, "Content-Type": content_type}, content=data)


class ProfileApiTests(ProfileTestCase):
    async def test_a_new_account_has_the_defaults(self) -> None:
        who = await self.player("rita")
        r = await self.client.get("/api/v1/me/profile", headers=who)
        self.assertEqual(r.status_code, 200, r.text)
        self.assertEqual(r.headers["cache-control"], "no-store")
        self.assertEqual(r.json(), {
            "user_id": str((await self.fetch("SELECT id FROM users"))[0][0]), "call_sign": None, "call_sign_cleared_at": None, "kudos_receive": True, "kudos_give": True,
            "leaderboard_opt_in": False, "hidden_achievements": [], "photo": None, "created_at": None,
            "updated_at": None})
        self.assertEqual((await self.fetch("SELECT count(*) FROM player_profiles"))[0][0], 0)  # reading makes no row

    async def test_every_route_needs_a_login(self) -> None:
        uid = uuid.uuid4()
        for method, path in (("GET", "/api/v1/me/profile"), ("PATCH", "/api/v1/me/profile"),
                             ("PUT", "/api/v1/me/profile/photo"), ("DELETE", "/api/v1/me/profile/photo"),
                             ("GET", f"/api/v1/profiles/{uid}/photo"),
                             ("DELETE", f"/api/v1/fields/{uid}/profiles/{uid}/call-sign")):
            with self.subTest(route=f"{method} {path}"):
                r = await self.client.request(method, path)
                self.assertEqual(r.status_code, 401)

    async def test_set_change_and_clear_a_call_sign(self) -> None:
        who = await self.player("rita")
        r = await self.patch(who, call_sign="  Lobo Solitário"[2:])
        self.assertEqual(r.status_code, 200, r.text)
        self.assertEqual(r.json()["call_sign"], "Lobo Solitário")
        self.assertIsNotNone(r.json()["updated_at"])
        r = await self.patch(who, call_sign="Ｒｉｔａ")  # stored after NFKC
        self.assertEqual(r.json()["call_sign"], "Rita")
        r = await self.patch(who, call_sign=None)
        self.assertEqual((r.status_code, r.json()["call_sign"]), (200, None))
        row = (await self.fetch("SELECT call_sign, call_sign_key FROM player_profiles"))[0]
        self.assertEqual((row[0], row[1]), (None, None))

    async def test_a_call_sign_is_unique_ignoring_case_width_and_composition(self) -> None:
        a, b = await self.player("ana"), await self.player("bruno")
        self.assertEqual((await self.patch(a, call_sign="Zé")).status_code, 200)
        for text in ("zé", "ZÉ", "Zé", "Ｚé"):
            with self.subTest(text=text):
                r = await self.patch(b, call_sign=text)
                self.assertEqual((r.status_code, r.json()["detail"]), (409, "call_sign_taken"))
        self.assertEqual((await self.patch(b, call_sign="Zéca")).status_code, 200)
        self.assertEqual((await self.patch(a, call_sign="ZÉ")).status_code, 200)  # its own, other case: fine
        # Nothing of the refused request stuck.
        self.assertEqual((await self.client.get("/api/v1/me/profile", headers=b)).json()["call_sign"], "Zéca")

    async def test_a_released_call_sign_can_be_taken(self) -> None:
        a, b = await self.player("ana"), await self.player("bruno")
        await self.patch(a, call_sign="Falcão")
        await self.patch(a, call_sign="Águia")
        self.assertEqual((await self.patch(b, call_sign="falcão")).status_code, 200)

    async def test_bad_call_signs_and_bodies(self) -> None:
        who = await self.player("rita")
        for text in ("a", "x" * 25, " lead", "trail ", "two  spaces", "bad!", "😀😀"):
            with self.subTest(text=text):
                r = await self.patch(who, call_sign=text)
                self.assertEqual((r.status_code, r.json()["detail"]), (422, "bad_call_sign"))
        self.assertEqual((await self.patch(who)).status_code, 422)                       # nothing to change
        self.assertEqual((await self.patch(who, nope=1)).status_code, 422)               # unknown field
        self.assertEqual((await self.patch(who, kudos_give=None)).status_code, 422)      # not nullable
        self.assertEqual((await self.patch(who, hidden_achievements=["x" * 65])).status_code, 422)
        self.assertEqual((await self.fetch("SELECT count(*) FROM player_profiles"))[0][0], 0)  # nothing was kept

    async def test_the_switches_and_the_leaderboard_needs_a_call_sign(self) -> None:
        who = await self.player("rita")
        r = await self.patch(who, leaderboard_opt_in=True)
        self.assertEqual((r.status_code, r.json()["detail"]), (422, "call_sign_required"))
        r = await self.patch(who, call_sign="Rita", leaderboard_opt_in=True, kudos_give=False, kudos_receive=False,
                             hidden_achievements=["first_game", "first_game", "medic"])
        self.assertEqual(r.status_code, 200, r.text)
        body = r.json()
        self.assertEqual((body["leaderboard_opt_in"], body["kudos_give"], body["kudos_receive"],
                          body["hidden_achievements"]), (True, False, False, ["first_game", "medic"]))
        r = await self.patch(who, call_sign=None)  # no call sign, no public presence: off with it
        self.assertEqual((r.json()["leaderboard_opt_in"], r.json()["kudos_give"]), (False, False))

    async def test_the_audit_log_never_holds_a_call_sign(self) -> None:
        who = await self.player("rita")
        await self.patch(who, call_sign="Segredo")
        rows = await self.fetch("SELECT details FROM audit_log WHERE action = 'profile_updated'")
        self.assertEqual([json.loads(r["details"]) for r in rows], [{"changed": ["call_sign"]}])
        self.assertNotIn("Segredo", json.dumps([dict(r) for r in await self.fetch("SELECT details FROM audit_log")],
                                               default=str))


class PhotoTests(ProfileTestCase):
    async def test_upload_replace_and_remove(self) -> None:
        who = await self.player("rita")
        data = png(128, 160)
        r = await self.photo(who, data)
        self.assertEqual(r.status_code, 200, r.text)
        self.assertEqual({k: r.json()[k] for k in ("content_type", "width", "height")},
                         {"content_type": "image/png", "width": 128, "height": 160})
        profile = (await self.client.get("/api/v1/me/profile", headers=who)).json()
        self.assertEqual(profile["photo"]["width"], 128)
        r = await self.client.get(f"/api/v1/profiles/{(await self.fetch('SELECT id FROM users'))[0][0]}/photo",
                                  headers=who)  # own photo, even with no call sign
        self.assertEqual((r.status_code, r.headers["content-type"], r.headers["cache-control"]),
                         (200, "image/png", "no-store"))
        self.assertEqual(r.headers["x-content-type-options"], "nosniff")
        self.assertEqual(r.content, data)
        self.assertEqual((await self.photo(who, png(96, 96, (1, 2, 3)))).status_code, 200)  # replaces
        self.assertEqual((await self.fetch("SELECT count(*), min(width) FROM profile_photos"))[0][:], (1, 96))
        r = await self.client.delete("/api/v1/me/profile/photo", headers=who)
        self.assertEqual(r.status_code, 204)
        self.assertEqual((await self.client.get("/api/v1/me/profile", headers=who)).json()["photo"], None)
        self.assertEqual((await self.client.delete("/api/v1/me/profile/photo", headers=who)).status_code, 204)

    async def test_the_image_checks(self) -> None:
        who = await self.player("rita")
        ok = png(100, 100)
        cases = {
            "no acknowledgement": (self.photo(who, ok, ack=False), 400),
            "svg": (self.photo(who, b"<svg xmlns='http://www.w3.org/2000/svg'/>", "image/svg+xml"), 415),
            "not an image": (self.photo(who, b"hello" * 40), 415),
            "declared jpeg, is png": (self.photo(who, ok, "image/jpeg"), 415),
            "empty": (self.photo(who, b""), 422),
            "too small": (self.photo(who, png(32, 32)), 422),
            "too large a side": (self.photo(who, png(2100, 64 + 1)), 422),
            "too elongated": (self.photo(who, png(300, 100)), 422),
            "damaged": (self.photo(who, ok[:40] + b"\x00" * 20), 422),
            "over a megabyte": (self.photo(who, ok + b"\x00" * (1024 * 1024)), 413),
        }
        for name, (call, status) in cases.items():
            with self.subTest(case=name):
                self.assertEqual((await call).status_code, status)
        self.assertEqual((await self.fetch("SELECT count(*) FROM profile_photos"))[0][0], 0)

    async def test_metadata_is_stripped(self) -> None:
        who = await self.player("rita")
        r = await self.photo(who, png(100, 100, text=b"GPS 38.7,-9.1 Rita Silva"))
        self.assertEqual(r.status_code, 200, r.text)
        stored = bytes((await self.fetch("SELECT data FROM profile_photos"))[0][0])
        self.assertNotIn(b"tEXt", stored)
        self.assertNotIn(b"Rita Silva", stored)
        self.assertTrue(stored.startswith(b"\x89PNG"))

    async def test_who_sees_a_photo(self) -> None:
        a, b = await self.player("ana"), await self.player("bruno")
        ana = (await self.fetch("SELECT id FROM users WHERE username = 'ana'"))[0][0]
        url = f"/api/v1/profiles/{ana}/photo"
        await self.photo(a, png(100, 100))
        self.assertEqual((await self.client.get(url)).status_code, 401)                 # not signed in
        self.assertEqual((await self.client.get(url, headers=b)).status_code, 404)      # no call sign: no presence
        await self.patch(a, call_sign="Ana")
        r = await self.client.get(url, headers=b)                                       # another player, signed in
        self.assertEqual((r.status_code, r.headers["content-type"]), (200, "image/png"))
        await self.patch(a, call_sign=None)
        self.assertEqual((await self.client.get(url, headers=b)).status_code, 404)
        self.assertEqual((await self.client.get(f"/api/v1/profiles/{uuid.uuid4()}/photo", headers=b)).status_code, 404)
        self.assertEqual((await self.client.get(url, headers=a)).status_code, 200)      # one's own, always

    async def test_the_public_pages_show_no_call_sign_or_photo_route(self) -> None:
        """Nothing public lists profiles: the photo route needs a login and there is no unauthenticated profile route."""
        spec = (await self.client.get("/api/v1/openapi.json")).json()["paths"]
        self.assertTrue(all("profile" not in p or p.startswith(("/api/v1/me/", "/api/v1/profiles/", "/api/v1/fields/"))
                            for p in spec))
        self.assertNotIn("get", spec.get("/api/v1/profiles/{user_id}", {}))


class StaffClearingTests(ProfileTestCase):
    async def test_the_field_admin_clears_a_call_sign_and_the_player_is_told(self) -> None:
        field = (await self.fetch("INSERT INTO fields (name, slug) VALUES ('Campo', 'campo') RETURNING id"))[0][0]
        admin_id, admin_name, secret = await self.make_user("chefe", with_totp=True)
        await self.fetch("INSERT INTO user_field_roles (user_id, field_id, role_id) VALUES ($1, $2, 7)", admin_id, field)
        admin = await self.auth(admin_name, secret=secret)
        p = await self.player("rita")
        rita = (await self.fetch("SELECT id FROM users WHERE username = 'rita'"))[0][0]
        await self.patch(p, call_sign="Ofensivo", leaderboard_opt_in=True)
        path = f"/api/v1/fields/{field}/profiles/{rita}/call-sign"
        self.assertEqual((await self.client.delete(path, headers=p)).status_code, 403)  # a player may not
        r = await self.client.delete(path, headers=admin)
        self.assertEqual(r.status_code, 204, r.text)
        profile = (await self.client.get("/api/v1/me/profile", headers=p)).json()
        self.assertEqual((profile["call_sign"], profile["leaderboard_opt_in"]), (None, False))
        self.assertIsNotNone(profile["call_sign_cleared_at"])  # the account page says so
        self.assertEqual((await self.client.delete(path, headers=admin)).status_code, 404)  # nothing left to clear
        entries = await self.fetch("SELECT user_id, resource_id FROM audit_log WHERE action = 'call_sign_cleared'")
        self.assertEqual([(e[0], e[1]) for e in entries], [(admin_id, rita)])
        # The name is free again, and choosing a new one ends the notice.
        other = await self.player("bruno")
        self.assertEqual((await self.patch(other, call_sign="Ofensivo")).status_code, 200)
        r = await self.patch(p, call_sign="Rita")
        self.assertIsNone(r.json()["call_sign_cleared_at"])
        self.assertEqual((await self.client.delete(f"/api/v1/fields/{field}/profiles/{uuid.uuid4()}/call-sign",
                                                   headers=admin)).status_code, 404)


class ProfilePersonalDataTests(ProfileTestCase):
    async def test_access_export_and_erasure(self) -> None:
        who = await self.player("rita")
        other = await self.player("bruno")
        await self.patch(who, call_sign="Rita", leaderboard_opt_in=True, hidden_achievements=["x"])
        await self.photo(who, png(100, 100))
        await self.patch(other, call_sign="Bruno")
        await self.photo(other, png(70, 70))
        data = (await self.client.get("/api/v1/me/data", headers=who)).json()
        profile = data["player_profile"]
        self.assertEqual((profile["call_sign"], profile["leaderboard_opt_in"], profile["hidden_achievements"]),
                         ("Rita", True, ["x"]))
        self.assertEqual(profile["photo"]["width"], 100)
        self.assertNotIn("Bruno", json.dumps(data))
        self.assertNotIn("data", profile["photo"])  # the image is in the ZIP, not in the JSON
        r = await self.client.get("/api/v1/me/export", headers=who)
        with zipfile.ZipFile(io.BytesIO(r.content)) as zf:
            files = {n: zf.read(n) for n in zf.namelist()}
        self.assertEqual(json.loads(files["export/player_profile.json"]), profile)
        self.assertTrue(files["export/player_profile_photo.png"].startswith(b"\x89PNG"))
        self.assertEqual(files["export/player_profile_photo.png"],
                         bytes((await self.fetch("SELECT data FROM profile_photos p JOIN users u ON u.id = p.user_id "
                                                 "WHERE u.username = 'rita'"))[0][0]))
        self.assertIn(b"player_profile.json", files["export/README.txt"])
        self.assertNotIn(b"Bruno", b"".join(files.values()))
        # Without a photo, no image file.
        await self.client.delete("/api/v1/me/profile/photo", headers=who)
        r = await self.client.get("/api/v1/me/export", headers=who)
        with zipfile.ZipFile(io.BytesIO(r.content)) as zf:
            self.assertFalse([n for n in zf.namelist() if "photo" in n])
        # Erasure deletes the profile and the photo, frees the call sign, leaves the other account's.
        await self.photo(who, png(100, 100))
        r = await self.client.request("DELETE", "/api/v1/me", headers=who, json={"password": PASSWORD})
        self.assertEqual(r.status_code, 204, r.text)
        rows = await self.fetch("SELECT u.username FROM player_profiles p JOIN users u ON u.id = p.user_id")
        self.assertEqual([r[0] for r in rows], ["bruno"])
        self.assertEqual((await self.fetch("SELECT count(*) FROM profile_photos"))[0][0], 1)
        third = await self.player("carla")
        self.assertEqual((await self.patch(third, call_sign="rita")).status_code, 200)

    async def test_the_profile_is_a_table_the_erasure_and_the_purge_know(self) -> None:
        """The anonymised account's row can go once nothing refers to it: the profile rows must not hold it up."""
        who = await self.player("rita")
        await self.patch(who, call_sign="Rita")
        await self.photo(who, png(100, 100))
        uid = (await self.fetch("SELECT id FROM users"))[0][0]
        async with self.app.state.sessionmaker() as db:
            await personal_data.erase(db, uid)
            await db.commit()
        for table in ("player_profiles", "profile_photos"):
            self.assertEqual((await self.fetch(f"SELECT count(*) FROM {table}"))[0][0], 0)

    async def test_merging_two_accounts_keeps_one_profile(self) -> None:
        from atalaia_server.api import account_merge  # noqa: PLC0415
        a, b = await self.player("ana"), await self.player("bruno")
        await self.patch(a, call_sign="Ana")
        await self.patch(b, call_sign="Bruno")
        await self.photo(b, png(100, 100))
        ids = {r[0]: r[1] for r in await self.fetch("SELECT username, id FROM users")}
        async with self.app.state.sessionmaker() as db:
            from atalaia_server.models import User  # noqa: PLC0415
            ua, ub = await db.get(User, ids["ana"]), await db.get(User, ids["bruno"])
            await account_merge.merge_into(db, ua, ub)
            await db.commit()
        rows = await self.fetch("SELECT user_id, call_sign FROM player_profiles")
        self.assertEqual([(r[0], r[1]) for r in rows], [(ids["ana"], "Ana")])  # A's stays, B's goes with its photo
        self.assertEqual((await self.fetch("SELECT count(*) FROM profile_photos"))[0][0], 0)
        # A with no profile gets B's.
        c = await self.player("carla")
        await self.patch(c, call_sign="Carla")
        await self.photo(c, png(100, 100))
        d_id, _, _ = await self.make_user("dina")
        ids = {r[0]: r[1] for r in await self.fetch("SELECT username, id FROM users")}
        async with self.app.state.sessionmaker() as db:
            ud, uc = await db.get(User, d_id), await db.get(User, ids["carla"])
            await account_merge.merge_into(db, ud, uc)
            await db.commit()
        rows = await self.fetch("SELECT call_sign FROM player_profiles WHERE user_id = $1", d_id)
        self.assertEqual([r[0] for r in rows], ["Carla"])
        self.assertEqual((await self.fetch("SELECT count(*) FROM profile_photos WHERE user_id = $1", d_id))[0][0], 1)


if __name__ == "__main__":
    unittest.main()
