// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

// The field plan kept in the personal game session (accepted RFC "player
// profile, game session and after-action", sections 5 and 9, answer to
// question 6; decisions PLN-*): the session file with and without the
// snapshot (older files must still load), what a plan costs in the file,
// the recorder keeping it, the loader taking it with the player's token, the
// after-action and the card drawing the track over it, and the session
// upload never carrying it.

import 'dart:convert';

import 'package:atalaia_app/controller/controller_atak.dart'
    show featureColour, featureColours;
import 'package:atalaia_app/l10n/strings.dart';
import 'package:atalaia_app/position/field_plan.dart';
import 'package:atalaia_app/session/after_action_screen.dart';
import 'package:atalaia_app/session/session_model.dart';
import 'package:atalaia_app/session/plan_colours.dart';
import 'package:atalaia_app/session/session_export.dart';
import 'package:atalaia_app/session/share_card.dart';
import 'package:atalaia_app/session/track_view.dart';
import 'package:atalaia_app/site/session_upload.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../position/floor_and_map_test.dart' show FakeFieldHttp, json;
import '../support/app_harness.dart';
import '../support/plan_fixtures.dart';
import '../support/session_fixtures.dart';

Future<void> phone(WidgetTester tester, {double height = 900}) async {
  tester.view.physicalSize = Size(420, height);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<void> view(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

const id = '33333333-3333-4333-8333-333333333333';

GameSession game({PlanSnapshot? plan, List<TrackPoint>? track}) {
  final at = t0.millisecondsSinceEpoch;
  return GameSession(
    id: id,
    startedAtMs: at,
    endedAtMs: at + 900000,
    fieldId: 'f1',
    gameId: 7,
    gameName: 'Domingo',
    team: 'red',
    trackOn: true,
    plan: plan,
    track: track ?? planWalk(),
  );
}

GameSession roundTrip(GameSession s) =>
    GameSession.fromJson(jsonDecode(jsonEncode(s.toJson())))!;

void main() {
  const s = Strings(AppLanguage.en);

  group('the session file', () {
    test('round-trips with the plan: levels, features, boundary', () {
      final b = roundTrip(game(plan: keptPlan(second: true)));
      final plan = b.plan!;
      expect(plan.levels.map((l) => l.name), ['Ground', 'Roof']);
      expect(plan.levels[0].corners!.topRight, (38.702, -9.144));
      expect(plan.features, hasLength(6));
      expect(plan.features.where((f) => f.isBoundary), hasLength(1));
      final circle = plan.features.firstWhere((f) => f.shape == 'circle');
      expect((circle.x, circle.y, circle.radiusM), (0.62, 0.35, 40.0));
      final base = plan.features.firstWhere((f) => f.label == 'Red base');
      expect(base.team, 'red');
      expect(base.points, hasLength(4));
      expect(plan.atMs, t0.millisecondsSinceEpoch);
      expect(b.trackPoints, hasLength(40));
    });

    test('round-trips without the plan, and writes no plan key', () {
      final a = game();
      expect(a.toJson().containsKey('plan'), isFalse);
      final b = roundTrip(a);
      expect(b.plan, isNull);
      expect(b.trackPoints, hasLength(40));
    });

    test('a file from before plans were kept still loads', () {
      final old = {
        'id': id,
        'started_at': 1000,
        'game_name': 'Domingo',
        'manual': false,
        'entries': <Object?>[],
        'track_on': true,
        'track': [
          {'t': 2000, 'lat': 38.7, 'lon': -9.1},
        ],
      };
      final b = GameSession.fromJson(old)!;
      expect(b.plan, isNull);
      expect(b.trackPoints, hasLength(1));
    });

    test('a damaged plan is dropped, not the session', () {
      for (final bad in <Object?>[
        'x',
        {'levels': <Object?>[], 'features': <Object?>[]},
        {'levels': 3, 'features': <Object?>[]},
        {
          'levels': [<String, Object?>{}],
          'features': [
            {'l': 0, 't': 'hq', 's': 'point', 'x': 4, 'y': 0.1},
          ],
        },
      ]) {
        final j = game().toJson()..['plan'] = bad;
        final b = GameSession.fromJson(j)!;
        expect(b.plan, isNull, reason: '$bad');
        expect(b.trackPoints, hasLength(40));
      }
      // one bad feature among good ones: only it is skipped
      final j = game(plan: keptPlan()).toJson();
      ((j['plan']! as Map)['features'] as List).add({'l': 0, 't': 7});
      expect(GameSession.fromJson(j)!.plan!.features, hasLength(5));
    });

    test('the snapshot leaves out the note, the visibility and the id', () {
      final text = jsonEncode(keptPlan().toJson());
      expect(text.contains('Keep it quiet'), isFalse);
      expect(text.contains('visibility'), isFalse);
      expect(text.contains('"id"'), isFalse);
    });

    test('the index record does not carry the plan', () {
      expect(
        jsonEncode(game(plan: keptPlan()).indexJson()).contains('plan'),
        isFalse,
      );
    });

    test('what a plan costs in the file', () {
      final typical = jsonEncode(keptPlan().toJson()).length;
      // the typical field of the fixtures: a boundary, an area, a circle and
      // two pins on one level
      // ignore: avoid_print
      print('typical plan (5 features, 1 level): $typical bytes');
      expect(typical, lessThan(1200));
      // the worst case the controller allows: 200 features, each a polygon
      // of 12 corners with a 48-character label and a team, on 16 levels
      final worst = PlanSnapshot.of(
        [for (var i = 0; i < 16; i++) PlanLevel('Level $i' * 4, planMap)],
        [
          for (var i = 0; i < 300; i++)
            {
              'level': i % 16,
              'type': 'other',
              'label': 'L' * 48,
              'shape': 'polygon',
              'team': 'a-long-team-name',
              'points': [
                for (var k = 0; k < 12; k++)
                  {'x': 0.123456 + k / 100, 'y': 0.654321 - k / 100},
              ],
            },
        ],
        t0.millisecondsSinceEpoch,
      )!;
      expect(worst.features, hasLength(maxPlanFeatures));
      final size = jsonEncode(worst.toJson()).length;
      // ignore: avoid_print
      print('largest plan (200 polygons of 12 corners): $size bytes');
      expect(size, lessThan(100 * 1024));
      // against a full track of 20000 points that is a few percent
      final track = [
        for (var i = 0; i < maxTrackPoints; i++)
          TrackPoint(
            tMs: t0.millisecondsSinceEpoch + i,
            lat: 38.7000001 + i * 1e-7,
            lon: -9.1000001,
            accuracyM: 4.5,
          ),
      ];
      final trackSize = jsonEncode(game(track: track).toJson()).length;
      // ignore: avoid_print
      print('a full track of $maxTrackPoints points: $trackSize bytes');
      expect(size, lessThan(trackSize ~/ 5));
    });

    test('the plan is only kept as the same plan once', () {
      final a = keptPlan(), b = keptPlan();
      expect(a.samePlan(b), isTrue);
      expect(a.samePlan(keptPlan(second: true)), isFalse);
    });
  });

  test('the plan colours are the map\'s and the controller\'s', () {
    const teams = ['red', 'blue', 'Equipa X'];
    for (final type in [...featureColours.keys, 'unknown']) {
      for (final team in [null, '', 'red', 'Azul', 'Equipa X', 'who']) {
        final want = featureColour({'type': type, 'team': team}, teams);
        expect(
          planFeatureColour(type, team, teams).toARGB32(),
          want & 0xFFFFFFFF,
          reason: '$type $team',
        );
      }
    }
  });

  group('the recorder', () {
    test('keeps the plan, again only when it changed', () async {
      final (r, sessions, _) = recorderOf();
      await r.startManual(name: 'x');
      expect(r.setPlan(null), isFalse);
      expect(r.setPlan(keptPlan()), isTrue);
      expect(r.setPlan(keptPlan()), isFalse); // the same plan: no new write
      expect(r.setPlan(keptPlan(second: true)), isTrue); // the plan changed
      await r.flush();
      final kept = await sessions.open(r.session!.id);
      expect(kept!.plan!.levels, hasLength(2));
      r.end();
      expect(r.setPlan(keptPlan()), isFalse); // never after the end
      r.dispose();
    });
  });

  group('the loader takes the snapshot with the player\'s token', () {
    FakeFieldHttp field({bool noPlan = false}) => FakeFieldHttp({
      'GET /field/levels': (_) => json({
        'levels': [
          {'level': 0, 'name': 'Ground', 'image': null},
          {'level': 1, 'name': '', 'image': null},
        ],
      }),
      'GET /field/features': (_) =>
          json({'features': noPlan ? <Object?>[] : planFeatures(second: true)}),
      'GET /field/levels/0/georef': (_) => json({
        'georef': {
          'corners': {
            'top_left': {'lat': 38.702, 'lon': -9.152},
            'top_right': {'lat': 38.702, 'lon': -9.144},
            'bottom_left': {'lat': 38.698, 'lon': -9.152},
          },
        },
      }),
    });

    test('levels with their map positions, and the features', () async {
      final http = field();
      final loader = FieldPlanLoader(() => http, () => 'tok');
      addTearDown(loader.dispose);
      final snap = (await loader.snapshot(5))!;
      expect(snap.levels.map((l) => l.name), ['Ground', '']);
      expect(snap.levels[0].corners, isNotNull);
      expect(snap.levels[1].corners, isNull); // no georef (404): not placed
      expect(snap.features, hasLength(6));
      expect(snap.atMs, 5);
      // only reads, with the token, and no plan image
      expect(http.calls.every((c) => c.startsWith('GET ')), isTrue);
      expect(http.calls.every((c) => c.endsWith(' tok')), isTrue);
      expect(http.calls.any((c) => c.contains('/image')), isFalse);
      expect(http.posted, isEmpty);
    });

    test('a field with no features, or no plan at all: none', () async {
      final a = FieldPlanLoader(() => field(noPlan: true), () => 't');
      addTearDown(a.dispose);
      expect(await a.snapshot(1), isNull);
      final b = FieldPlanLoader(() => FakeFieldHttp({}), () => 't');
      addTearDown(b.dispose);
      expect(await b.snapshot(1), isNull);
    });
  });

  group('the after-action draws the track over the plan', () {
    testWidgets('level by level, with the plan under the track', (
      tester,
    ) async {
      await phone(tester, height: 2200);
      final h = harness(language: AppLanguage.en);
      final session = game(
        plan: keptPlan(second: true),
        track: [...planWalk(), ...planWalk(n: 12, level: 1, from: 500000)],
      );
      await tester.pumpWidget(h.app(home: AfterActionScreen(session)));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('aar-track-level-0')), findsOneWidget);
      expect(find.byKey(const Key('aar-track-level-1')), findsOneWidget);
      expect(find.text('Ground'), findsOneWidget);
      expect(find.text('Roof'), findsOneWidget);
      expect(find.byKey(const Key('aar-track-map')), findsOneWidget);
      expect(find.byKey(const Key('aar-track-map-1')), findsOneWidget);
      final painter =
          tester
                  .widget<CustomPaint>(find.byKey(const Key('aar-track-map')))
                  .painter!
              as TrackPainter;
      expect(painter.plan, isNotNull);
      expect(painter.level, 0);
      expect(
        tester.widget<Text>(find.byKey(const Key('aar-track-caption'))).data,
        s.t('aar.track_on_plan'),
      );
    });

    testWidgets('one level: no level titles', (tester) async {
      await phone(tester);
      final h = harness(language: AppLanguage.en);
      await tester.pumpWidget(
        h.app(home: AfterActionScreen(game(plan: keptPlan()))),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('aar-track-level-0')), findsNothing);
      expect(find.byKey(const Key('aar-track-map')), findsOneWidget);
    });

    testWidgets('no plan kept: the track alone, as before', (tester) async {
      await phone(tester);
      final h = harness(language: AppLanguage.en);
      await tester.pumpWidget(h.app(home: AfterActionScreen(game())));
      await tester.pumpAndSettle();
      final painter =
          tester
                  .widget<CustomPaint>(find.byKey(const Key('aar-track-map')))
                  .painter!
              as TrackPainter;
      expect(painter.plan, isNull);
      expect(
        tester.widget<Text>(find.byKey(const Key('aar-track-caption'))).data,
        s.t('aar.track_only'),
      );
    });

    testWidgets('a plan not placed on the ground: the track alone, said so', (
      tester,
    ) async {
      await phone(tester);
      final h = harness(language: AppLanguage.en);
      final unplaced = PlanSnapshot.of(
        const [PlanLevel('', null)],
        planFeatures(),
        1,
      );
      await tester.pumpWidget(
        h.app(home: AfterActionScreen(game(plan: unplaced))),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('aar-track-map')), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('aar-track-caption'))).data,
        s.t('aar.track_only'),
      );
    });

    test(
      'panels: a point with no level, or one the plan lacks, is level 0',
      () {
        final plan = keptPlan();
        final pts = [
          ...planWalk(n: 2),
          const TrackPoint(tMs: 5, lat: 38.7, lon: -9.1),
          const TrackPoint(tMs: 6, lat: 38.7, lon: -9.1, level: 9),
        ];
        final panels = trackPanels(pts, plan);
        expect(panels, hasLength(1));
        expect(panels.single.level, 0);
        expect(panels.single.points, hasLength(4));
        expect(trackPanels(pts, null).single.level, isNull);
      },
    );
  });

  group('the share card', () {
    testWidgets('draws the same drawing, only when ticked (off by default)', (
      tester,
    ) async {
      await view(tester, const Size(1200, 2200));
      final h = harness(language: AppLanguage.en);
      await tester.pumpWidget(
        h.app(
          home: ShareCardScreen(game(plan: keptPlan()), track: planWalk()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('card-track')), findsNothing);
      await tester.tap(find.byKey(const Key('share-track')));
      await tester.pumpAndSettle();
      final layer = tester.widget<CardTrackLayer>(find.byType(CardTrackLayer));
      expect(layer.plan!.features, hasLength(5));
    });

    testWidgets('without a kept plan the layer is the track alone', (
      tester,
    ) async {
      await view(tester, const Size(1200, 2200));
      final h = harness(language: AppLanguage.en);
      await tester.pumpWidget(
        h.app(home: ShareCardScreen(game(), track: planWalk())),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('share-track')));
      await tester.pumpAndSettle();
      expect(
        tester.widget<CardTrackLayer>(find.byType(CardTrackLayer)).plan,
        isNull,
      );
    });
  });

  group('the upload and the exports', () {
    test('GPX and CSV are the same with or without the plan', () {
      final a = game(), b = game(plan: keptPlan(second: true));
      expect(
        gpxText(b, track: b.trackPoints),
        gpxText(a, track: a.trackPoints),
      );
      expect(
        csvText(b, track: b.trackPoints),
        csvText(a, track: a.trackPoints),
      );
    });

    test('the upload body never carries the plan', () {
      final plain = buildSessionBody(game());
      final withPlan = buildSessionBody(game(plan: keptPlan(second: true)));
      expect(jsonEncode(withPlan), jsonEncode(plain));
      final text = jsonEncode(withPlan);
      for (final bad in [
        'plan',
        'features',
        'boundary',
        'geo',
        '"lat"',
        '"lon"',
      ]) {
        expect(text.contains(bad), isFalse, reason: bad);
      }
    });
  });
}
