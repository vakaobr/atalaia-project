// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

// The share card and the share and export buttons (draft RFC "player profile,
// game session and after-action", increments 7 and 8; PRF-19, PRF-20): what
// is on the card and what is not (no heart rate, nobody else, self-reported
// only on a tick and marked), the PNG at the format's exact size, the share
// sheet through a fake, and the buttons on the after-action view.

import 'dart:convert';
import 'dart:typed_data';

import 'package:atalaia_app/l10n/strings.dart';
import 'package:atalaia_app/session/after_action_screen.dart';
import 'package:atalaia_app/session/session_model.dart';
import 'package:atalaia_app/session/share_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/fakes.dart';
import '../support/session_fixtures.dart';

GameSession finished({Map<String, int>? totals}) {
  final at = t0.millisecondsSinceEpoch;
  return GameSession(
    id: '11111111-1111-4111-8111-111111111111',
    startedAtMs: at,
    endedAtMs: at + 23 * 60000 + 5000,
    fieldId: 'f1',
    gameId: 7,
    gameName: 'Domingo',
    modeId: 'org.atalaia.domination',
    team: 'red',
    totals: totals ?? {'red': 120, 'blue': 90, 'green': 80, 'yellow': 10},
    entries: [
      SessionEntry(
        kind: EntryKind.recorded,
        type: 'medic.heal',
        atMs: at + 600000,
        gameMs: 600000,
        team: 'red',
        data: const {'player': 'p-someone-else', 'remaining': 2},
      ),
      SessionEntry(
        kind: EntryKind.recorded,
        type: 'kill.confirmed',
        atMs: at + 650000,
        gameMs: 650000,
        team: 'red',
        data: const {'player': 'p-victim', 'owner': 'p-other'},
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

Future<void> view(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Widget card(
  Harness h,
  GameSession session, {
  bool self = false,
  ShareCardFormat format = ShareCardFormat.portrait,
  Widget? track,
}) => h.app(
  home: Scaffold(
    body: ShareCard(
      session: session,
      format: format,
      fieldName: 'Campo Norte',
      includeSelf: self,
      trackLayer: track,
    ),
  ),
);

({int w, int h}) pngSize(Uint8List b) {
  final d = ByteData.sublistView(b);
  expect(b.sublist(0, 8), [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]);
  return (w: d.getUint32(16), h: d.getUint32(20));
}

final _walk = [
  for (var i = 0; i < 5; i++)
    TrackPoint(
      tMs: t0.millisecondsSinceEpoch + i * 10000,
      lat: 38.7 + i * 0.0001,
      lon: -9.1 + i * 0.0001,
    ),
];

void main() {
  const s = Strings(AppLanguage.en);

  group('the card', () {
    testWidgets('what it shows: field, game, mode, time, teams, recorded', (
      tester,
    ) async {
      await view(tester, const Size(1080, 1350));
      await tester.pumpWidget(
        card(harness(language: AppLanguage.en), finished()),
      );
      expect(find.text('Campo Norte'), findsOneWidget);
      expect(find.text('Domingo'), findsOneWidget);
      expect(find.textContaining('Domination'), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('card-played'))).data,
        '23:05',
      );
      // the highest teams, the player's own among them, no verdict word
      expect(find.byKey(const Key('card-score-red')), findsOneWidget);
      expect(find.byKey(const Key('card-score-blue')), findsOneWidget);
      expect(find.byKey(const Key('card-score-yellow')), findsNothing);
      expect(
        find.textContaining(RegExp('won|lost|winner', caseSensitive: false)),
        findsNothing,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('card-count-heals')),
          matching: find.text('1'),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('the player\'s team is listed even when it is low', (
      tester,
    ) async {
      await view(tester, const Size(1080, 1350));
      final low = finished(
        totals: {'blue': 9, 'green': 8, 'yellow': 7, 'red': 1},
      );
      await tester.pumpWidget(card(harness(language: AppLanguage.en), low));
      expect(find.byKey(const Key('card-score-red')), findsOneWidget);
      expect(find.byKey(const Key('card-score-yellow')), findsNothing);
    });

    testWidgets('self-reported counts only on a tick, marked as such', (
      tester,
    ) async {
      await view(tester, const Size(1080, 1350));
      final h = harness(language: AppLanguage.en);
      await tester.pumpWidget(card(h, finished()));
      expect(find.byKey(const Key('card-self')), findsNothing);
      expect(find.text('Hit: 1'), findsNothing);
      expect(find.textContaining('sprained'), findsNothing);

      await tester.pumpWidget(card(h, finished(), self: true));
      expect(find.byKey(const Key('card-self')), findsOneWidget);
      expect(find.text(s.t('share.self_tag')), findsOneWidget);
      expect(find.text('Hit: 1'), findsOneWidget);
      // the note's own words never go on a card
      expect(find.textContaining('sprained'), findsNothing);
    });

    testWidgets('no heart rate, and nobody else, on the card', (tester) async {
      await view(tester, const Size(1080, 1350));
      for (final lang in AppLanguage.values) {
        await tester.pumpWidget(
          card(harness(language: lang), finished(), self: true),
        );
        final texts = [
          for (final t in tester.widgetList<Text>(find.byType(Text)))
            t.data ?? t.textSpan?.toPlainText() ?? '',
        ].join('\n');
        for (final word in [
          'heart',
          'Herzfrequenz',
          'frequência cardíaca',
          '心率',
          'bpm',
          'p-someone',
          'p-victim',
          'p-other',
        ]) {
          expect(
            texts.toLowerCase(),
            isNot(contains(word.toLowerCase())),
            reason: '$word in ${lang.code}',
          );
        }
      }
    });

    testWidgets('the track layer is drawn only when given', (tester) async {
      await view(tester, const Size(1080, 1920));
      final h = harness(language: AppLanguage.en);
      await tester.pumpWidget(
        card(h, finished(), format: ShareCardFormat.story),
      );
      expect(find.byKey(const Key('card-track')), findsNothing);
      await tester.pumpWidget(
        card(
          h,
          finished(),
          format: ShareCardFormat.story,
          track: const ColoredBox(color: Colors.green),
        ),
      );
      expect(find.byKey(const Key('card-track')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a very long name and many teams do not overflow', (
      tester,
    ) async {
      await view(tester, const Size(1080, 1350));
      final long = finished(totals: {for (var i = 0; i < 12; i++) 'team$i': i})
        ..gameName = 'A very long game name ' * 6;
      await tester.pumpWidget(
        card(harness(language: AppLanguage.de), long, self: true),
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('the share card screen', () {
    testWidgets(
      'renders a PNG of the format\'s size and hands it to the sheet',
      (tester) async {
        await view(tester, const Size(500, 1700));
        final sharer = FakeSessionSharer();
        final h = harness(language: AppLanguage.en, sessionShare: sharer);
        await tester.pumpWidget(h.app(home: ShareCardScreen(finished())));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('share-card-image')), findsOneWidget);

        await tester.tap(find.byKey(const Key('share-send')));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 300)),
        );
        await tester.pumpAndSettle();
        expect(sharer.shared, hasLength(1));
        final (file, mime, _) = sharer.shared.single;
        expect(mime, 'image/png');
        expect(file.name, matches(RegExp(r'^atalaia-\d{8}-domingo\.png$')));
        expect(pngSize(file.bytes), (w: 1080, h: 1350));

        // the other size
        await tester.tap(find.text(s.t('share.size_story')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('share-send')));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 300)),
        );
        await tester.pumpAndSettle();
        expect(pngSize(sharer.shared.last.$1.bytes), (w: 1080, h: 1920));
      },
    );

    testWidgets('the tick is off by default and changes the picture', (
      tester,
    ) async {
      await view(tester, const Size(500, 1700));
      final sharer = FakeSessionSharer();
      final h = harness(language: AppLanguage.en, sessionShare: sharer);
      await tester.pumpWidget(h.app(home: ShareCardScreen(finished())));
      expect(
        tester
            .widget<SwitchListTile>(find.byKey(const Key('share-self')))
            .value,
        isFalse,
      );
      expect(find.byKey(const Key('card-self')), findsNothing);
      await tester.tap(find.byKey(const Key('share-self')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('card-self')), findsOneWidget);
    });

    testWidgets('the track is drawn on the card only when ticked (off)', (
      tester,
    ) async {
      await view(tester, const Size(500, 1900));
      final h = harness(language: AppLanguage.en);
      await tester.pumpWidget(h.app(home: ShareCardScreen(finished())));
      // no track recorded: no tick at all
      expect(find.byKey(const Key('share-track')), findsNothing);
      await tester.pumpWidget(
        h.app(home: ShareCardScreen(finished(), track: _walk)),
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<SwitchListTile>(find.byKey(const Key('share-track')))
            .value,
        isFalse,
      );
      expect(find.byKey(const Key('card-track')), findsNothing);
      await tester.tap(find.byKey(const Key('share-track')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('card-track')), findsOneWidget);
      await tester.tap(find.byKey(const Key('share-track')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('card-track')), findsNothing);
    });

    testWidgets('the call sign is on the card', (tester) async {
      await view(tester, const Size(500, 1700));
      final h = harness(language: AppLanguage.en);
      await tester.pumpWidget(
        h.app(home: ShareCardScreen(finished(), callSign: 'Vigia')),
      );
      expect(find.text('Vigia'), findsOneWidget);
    });

    testWidgets('no share sheet, or one that fails, says so', (tester) async {
      await view(tester, const Size(500, 1700));
      final h = harness(language: AppLanguage.en);
      await tester.pumpWidget(h.app(home: ShareCardScreen(finished())));
      await tester.tap(find.byKey(const Key('share-send')));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)),
      );
      await tester.pump();
      expect(find.text(s.t('share.unavailable')), findsOneWidget);

      final h2 = harness(
        language: AppLanguage.en,
        sessionShare: FakeSessionSharer(opens: false),
      );
      await tester.pumpWidget(h2.app(home: ShareCardScreen(finished())));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('share-send')));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)),
      );
      await tester.pump();
      expect(find.text(s.t('share.failed')), findsOneWidget);
    });
  });

  group('the buttons on the after-action view', () {
    Future<FakeSessionSharer> open(WidgetTester tester, GameSession g) async {
      await view(tester, const Size(400, 3200));
      final sharer = FakeSessionSharer();
      final h = harness(language: AppLanguage.en, sessionShare: sharer);
      await tester.pumpWidget(h.app(home: AfterActionScreen(g)));
      await tester.pumpAndSettle();
      return sharer;
    }

    testWidgets('GPX and CSV go to the sheet with their names and types', (
      tester,
    ) async {
      final sharer = await open(tester, finished());
      expect(find.byKey(const Key('share-no-track')), findsOneWidget);

      await tester.ensureVisible(find.byKey(const Key('share-gpx')));
      await tester.tap(find.byKey(const Key('share-gpx')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('share-csv')));
      await tester.tap(find.byKey(const Key('share-csv')));
      await tester.pumpAndSettle();

      expect(sharer.shared, hasLength(2));
      final (gpx, gpxMime, _) = sharer.shared[0];
      expect(gpxMime, 'application/gpx+xml');
      expect(gpx.name, matches(RegExp(r'^atalaia-\d{8}-domingo\.gpx$')));
      expect(utf8.decode(gpx.bytes), startsWith('<?xml'));
      final (csv, csvMime, _) = sharer.shared[1];
      expect(csvMime, 'text/csv');
      expect(csv.name, endsWith('.csv'));
      expect(utf8.decode(csv.bytes), startsWith('time_utc,game_time_ms,kind,'));
      // the player's own note is in their own file, kind self
      expect(utf8.decode(csv.bytes), contains(',self,note,,sprained ankle,'));
      expect(sharer.cleared, greaterThan(0));
    });

    testWidgets('the recorded track goes into the GPX and the CSV', (
      tester,
    ) async {
      final g = finished();
      _walk.forEach(g.addTrackPoint);
      final sharer = await open(tester, g);
      expect(find.byKey(const Key('share-no-track')), findsNothing);
      await tester.ensureVisible(find.byKey(const Key('share-gpx')));
      await tester.tap(find.byKey(const Key('share-gpx')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('share-csv')));
      await tester.tap(find.byKey(const Key('share-csv')));
      await tester.pumpAndSettle();
      final gpx = utf8.decode(sharer.shared[0].$1.bytes);
      expect(RegExp('<trkpt ').allMatches(gpx), hasLength(5));
      final csv = utf8.decode(sharer.shared[1].$1.bytes);
      expect(RegExp(',position,gps,').allMatches(csv), hasLength(5));
    });

    testWidgets('the account\'s call sign reaches the card screen', (
      tester,
    ) async {
      await view(tester, const Size(400, 3200));
      final h = harness(
        language: AppLanguage.en,
        sessionShare: FakeSessionSharer(),
      );
      await tester.pumpWidget(
        h.app(
          home: Scaffold(
            body: AfterActionView(
              finished(),
              findHistory: (_) async => null,
              findCallSign: () async => 'Vigia',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('share-card')));
      await tester.tap(find.byKey(const Key('share-card')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('card-callsign')), findsOneWidget);
      expect(find.text('Vigia'), findsOneWidget);
    });

    testWidgets('a game not ended has no share buttons', (tester) async {
      final g = finished()..endedAtMs = null;
      await open(tester, g);
      expect(find.byKey(const Key('share-card')), findsNothing);
      expect(find.byKey(const Key('share-gpx')), findsNothing);
    });

    testWidgets('the card button opens the card screen', (tester) async {
      await open(tester, finished());
      await tester.ensureVisible(find.byKey(const Key('share-card')));
      await tester.tap(find.byKey(const Key('share-card')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('share-card-image')), findsOneWidget);
    });

    testWidgets('with no sheet on the phone, the export says so', (
      tester,
    ) async {
      await view(tester, const Size(400, 3200));
      final h = harness(language: AppLanguage.en);
      await tester.pumpWidget(h.app(home: AfterActionScreen(finished())));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('share-gpx')));
      await tester.tap(find.byKey(const Key('share-gpx')));
      await tester.pump();
      expect(find.text(s.t('share.unavailable')), findsOneWidget);
    });
  });
}
