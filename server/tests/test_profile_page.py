# SPDX-FileCopyrightText: 2026 The Atalaia contributors
# SPDX-License-Identifier: AGPL-3.0-or-later
"""The player's profile page (RFC 0000 increment 9): ``/staff/account/profile``, in four languages, holding no data,
linked from the account page, calling only routes the application has and with words for every refusal.

    python3 tools/docker_server.py test tests.test_profile_page
"""

from __future__ import annotations

import re

from atalaia_server.web import i18n, staff_pages
from atalaia_server.web.staff_i18n import STRINGS

from .base import AppTestCase

SCRIPT = (staff_pages.STATIC / "profile.js").read_text(encoding="utf-8")
CALL = re.compile(r"""api\(\s*'(GET|POST|PATCH|DELETE|PUT)',\s*[`']([^`']+)[`']""")


def called() -> list[tuple[str, str]]:
    return [(m, re.sub(r"\$\{[^}]*\}", "x", p).split("?")[0]) for m, p in CALL.findall(SCRIPT)]


class ProfilePageTests(AppTestCase):
    async def test_the_page_is_in_every_language_and_holds_no_data(self) -> None:
        self.assertIn("profile", staff_pages.page_names())
        self.assertIn("profile.js", staff_pages.FILES)
        for lang in i18n.LANGUAGES:
            with self.subTest(lang=lang):
                r = await self.client.get("/staff/account/profile", params={"lang": lang})
                self.assertEqual(r.status_code, 200)
                self.assertIn(f"<h1>{STRINGS[lang]['prof_title']}</h1>", r.text)
                self.assertEqual((r.headers["cache-control"], r.headers["x-robots-tag"]), ("no-store", "noindex"))
                self.assertIn(f'href="/staff/account?lang={lang}"', r.text)  # the way back keeps the language
                self.assertIn('data-page="profile"', r.text)
                for field in ("cs-input", "photo-file", "photo-ack", "sw-receive", "sw-give", "sw-board"):
                    self.assertIn(f'id="{field}"', r.text)

    async def test_the_account_page_links_to_it(self) -> None:
        for lang in i18n.LANGUAGES:
            with self.subTest(lang=lang):
                r = await self.client.get("/staff/account", params={"lang": lang})
                self.assertIn(f'<p id="profile-link"><a href="/staff/account/profile?lang={lang}">'
                              f'{STRINGS[lang]["prof_link"]}</a>', r.text)
        self.assertIn('<a href="/staff/account/profile">', (await self.client.get("/staff/account")).text)

    async def test_every_api_path_the_script_calls_exists(self) -> None:
        spec = (await self.client.get("/api/v1/openapi.json")).json()["paths"]
        calls = called()
        for method, path in calls:
            with self.subTest(call=f"{method} {path}"):
                found = [p for p, ops in spec.items() if method.lower() in ops
                         and re.fullmatch(re.sub(r"\\\{[^}]*\\\}", "[^/]+", re.escape(p)), path)]
                self.assertTrue(found, f"{method} {path} is no route of the application")
        have = {f"{m} {p}" for m, p in calls}
        for wanted in ("GET /api/v1/me/profile", "PATCH /api/v1/me/profile", "PUT /api/v1/me/profile/photo",
                       "DELETE /api/v1/me/profile/photo", "GET /api/v1/profiles/x/photo"):
            self.assertIn(wanted, have)
        # The bodies' names are the API's (a typo would be a 422 only a browser run finds).
        for name in ("call_sign", "kudos_receive", "kudos_give", "leaderboard_opt_in"):
            self.assertIn(name, SCRIPT)
        self.assertIn("?acknowledged=", SCRIPT)

    async def test_every_refusal_has_words_in_every_language(self) -> None:
        api = (staff_pages.HERE.parent / "api" / "profile.py").read_text(encoding="utf-8")
        service = (staff_pages.HERE.parent / "services" / "profile.py").read_text(encoding="utf-8")
        codes = set(re.findall(r'HTTPException\(\d{3}, "([a-z_]+)"', api)) | set(
            re.findall(r'ProfileError\(\d{3}, "([a-z_]+)"', service))
        codes -= {"user_not_found", "call_sign_not_found"}  # the staff endpoint: no page
        self.assertTrue({"call_sign_taken", "bad_call_sign", "call_sign_required", "photo_notice_required",
                         "nothing_to_change"} <= codes, codes)
        for lang, strings in STRINGS.items():
            for code in sorted(codes):
                self.assertIn(f"e_{code}", strings, (lang, code))
