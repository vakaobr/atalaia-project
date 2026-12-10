// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

// The after-action view (draft RFC "player profile, game session and
// after-action", increment 6; PRF-18): the summary, the recorded and the
// self-reported counts kept apart (PRF-1), the timeline on one axis, the link
// to the account's history only when the site server has the game, and no
// map or heart rate yet.

import 'package:atalaia_app/l10n/strings.dart';
import 'package:atalaia_app/session/after_action_screen.dart';
import 'package:atalaia_app/session/session_model.dart';
import 'package:atalaia_app/session/sessions_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/session_fixtures.dart';

const id = '11111111-1111-4111-8111-111111111111';

GameSession finished({bool manual = false, Map<String, int>? totals}) {
  final at = t0.millisecondsSinceEpoch;
  return GameSession(
    id: id,
    startedAtMs: at,
    endedAtMs: at + 23 * 60000 + 5000,
    fieldId: manual ? null : 'f1',
    gameId: manual ? null : 7,
    gameName: 'Domingo',
    modeId: manual ? null : 'org.atalaia.domination',
    team: 'red',
    manual: manual,
    kit: const SessionKit(
      replicaId: 'r1',
      replicaName: 'Rex',
      loadoutName: 'CQB',
    ),
    totals: totals ?? {'red': 120, 'blue': 90},
    entries: [
      SessionEntry(
        kind: EntryKind.recorded,
        type: 'medic.heal',
        atMs: at + 600000,
        gameMs: 600000,
        team: 'red',
        data: const {'player': 'p1', 'remaining': 2},
      ),
      SessionEntry(
        kind: EntryKind.self,
        type: 'hit',
        atMs: at + 300000,
        gameMs: 300000,
      ),
      SessionEntry(
        kind: EntryKind.self,
        type: 'note',
        atMs: at + 900000,
        gameMs: 900000,
        note: 'sprained ankle',
      ),
    ],
  );
}

Future<void> phone(WidgetTester tester) async {
  tester.view.physicalSize = const Size(400, 3000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  const s = Strings(AppLanguage.en);

  group('the summary and the timeline', () {
    testWidgets('game, time played, result, counts apart, one timeline', (
      tester,
    ) async {
      await phone(tester);
      final h = harness(language: AppLanguage.en);
      await tester.pumpWidget(h.app(home: AfterActionScreen(finished())));
      await tester.pumpAndSettle();
      expect(find.text('Domingo'), findsOneWidget);
      expect(find.text(s.t('deploy.ended')), findsOneWidget);
      expect(find.text('Domination'), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('aar-played'))).data,
        '23:05',
      );
      expect(find.text('Rex (CQB)'), findsOneWidget);

      // the team's result from the stream's final totals, the player's team
      // marked
      expect(find.byKey(const Key('aar-score-red')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('aar-score-red')),
          matching: find.text('120'),
        ),
        findsOneWidget,
      );
      expect(find.byKey(const Key('aar-team')), findsOneWidget);

      // recorded and self-reported counts apart, the second labelled
      expect(find.text('Heals received: 1'), findsOneWidget);
      expect(find.byKey(const Key('aar-self-hit')), findsOneWidget);
      expect(find.text('Hit: 1'), findsOneWidget);
      expect(find.text('Note: 1'), findsOneWidget);
      expect(find.text(s.t('aar.self')), findsWidgets);

      // the timeline: oldest first, the two kinds of tile mixed
      final tops = [
        for (var i = 0; i < 3; i++)
          tester.getTopLeft(find.byKey(Key('aar-entry-$i'))).dy,
      ];
      expect(tops, [...tops]..sort());
      expect(
        find.descendant(
          of: find.byKey(const Key('aar-entry-0')),
          matching: find.byKey(const Key('entry-icon-self')),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('aar-entry-1')),
          matching: find.byKey(const Key('entry-icon-recorded')),
        ),
        findsOneWidget,
      );
      expect(find.text('Note: sprained ankle'), findsOneWidget);
    });

    testWidgets('no totals, no game: it says so and shows no invented score', (
      tester,
    ) async {
      await phone(tester);
      final h = harness(language: AppLanguage.en);
      final manual = finished(manual: true, totals: {})..totals = null;
      await tester.pumpWidget(h.app(home: AfterActionScreen(manual)));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('aar-no-result')), findsOneWidget);
      expect(find.byKey(const Key('aar-mode')), findsNothing);
      expect(find.byKey(const Key('aar-history')), findsNothing);
    });

    testWidgets('no map and no heart rate: a clean place for them, no stub', (
      tester,
    ) async {
      await phone(tester);
      final h = harness(language: AppLanguage.en);
      await tester.pumpWidget(h.app(home: AfterActionScreen(finished())));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.map_outlined), findsNothing);
      expect(find.byIcon(Icons.favorite), findsNothing);
      expect(find.textContaining('map', findRichText: true), findsNothing);

      // a later increment puts its section between the summary and the
      // timeline without changing the view
      await tester.pumpWidget(
        h.app(
          home: Scaffold(
            body: ListView(
              children: [
                AfterActionView(
                  finished(),
                  extraSections: const [Text('the track', key: Key('extra'))],
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('extra')), findsOneWidget);
    });
  });

  group('the link to the account\'s history', () {
    testWidgets('hidden with no site, or when the server has no such game', (
      tester,
    ) async {
      await phone(tester);
      final h = harness(language: AppLanguage.en);
      // the real lookup: signed in nowhere, so nothing to ask
      await tester.pumpWidget(h.app(home: AfterActionScreen(finished())));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('aar-history')), findsNothing);

      await tester.pumpWidget(
        h.app(
          home: AfterActionScreen(finished(), findHistory: (_) async => null),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('aar-history')), findsNothing);
    });

    testWidgets('hidden when the lookup fails (offline)', (tester) async {
      await phone(tester);
      final h = harness(language: AppLanguage.en);
      await tester.pumpWidget(
        h.app(
          home: AfterActionScreen(
            finished(),
            findHistory: (_) async => throw StateError('offline'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('aar-history')), findsNothing);
      expect(find.byKey(const Key('aar-game')), findsOneWidget);
    });

    testWidgets('shown when the site server has the game, and opens it', (
      tester,
    ) async {
      await phone(tester);
      final h = harness(language: AppLanguage.en);
      await tester.pumpWidget(
        h.app(
          home: AfterActionScreen(
            finished(),
            findHistory: (_) async =>
                (_) => const Scaffold(body: Text('the account\'s game')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('aar-history')));
      await tester.tap(find.byKey(const Key('aar-history')));
      await tester.pumpAndSettle();
      expect(find.text('the account\'s game'), findsOneWidget);
    });

    testWidgets('a game still open has no link even if the lookup answers', (
      tester,
    ) async {
      await phone(tester);
      final h = harness(language: AppLanguage.en);
      final open = finished()..endedAtMs = null;
      await tester.pumpWidget(
        h.app(
          home: AfterActionScreen(
            open,
            findHistory: (_) async =>
                (_) => const Scaffold(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      // the hook is the caller's: the view asks only for a session that ended
      expect(find.byKey(const Key('aar-history')), findsNothing);
    });
  });

  group('from My games', () {
    testWidgets('an ended session opens as an after-action', (tester) async {
      await phone(tester);
      final h = harness(language: AppLanguage.en);
      await h.services.sessions.save(finished());
      await tester.pumpWidget(h.app(home: const SessionsScreen()));
      await tester.pumpAndSettle();
      expect(find.text(s.t('sessions.title')), findsOneWidget);
      await tester.tap(find.byKey(const Key('session-$id')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('aar-game')), findsOneWidget);
      expect(find.text(s.t('aar.title')), findsOneWidget);
    });
  });

  group('in every language', () {
    for (final lang in AppLanguage.values) {
      testWidgets('draws in ${lang.code}', (tester) async {
        await phone(tester);
        final h = harness(language: lang);
        await tester.pumpWidget(h.app(home: AfterActionScreen(finished())));
        await tester.pumpAndSettle();
        final t = Strings(lang);
        expect(find.text(t.t('aar.self')), findsWidgets);
        expect(find.text(t.t('aar.recorded')), findsWidgets);
        expect(find.text('${t.t('aar.heals')}: 1'), findsOneWidget);
      });
    }
  });
}
