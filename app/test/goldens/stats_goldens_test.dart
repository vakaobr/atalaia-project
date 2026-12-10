// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

// The player's stats and achievements on a site server (lib/site/
// stats_screen.dart, RFC 0000 increment 11) in every language on a 360-wide
// phone: the counters after three games, a new account with nothing counted,
// and the achievements with one earned, one in progress and one hidden.
//
// No clock is read by the screens (every date is a string the fake site
// server sends, at noon UTC so the phone's zone cannot move the day), and the
// harness is not given one: nothing here depends on today.

@Tags(['golden'])
library;

import 'package:atalaia_app/l10n/strings.dart';
import 'package:atalaia_app/site/site_client.dart' show SiteSession;
import 'package:atalaia_app/site/site_link.dart';
import 'package:atalaia_app/site/stats_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/fake_site.dart';

final link = SiteGameLink(Uri.parse('https://campo.example.pt'), 'campo-norte');

Future<void> snap(WidgetTester tester, String name, AppLanguage lang) =>
    expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('images/stats/${name}_${lang.code}.png'),
    );

void main() {
  for (final lang in AppLanguage.values) {
    Future<void> open(
      WidgetTester tester,
      FakeSite site,
      Widget Function(SiteSession session) screen,
    ) async {
      tester.view.physicalSize = const Size(360, 1500);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final h = harness(language: lang, siteHttp: site.http);
      final session = h.services.sites.of(link.site);
      await session.login(site.username, site.password);
      await tester.pumpWidget(h.app(home: screen(session)));
      await tester.pumpAndSettle();
    }

    FakeSite played() => FakeSite()
      ..statsCounters.addAll({
        'games_played': 12,
        'wins': 7,
        'losses': 4,
        'draws': 1,
        'time_played_ms': 31500000,
        'respawns': 9,
        'heals_received': 5,
        'tags_lost': 3,
        'tags_recovered': 2,
        'vip_extractions': 1,
        'money_collected': 140,
        'money_deposited': 120,
        'chrono_passes': 4,
      })
      ..statsFirstGameAt = '2026-09-06T12:00:00+00:00'
      ..statsLastGameAt = '2026-12-06T12:00:00+00:00'
      ..achievementsEarned.addAll({
        'first_game': '2026-09-06T12:00:00+00:00',
        'games_10': '2026-11-22T12:00:00+00:00',
        'no_respawn': '2026-12-06T12:00:00+00:00',
      })
      ..profileHidden.add('no_respawn');

    testWidgets('the stats after twelve games (${lang.code})', (tester) async {
      await open(tester, played(), (s) => PlayerStatsScreen(session: s));
      await snap(tester, 'stats', lang);
    });

    testWidgets('a new account has nothing counted (${lang.code})', (
      tester,
    ) async {
      await open(tester, FakeSite(), (s) => PlayerStatsScreen(session: s));
      await snap(tester, 'stats_new', lang);
    });

    testWidgets('the achievements (${lang.code})', (tester) async {
      await open(tester, played(), (s) => PlayerAchievementsScreen(session: s));
      await snap(tester, 'achievements', lang);
    });
  }
}
