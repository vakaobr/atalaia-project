// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

// The track in the personal game session (draft RFC increment 5; PRF-15,
// PRF-18): the session file with and without a track (files from before
// tracks must still load), the store, the timeline items and the distance,
// and the after-action's section with its delete button.

import 'dart:convert';

import 'package:atalaia_app/l10n/strings.dart';
import 'package:atalaia_app/session/after_action.dart';
import 'package:atalaia_app/session/after_action_screen.dart';
import 'package:atalaia_app/session/session_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/session_fixtures.dart';

const id = '22222222-2222-4222-8222-222222222222';

GameSession withTrack({List<TrackPoint>? points}) {
  final at = t0.millisecondsSinceEpoch;
  return GameSession(
    id: id,
    startedAtMs: at,
    endedAtMs: at + 600000,
    gameName: 'Domingo',
    manual: true,
    trackOn: true,
    track:
        points ??
        [
          TrackPoint(
            tMs: at + 1000,
            lat: 38.0001,
            lon: -9.0001,
            accuracyM: 4,
            altitudeM: 41.5,
            level: 0,
          ),
          TrackPoint(tMs: at + 11000, lat: 38.0002, lon: -9.0001),
          TrackPoint(tMs: at + 21000, beaconId: '1:2', room: 'Kitchen'),
          TrackPoint(tMs: at + 31000, beaconId: '1:2', room: 'Kitchen'),
          TrackPoint(tMs: at + 41000, beaconId: '1:3'),
          TrackPoint(tMs: at + 51000, lat: 38.0003, lon: -9.0002),
        ],
  );
}

void main() {
  const s = Strings(AppLanguage.en);

  group('the session file', () {
    test('round-trips with a track, every field of a point', () {
      final a = withTrack();
      final b = GameSession.fromJson(jsonDecode(jsonEncode(a.toJson())))!;
      expect(b.trackOn, isTrue);
      expect(b.trackPoints, hasLength(6));
      final p = b.trackPoints.first;
      expect(p.tMs, a.trackPoints.first.tMs);
      expect(p.lat, 38.0001);
      expect(p.lon, -9.0001);
      expect(p.accuracyM, 4);
      expect(p.altitudeM, 41.5);
      expect(p.level, 0);
      expect(b.trackPoints[2].beaconId, '1:2');
      expect(b.trackPoints[2].room, 'Kitchen');
      expect(b.trackPoints[2].hasFix, isFalse);
      expect(jsonEncode(b.toJson()), jsonEncode(a.toJson()));
    });

    test('round-trips without a track, and writes no track keys', () {
      final a = GameSession(id: id, startedAtMs: 1, gameName: 'x');
      final j = jsonDecode(jsonEncode(a.toJson())) as Map;
      expect(j.containsKey('track'), isFalse);
      expect(j.containsKey('track_on'), isFalse);
      final b = GameSession.fromJson(j)!;
      expect(b.trackOn, isFalse);
      expect(b.hasTrack, isFalse);
      expect(b.trackPoints, isEmpty);
    });

    test('a file from before tracks existed still loads', () {
      const old =
          '{"id":"$id","started_at":1000,"game_name":"Old","manual":false,'
          '"entries":[{"kind":"self","type":"hit","at":2000}]}';
      final b = GameSession.fromJson(jsonDecode(old))!;
      expect(b.entries, hasLength(1));
      expect(b.trackOn, isFalse);
      expect(b.trackPoints, isEmpty);
    });

    test('a switched-on session with nothing inside keeps that fact', () {
      final a = GameSession(id: id, startedAtMs: 1, trackOn: true);
      final b = GameSession.fromJson(jsonDecode(jsonEncode(a.toJson())))!;
      expect(b.trackOn, isTrue);
      expect(b.hasTrack, isFalse);
    });

    test('a damaged point is skipped, not the whole session', () {
      final j = jsonDecode(jsonEncode(withTrack().toJson())) as Map;
      (j['track']! as List)
        ..add({'t': 'x', 'lat': 1, 'lon': 1})
        ..add({'t': 5})
        ..add('nonsense')
        ..add({'t': 6, 'lat': 1}); // a latitude without a longitude
      final b = GameSession.fromJson(jsonDecode(jsonEncode(j)))!;
      expect(b.trackPoints, hasLength(6));
      expect(
        GameSession.fromJson({
          'id': id,
          'started_at': 1,
          'track': 'not a list',
        }),
        isNotNull,
      );
    });

    test('the points are exposed for a later GPX, read only', () {
      final a = withTrack();
      expect(a.hasTrack, isTrue);
      expect(
        () => a.trackPoints.add(const TrackPoint(tMs: 1)),
        throwsA(anything),
      );
      a.clearTrack();
      expect(a.trackPoints, isEmpty);
      expect(a.trackOn, isFalse);
    });

    test('the index does not carry the track', () {
      expect(jsonEncode(withTrack().indexJson()), isNot(contains('"lat"')));
    });
  });

  group('the track in the timeline and the summary', () {
    test('beacon and room changes only, GPS points none', () {
      final items = trackTimeline(withTrack());
      // the kitchen once (not again for the second point), then beacon 1:3
      expect(items, hasLength(2));
      expect(items.every((i) => i.kind == TimelineKind.position), isTrue);
      expect(items.first.point!.room, 'Kitchen');
      expect(items.last.point!.beaconId, '1:3');
    });

    test('they join the merged timeline in time order', () {
      final a = withTrack();
      final at = a.startedAtMs;
      a.entries.add(
        SessionEntry(kind: EntryKind.self, type: 'hit', atMs: at + 25000),
      );
      final merged = mergeTimeline(a, extra: trackTimeline(a));
      expect(
        [for (final i in merged) i.axisMs],
        [at + 21000, at + 25000, at + 41000],
      );
      expect(merged[1].kind, TimelineKind.self);
    });

    test('distance of the GPS points, a gap not counted', () {
      final at = t0.millisecondsSinceEpoch;
      final near = trackDistanceM([
        TrackPoint(tMs: at, lat: 38.0, lon: -9.0),
        TrackPoint(tMs: at + 10000, lat: 38.001, lon: -9.0),
      ]);
      expect(near, closeTo(111.2, 1));
      final gap = trackDistanceM([
        TrackPoint(tMs: at, lat: 38.0, lon: -9.0),
        TrackPoint(tMs: at + 600000, lat: 38.001, lon: -9.0),
      ]);
      expect(gap, 0);
      expect(trackDistanceM(const []), 0);
    });
  });

  group('the after-action section', () {
    Future<void> phone(WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
    }

    testWidgets('a drawing, the counts, the rooms in the timeline', (
      tester,
    ) async {
      await phone(tester);
      final h = harness(language: AppLanguage.en);
      await tester.pumpWidget(h.app(home: AfterActionScreen(withTrack())));
      await tester.pumpAndSettle();
      expect(find.text(s.t('aar.track_title')), findsOneWidget);
      expect(find.byKey(const Key('aar-track-map')), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('aar-track-summary'))).data,
        startsWith('6 points, about '),
      );
      expect(find.byKey(const Key('aar-track-indoors')), findsOneWidget);
      expect(find.text('In Kitchen'), findsOneWidget);
      expect(find.text('Beacon 1:3'), findsOneWidget);
    });

    testWidgets('no track in the session: no section', (tester) async {
      await phone(tester);
      final h = harness(language: AppLanguage.en);
      final a = GameSession(id: id, startedAtMs: 1, endedAtMs: 2);
      await tester.pumpWidget(h.app(home: AfterActionScreen(a)));
      await tester.pumpAndSettle();
      expect(find.text(s.t('aar.track_title')), findsNothing);
    });

    testWidgets('switched on, nothing inside the boundary: says so', (
      tester,
    ) async {
      await phone(tester);
      final h = harness(language: AppLanguage.en);
      final a = GameSession(
        id: id,
        startedAtMs: 1,
        endedAtMs: 2,
        trackOn: true,
      );
      await tester.pumpWidget(h.app(home: AfterActionScreen(a)));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('aar-track-none')), findsOneWidget);
      expect(find.byKey(const Key('aar-track-delete')), findsNothing);
    });

    testWidgets('the player deletes the track: saved without it', (
      tester,
    ) async {
      await phone(tester);
      final h = harness(language: AppLanguage.en);
      final a = withTrack();
      await tester.pumpWidget(h.app(home: AfterActionScreen(a)));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('aar-track-delete')));
      await tester.tap(find.byKey(const Key('aar-track-delete')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('aar-track-delete-yes')));
      await tester.pumpAndSettle();
      expect(a.hasTrack, isFalse);
      expect(find.byKey(const Key('aar-track-map')), findsNothing);
      final kept = await h.services.sessions.open(id);
      expect(kept, isNotNull);
      expect(kept!.hasTrack, isFalse);
      expect(kept.trackOn, isFalse);
    });
  });
}
