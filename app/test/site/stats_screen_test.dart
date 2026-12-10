// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

// The player's stats and achievements on a site server (lib/site/
// stats_screen.dart, RFC 0000 increment 11) against a fake site server
// (test/support/fake_site.dart): reached from the profile screen; the counters
// as the server counted them, the note that nothing noted down on the phone is
// counted, the reset after a confirmation, the achievements in the app's
// language with their progress, hiding one on the profile, and that the
// screens only ever ask the stats and profile endpoints of the site. No clock
// is read: every date is a string the fake server sends.

import 'package:atalaia_app/l10n/strings.dart';
import 'package:atalaia_app/l10n/strings_de.dart';
import 'package:atalaia_app/l10n/strings_en.dart';
import 'package:atalaia_app/l10n/strings_pt.dart';
import 'package:atalaia_app/l10n/strings_zh_tw.dart';
import 'package:atalaia_app/site/profile_screen.dart';
import 'package:atalaia_app/site/site_client.dart' show SiteSession;
import 'package:atalaia_app/site/site_link.dart';
import 'package:atalaia_app/site/stats_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/fake_site.dart';
import 'site_screens_test.dart' show tapKey;

final link = SiteGameLink(Uri.parse('https://campo.example.pt'), 'campo-norte');

void played(FakeSite s) {
  s.statsCounters.addAll({
    'games_played': 3,
    'wins': 2,
    'losses': 1,
    'time_played_ms': 5400000,
    'heals_received': 4,
    'money_deposited': 120,
  });
  s.statsFirstGameAt = '2026-11-01T12:00:00+00:00';
  s.statsLastGameAt = '2026-12-06T12:00:00+00:00';
  s.achievementsEarned['first_game'] = '2026-11-01T12:00:00+00:00';
}

Future<FakeSite> open(
  WidgetTester tester,
  Widget Function(SiteSession) screen, {
  AppLanguage language = AppLanguage.en,
  void Function(FakeSite site)? setUp,
}) async {
  tester.view.physicalSize = const Size(360, 2000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final site = FakeSite();
  setUp?.call(site);
  final h = harness(language: language, siteHttp: site.http);
  final session = h.services.sites.of(link.site);
  await session.login(site.username, site.password);
  await tester.pumpWidget(h.app(home: screen(session)));
  await tester.pumpAndSettle();
  return site;
}

Widget statsScreen(SiteSession s) => PlayerStatsScreen(session: s);
Widget achievementsScreen(SiteSession s) =>
    PlayerAchievementsScreen(session: s);

void main() {
  testWidgets('the profile screen leads to both screens', (tester) async {
    final site = await open(
      tester,
      (s) => PlayerProfileScreen(session: s),
      setUp: played,
    );
    await tapKey(tester, 'profile-open-stats');
    expect(find.byKey(const Key('stat-value-games_played')), findsOneWidget);
    expect(site.requests, contains('GET /me/stats'));
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tapKey(tester, 'profile-open-achievements');
    expect(find.byKey(const Key('ach-first_game')), findsOneWidget);
  });

  testWidgets('the counters as the server counted them, and the self-reported '
      'note', (tester) async {
    await open(tester, statsScreen, setUp: played);
    String value(String n) =>
        tester.widget<Text>(find.byKey(Key('stat-value-$n'))).data!;
    expect(value('games_played'), '3');
    expect(value('wins'), '2');
    expect(value('draws'), '0');
    expect(value('time_played_ms'), '1 h 30 min');
    expect(value('money_deposited'), '120');
    expect(find.byKey(const Key('stats-self-note')), findsOneWidget);
    expect(find.textContaining('never counted'), findsOneWidget);
    expect(find.byKey(const Key('stats-span')), findsOneWidget);
    expect(find.byKey(const Key('stats-none')), findsNothing);
    expect(find.byKey(const Key('stats-reset-at')), findsNothing);
  });

  testWidgets('a new account has zeros and is told why', (tester) async {
    await open(tester, statsScreen);
    expect(find.byKey(const Key('stats-none')), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const Key('stat-value-wins'))).data,
      '0',
    );
    expect(find.byKey(const Key('stats-span')), findsNothing);
  });

  testWidgets('a reset needs a confirmation and zeroes the counters', (
    tester,
  ) async {
    final site = await open(tester, statsScreen, setUp: played);
    await tapKey(tester, 'stats-reset');
    expect(find.text('Reset your stats?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(site.requests, isNot(contains('POST /me/stats/reset')));
    await tapKey(tester, 'stats-reset');
    await tester.tap(find.widgetWithText(FilledButton, 'Reset'));
    await tester.pumpAndSettle();
    expect(site.requests, contains('POST /me/stats/reset'));
    expect(
      tester
          .widget<Text>(find.byKey(const Key('stat-value-games_played')))
          .data,
      '0',
    );
    expect(find.byKey(const Key('stats-reset-at')), findsOneWidget);
    expect(find.text('Stats reset.'), findsOneWidget);
    expect(site.achievementsEarned, isNotEmpty, reason: 'achievements stay');
  });

  testWidgets('an error is shown in words', (tester) async {
    await open(
      tester,
      statsScreen,
      setUp: (s) => s.refusals['GET /me/stats'] = (500, 'server_error'),
    );
    expect(find.byKey(const Key('stats-error')), findsOneWidget);
  });

  testWidgets('achievements: the catalogue in the app\'s language, progress '
      'and what is earned', (tester) async {
    final site = await open(
      tester,
      achievementsScreen,
      language: AppLanguage.de,
      setUp: played,
    );
    expect(site.achievementsLang, 'de');
    expect(find.text('Erstes Spiel'), findsOneWidget);
    expect(find.byKey(const Key('ach-earned-first_game')), findsOneWidget);
    expect(find.byKey(const Key('ach-bar-games_10')), findsOneWidget);
    expect(find.text('3 von 10'), findsOneWidget);
    expect(find.text('1 Std. 30 Min. von 10 Std. 0 Min.'), findsOneWidget);
    expect(find.text('1 von 4 erworben'), findsOneWidget);
    expect(find.text('Noch nicht erworben'), findsOneWidget); // the game rule
    expect(find.byKey(const Key('ach-hide-games_10')), findsNothing);
  });

  testWidgets('traditional Chinese asks for zh-tw', (tester) async {
    final site = await open(
      tester,
      achievementsScreen,
      language: AppLanguage.zhTw,
    );
    expect(site.achievementsLang, 'zh-tw');
    expect(find.text('第一場遊戲'), findsOneWidget);
  });

  testWidgets('hiding an earned achievement on the profile sends the list and '
      'shows the switch on', (tester) async {
    final site = await open(tester, achievementsScreen, setUp: played);
    await tapKey(tester, 'ach-hide-first_game');
    expect(site.bodies['PATCH /me/profile'], {
      'hidden_achievements': ['first_game'],
    });
    expect(site.profileHidden, {'first_game'});
    expect(
      tester
          .widget<SwitchListTile>(find.byKey(const Key('ach-hide-first_game')))
          .value,
      isTrue,
    );
    await tapKey(tester, 'ach-hide-first_game');
    expect(site.profileHidden, isEmpty);
  });

  test('every text of the screens exists in every language', () {
    final keys = enStrings.keys.where(
      (k) => k.startsWith('stats.') || k.startsWith('ach.'),
    );
    expect(keys.length, greaterThan(30));
    for (final table in [ptStrings, deStrings, zhTwStrings]) {
      for (final k in keys) {
        expect(table[k], isNotNull, reason: k);
        expect(table[k]!.trim(), isNotEmpty, reason: k);
      }
    }
    for (final n in statCounters) {
      expect(enStrings['stats.$n'], isNotNull, reason: n);
    }
  });

  test('Portuguese is impersonal and keeps the project\'s words', () {
    for (final k in ptStrings.keys.where(
      (k) => k.startsWith('stats.') || k.startsWith('ach.'),
    )) {
      final t = ptStrings[k]!;
      expect(
        RegExp(r'\b(tu|teu|tua|teus|tuas|te|ti)\b').hasMatch(t),
        isFalse,
        reason: '$k: second person',
      );
      for (final bad in ['Marshall', 'esquadra']) {
        expect(t.contains(bad), isFalse, reason: '$k: $bad');
      }
    }
  });
}
