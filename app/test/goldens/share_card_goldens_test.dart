// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

// The share card in the app's four languages (draft RFC "player profile,
// game session and after-action", increment 7; PRF-19): the 1080 x 1350
// card with the player's own self-reported counts ticked (the dashed frame
// and its label), and the 1080 x 1920 card with none. Drawn at half size
// (a pixel ratio of 0.5) with Roboto, as on Android, so the images stay
// small; a real card is rendered at one pixel per logical pixel
// (test/session/share_card_test.dart checks the PNG's size).

@Tags(['golden'])
library;

import 'package:atalaia_app/l10n/strings.dart';
import 'package:atalaia_app/session/session_model.dart';
import 'package:atalaia_app/session/share_card.dart';
import 'package:atalaia_app/session/track_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/plan_fixtures.dart';
import '../support/session_fixtures.dart';

GameSession game() {
  final at = t0.millisecondsSinceEpoch;
  SessionEntry rec(String type, int game, {Map<String, Object?>? data}) =>
      SessionEntry(
        kind: EntryKind.recorded,
        type: type,
        atMs: at + game,
        gameMs: game,
        team: 'red',
        data: data ?? const {},
      );
  SessionEntry self(String type, int game) => SessionEntry(
    kind: EntryKind.self,
    type: type,
    atMs: at + game,
    gameMs: game,
  );
  return GameSession(
    id: '11111111-1111-4111-8111-111111111111',
    startedAtMs: at,
    endedAtMs: at + 23 * 60000 + 5000,
    fieldId: 'f1',
    gameId: 7,
    gameName: 'Domingo',
    modeId: 'org.atalaia.domination',
    team: 'red',
    totals: {'red': 120, 'blue': 90, 'green': 40},
    entries: [
      rec('player.respawn', 540000),
      rec('player.respawn', 700000),
      rec('medic.heal', 600000),
      rec('kill.confirmed', 650000),
      rec('kill.confirmed', 660000),
      rec('kill.confirmed', 800000),
      rec('money.collected', 900000, data: {'amount': 250}),
      self('hit', 300000),
      self('hit', 520000),
      self('respawned', 540000),
      self('healed', 600000),
      self('kill', 650000),
      self('kill', 660000),
    ],
  );
}

Future<void> snap(WidgetTester tester, String name, AppLanguage lang) =>
    expectLater(
      find.byKey(const Key('share-card-image')),
      matchesGoldenFile('images/share/${name}_${lang.code}.png'),
    );

void main() {
  for (final lang in AppLanguage.values) {
    testWidgets('card, portrait, self-reported ticked (${lang.code})', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(540, 675);
      tester.view.devicePixelRatio = 0.5;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        harness(language: lang).app(
          home: Scaffold(
            body: ShareCard(
              session: game(),
              fieldName: 'Campo Norte',
              includeSelf: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await snap(tester, 'card', lang);
    });
  }

  testWidgets('card, story format, nothing self-reported (en)', (tester) async {
    tester.view.physicalSize = const Size(540, 960);
    tester.view.devicePixelRatio = 0.5;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      harness(language: AppLanguage.en).app(
        home: Scaffold(
          body: ShareCard(
            session: game(),
            format: ShareCardFormat.story,
            fieldName: 'Campo Norte',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await snap(tester, 'card_story', AppLanguage.en);
  });

  testWidgets('card with the track over the kept plan, two levels (en)', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(540, 675);
    tester.view.devicePixelRatio = 0.5;
    addTearDown(tester.view.reset);
    final plan = keptPlan(second: true);
    await tester.pumpWidget(
      harness(language: AppLanguage.en).app(
        home: Scaffold(
          body: ShareCard(
            session: game(),
            fieldName: 'Campo Norte',
            trackLayer: CardTrackLayer(
              [...planWalk(n: 30), ...planWalk(n: 14, level: 1, from: 400000)],
              plan: plan,
              teams: const ['red', 'blue'],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await snap(tester, 'card_track_plan', AppLanguage.en);
  });
}
