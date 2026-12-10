# SPDX-FileCopyrightText: 2026 The Atalaia contributors
# SPDX-License-Identifier: AGPL-3.0-or-later
"""The field's event leaderboard page (RFC 0000 increment 12): ``/staff/fields/<field>/leaderboards``, in four languages,
holding no data, linked in the field's navigation for the admin and the gm, calling only routes the application has,
with words for every metric and for every refusal the leaderboard API can give.

    python3 tools/docker_server.py test tests.test_leaderboards_page
"""

from __future__ import annotations

import re
from pathlib import Path

from atalaia_server.services import leaderboards as svc
from atalaia_server.web import i18n, staff_pages
from atalaia_server.web.staff_i18n import STRINGS

from .base import AppTestCase

FIELD = "0192f3a4-5b6c-7d8e-9f01-23456789abcd"
SCRIPT = (staff_pages.STATIC / "leaderboards.js").read_text(encoding="utf-8")
API = Path(staff_pages.__file__).resolve().parents[1] / "api"


class LeaderboardPageTests(AppTestCase):
    async def test_the_page_is_in_every_language_and_holds_no_data(self) -> None:
        self.assertIn("leaderboards", staff_pages.page_names())
        self.assertIn("leaderboards.js", staff_pages.FILES)
        for lang in i18n.LANGUAGES:
            with self.subTest(lang=lang):
                r = await self.client.get(f"/staff/fields/{FIELD}/leaderboards", params={"lang": lang})
                self.assertEqual(r.status_code, 200)
                self.assertIn(f"<h1>{STRINGS[lang]['lb_title']}</h1>", r.text)
                self.assertEqual((r.headers["cache-control"], r.headers["x-robots-tag"]), ("no-store", "noindex"))
                self.assertIn('data-page="leaderboards"', r.text)
                self.assertIn('data-section="leaderboards"', r.text)
                self.assertIn(f'href="/staff/fields/{FIELD}/leaderboards?lang={lang}"', r.text)  # in the navigation
                for field in ("lb-form", "lb-name-input", "lb-metric-list", "boards", "lb-rows", "lb-sw-form"):
                    self.assertIn(f'id="{field}"', r.text)
                self.assertIn('maxlength="80"', r.text)
                self.assertNotIn("$lb_", r.text)  # every placeholder was filled

    async def test_a_bad_field_id_is_a_404(self) -> None:
        self.assertEqual((await self.client.get("/staff/fields/not-an-id/leaderboards")).status_code, 404)

    async def test_every_api_path_the_script_calls_exists(self) -> None:
        spec = self.app.openapi()["paths"]
        found = set()
        for method, path in re.findall(r"api\('(GET|POST|PUT|PATCH|DELETE)',\s*[`']([^`']+)[`']", SCRIPT):
            found.add((method, path))
        for method, path in re.findall(r"api\('(GET|POST|PUT|PATCH|DELETE)',\s*fieldApi\([`']([^`']*)[`']\)", SCRIPT):
            found.add((method, f"/api/v1/fields/x1{path}"))
        self.assertGreaterEqual(len(found), 7)
        for method, path in sorted(found):
            concrete = re.sub(r"\$\{[^}]*\}", "x1", path).split("?")[0]
            matched = [p for p, ops in spec.items() if method.lower() in ops
                       and re.fullmatch(re.sub(r"\{[^}]+\}", "[^/]+", p), concrete)]
            self.assertTrue(matched, f"{method} {path}")

    async def test_every_metric_has_a_name_in_every_language_and_the_script_lists_the_servers_metrics(self) -> None:
        listed = re.search(r"const METRICS = \[(.*?)\];", SCRIPT, re.S)
        assert listed is not None
        self.assertEqual(tuple(re.findall(r"'([a-z_]+)'", listed.group(1))), svc.METRICS)
        self.assertEqual(int(re.search(r"MAX_METRICS = (\d+)", SCRIPT).group(1)), svc.MAX_METRICS)  # type: ignore[union-attr]
        for lang, strings in STRINGS.items():
            for metric in svc.METRICS:
                self.assertIn(f"lb_metric_{metric}", strings, (lang, metric))

    async def test_every_refusal_of_the_leaderboard_api_has_words_in_every_language(self) -> None:
        codes: set[str] = set()
        for module in ("leaderboards",):
            codes |= set(re.findall(r'HTTPException\(\d+, "([a-z_]+)"', (API / f"{module}.py").read_text(encoding="utf-8")))
        service = (API.parent / "services" / "leaderboards.py").read_text(encoding="utf-8")
        codes |= set(re.findall(r'BoardError\(\d+, "([a-z_]+)"', service))
        codes |= {"role_required", "field_not_found", "http_422"}
        self.assertGreaterEqual(len(codes), 10)
        for lang, strings in STRINGS.items():
            missing = sorted(c for c in codes if f"e_{c}" not in strings and c != "role_required")
            self.assertEqual(missing, [], lang)

    async def test_the_page_names_no_self_reported_metric_and_no_photo(self) -> None:
        for word in ("photo", "self", "hit"):
            self.assertNotIn(word, " ".join(svc.METRICS))
        self.assertNotIn("/photo", SCRIPT)
