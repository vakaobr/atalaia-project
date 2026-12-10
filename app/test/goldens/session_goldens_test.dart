// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

// The deploy screen and "My sessions" in the app's four languages, on a
// 360x780 phone (draft RFC "player profile, game session and after-action",
// increment 2): a game in progress with what the game recorded (a box icon
// and a solid bar) beside what the player noted (a hand, a dashed frame and
// the words "self-reported"), a session started by hand, and the sessions
// list. Drawn with Roboto, as on Android.

@Tags(['golden'])
library;

import 'package:atalaia_app/checkin/my_replicas.dart';
import 'package:atalaia_app/l10n/strings.dart';
import 'package:atalaia_app/session/after_action_screen.dart';
import 'package:atalaia_app/session/deploy_screen.dart';
import 'package:atalaia_app/session/session_model.dart';
import 'package:atalaia_app/session/session_recorder.dart';
import 'package:atalaia_app/session/sessions_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../position/track_recorder_test.dart' show FakeLocation;
import '../support/app_harness.dart';
import '../support/plan_fixtures.dart';
import '../support/session_fixtures.dart';

Future<void> phone(WidgetTester tester, {double height = 780}) async {
  tester.view.physicalSize = Size(360, height);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<void> snap(WidgetTester tester, String name, AppLanguage lang) =>
    expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('images/session/${name}_${lang.code}.png'),
    );

void main() {
  testWidgets('after-action, the track over a plan with two levels (en)', (
    tester,
  ) async {
    await phone(tester, height: 2300);
    final h = harness(language: AppLanguage.en);
    final at = t0.millisecondsSinceEpoch;
    final session = GameSession(
      id: '00000000-0000-4000-8000-000000000006',
      startedAtMs: at,
      endedAtMs: at + 23 * 60000 + 5000,
      fieldId: 'f1',
      gameId: 7,
      gameName: 'Domingo',
      team: 'red',
      trackOn: true,
      track: [...planWalk(n: 30), ...planWalk(n: 14, level: 1, from: 400000)],
      plan: keptPlan(second: true),
    );
    await tester.pumpWidget(
      h.app(home: AfterActionScreen(session, findHistory: (_) async => null)),
    );
    await tester.pumpAndSettle();
    await snap(tester, 'after_action_track_levels', AppLanguage.en);
  });

  for (final lang in AppLanguage.values) {
    testWidgets('deploy, a game in progress (${lang.code})', (tester) async {
      // taller than a phone, to show the whole timeline
      await phone(tester, height: 1500);
      final clock = Clock();
      final h = harness(language: lang);
      await h.services.checkins.saveReplica(
        MyReplica(
          id: '6f1d2a3b-4c5d-4e6f-8a9b-0c1d2e3f4a5b',
          type: 'aeg',
          replicaClass: 'rifle',
          makeModel: 'Tokyo Marui M4',
          nickname: 'Rex',
          loadouts: [Loadout(id: 'cqb', name: 'CQB', context: 'cqb')],
        ),
      );
      final feed = playerFeed(
        clock: clock,
        events: [
          wireEvent(
            'player.respawn',
            t: 540000,
            data: {'player': 'p1', 'lives_left': 2},
          ),
          wireEvent('zone.captured', t: 580000, team: 'red'),
          wireEvent(
            'medic.heal',
            t: 600000,
            data: {'player': 'p1', 'remaining': 2},
          ),
        ],
      );
      addTearDown(feed.dispose);
      final rec = SessionRecorder(
        h.services.sessions,
        now: clock.call,
        newId: () => '00000000-0000-4000-8000-000000000001',
      );
      addTearDown(rec.dispose);
      rec.attach(feed, fieldId: 'f1');
      feed.onMessage({'type': 'noop'});
      await tester.pump();
      await tester.pump();
      rec.setKit(
        const SessionKit(
          replicaId: '6f1d2a3b-4c5d-4e6f-8a9b-0c1d2e3f4a5b',
          replicaName: 'Rex',
          loadoutId: 'cqb',
          loadoutName: 'CQB',
        ),
      );
      clock.advance(const Duration(seconds: 20));
      rec.addSelf('hit');
      clock.advance(const Duration(seconds: 15));
      rec.addSelf('kill');
      clock.advance(const Duration(seconds: 30));
      rec.addSelf('note', note: 'Low on mags');
      await tester.pumpWidget(
        h.app(
          home: DeployScreen(recorder: rec, feed: feed, now: clock.call),
        ),
      );
      await tester.pumpAndSettle();
      await snap(tester, 'deploy', lang);
    });

    testWidgets('deploy, the timer with the field\'s rule and a medic kit '
        '(${lang.code})', (tester) async {
      // increment 3 (PRF-11, PRF-12): the countdown after a hit, its time
      // from the field's house rule, the Medic Kit's times and heals left
      await phone(tester, height: 1100);
      final clock = Clock();
      final h = harness(language: lang);
      final feed = playerFeed(
        clock: clock,
        me: const {
          'player_id': 'p1',
          'role': 'player',
          'team': 'red',
          'house_rules': {'bleed_out_s': 420},
        },
        params: const {
          'heal_hold_s': 10,
          'cooldown_s': 60,
          'max_heals_per_player': 2,
          'respawn_cooldown_s': 30,
        },
        events: [
          wireEvent(
            'medic.heal',
            t: 500000,
            data: {'player': 'p1', 'remaining': 3, 'player_heals_used': 1},
          ),
        ],
      );
      addTearDown(feed.dispose);
      final rec = SessionRecorder(
        h.services.sessions,
        now: clock.call,
        newId: () => '00000000-0000-4000-8000-000000000002',
      );
      addTearDown(rec.dispose);
      rec.attach(feed, fieldId: 'f1');
      feed.onMessage({'type': 'noop'});
      await tester.pump();
      await tester.pump();
      clock.advance(const Duration(seconds: 20));
      rec.addSelf('hit');
      clock.advance(const Duration(seconds: 95));
      await tester.pumpWidget(
        h.app(
          home: DeployScreen(recorder: rec, feed: feed, now: clock.call),
        ),
      );
      await tester.pumpAndSettle();
      await snap(tester, 'deploy_timer', lang);
    });

    testWidgets('deploy by hand, before the start (${lang.code})', (
      tester,
    ) async {
      await phone(tester);
      final h = harness(language: lang);
      await tester.pumpWidget(h.app(home: const DeployScreen()));
      await tester.pumpAndSettle();
      await snap(tester, 'deploy_manual', lang);
    });

    testWidgets('after-action, a finished game (${lang.code})', (tester) async {
      // increment 6 (PRF-18): the summary, the recorded counts apart from
      // the self-reported ones, and the one timeline; the link to the
      // account's history shown as when the site server has the game
      await phone(tester, height: 1500);
      final h = harness(language: lang);
      final at = t0.millisecondsSinceEpoch;
      final session = GameSession(
        id: '00000000-0000-4000-8000-000000000003',
        startedAtMs: at,
        endedAtMs: at + 23 * 60000 + 5000,
        fieldId: 'f1',
        gameId: 7,
        gameName: 'Domingo',
        modeId: 'org.atalaia.domination',
        team: 'red',
        kit: const SessionKit(
          replicaId: 'r1',
          replicaName: 'Rex',
          loadoutName: 'CQB',
        ),
        totals: {'red': 120, 'blue': 90},
        entries: [
          SessionEntry(
            kind: EntryKind.recorded,
            type: 'player.respawn',
            atMs: at + 540000,
            gameMs: 540000,
            data: const {'player': 'p1', 'lives_left': 2},
          ),
          SessionEntry(
            kind: EntryKind.self,
            type: 'hit',
            atMs: at + 530000,
            gameMs: 530000,
          ),
          SessionEntry(
            kind: EntryKind.recorded,
            type: 'medic.heal',
            atMs: at + 600000,
            gameMs: 600000,
            data: const {'player': 'p1', 'remaining': 2},
          ),
          SessionEntry(
            kind: EntryKind.self,
            type: 'note',
            atMs: at + 900000,
            gameMs: 900000,
            note: 'Low on mags',
          ),
        ],
      );
      await tester.pumpWidget(
        h.app(
          home: AfterActionScreen(
            session,
            findHistory: (_) async =>
                (_) => const SizedBox(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await snap(tester, 'after_action', lang);
    });

    testWidgets('after-action with the player\'s own track (${lang.code})', (
      tester,
    ) async {
      // increment 5 (PRF-15): the track alone (a session with no plan kept), the points indoors by beacon and room in the timeline
      await phone(tester, height: 1700);
      final h = harness(language: lang);
      final at = t0.millisecondsSinceEpoch;
      final track = <TrackPoint>[
        for (var i = 0; i < 40; i++)
          TrackPoint(
            tMs: at + 10000 * i,
            lat: 38.7000 + 0.00004 * i + 0.00012 * (i % 7 == 3 ? 1 : 0),
            lon: -9.1500 + 0.00006 * i - 0.00004 * (i % 5),
            accuracyM: 4,
          ),
        TrackPoint(tMs: at + 410000, beaconId: '1:2', room: 'Barracks'),
        TrackPoint(tMs: at + 420000, beaconId: '1:2', room: 'Barracks'),
        for (var i = 0; i < 10; i++)
          TrackPoint(
            tMs: at + 430000 + 10000 * i,
            lat: 38.7016 - 0.00005 * i,
            lon: -9.1476 + 0.00003 * i,
            accuracyM: 5,
          ),
      ];
      final session = GameSession(
        id: '00000000-0000-4000-8000-000000000004',
        startedAtMs: at,
        endedAtMs: at + 23 * 60000 + 5000,
        fieldId: 'f1',
        gameId: 7,
        gameName: 'Domingo',
        team: 'red',
        trackOn: true,
        track: track,
        entries: [
          SessionEntry(kind: EntryKind.self, type: 'hit', atMs: at + 300000),
        ],
      );
      await tester.pumpWidget(
        h.app(home: AfterActionScreen(session, findHistory: (_) async => null)),
      );
      await tester.pumpAndSettle();
      await snap(tester, 'after_action_track', lang);
    });

    testWidgets(
      'after-action with the track over the kept plan (${lang.code})',
      (tester) async {
        // the plan snapshot (decisions PLN-*): areas, the boundary, a circle
        // and pins under the track, one level
        await phone(tester, height: 1700);
        final h = harness(language: lang);
        final at = t0.millisecondsSinceEpoch;
        final session = GameSession(
          id: '00000000-0000-4000-8000-000000000005',
          startedAtMs: at,
          endedAtMs: at + 23 * 60000 + 5000,
          fieldId: 'f1',
          gameId: 7,
          gameName: 'Domingo',
          team: 'red',
          trackOn: true,
          track: planWalk(),
          plan: keptPlan(),
          entries: [
            SessionEntry(kind: EntryKind.self, type: 'hit', atMs: at + 300000),
          ],
        );
        await tester.pumpWidget(
          h.app(
            home: AfterActionScreen(session, findHistory: (_) async => null),
          ),
        );
        await tester.pumpAndSettle();
        await snap(tester, 'after_action_track_plan', lang);
      },
    );
    testWidgets('deploy by hand, the track switch (${lang.code})', (
      tester,
    ) async {
      await phone(tester, height: 1000);
      final h = harness(language: lang, location: FakeLocation());
      // A fixed clock: the elapsed time on screen must not depend on the machine's speed.
      final clock = Clock();
      await tester.pumpWidget(h.app(home: DeployScreen(now: clock.call)));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('deploy-start')));
      await tester.pumpAndSettle();
      await snap(tester, 'deploy_manual_track', lang);
    });

    testWidgets('my sessions (${lang.code})', (tester) async {
      await phone(tester);
      final h = harness(language: lang);
      final base = t0.millisecondsSinceEpoch;
      const rec = SessionEntry(
        kind: EntryKind.recorded,
        type: 'medic.heal',
        atMs: 1,
        gameMs: 1200,
      );
      const self = SessionEntry(kind: EntryKind.self, type: 'hit', atMs: 2);
      await h.services.sessions.save(
        GameSession(
          id: '11111111-1111-4111-8111-111111111111',
          startedAtMs: base,
          endedAtMs: base + 3600000,
          fieldId: 'f1',
          gameId: 7,
          gameName: 'Domingo',
          entries: [rec, rec, self, self, self],
        ),
      );
      await h.services.sessions.save(
        GameSession(
          id: '22222222-2222-4222-8222-222222222222',
          startedAtMs: base + 7 * 86400000,
          manual: true,
          gameName: 'Quarry',
          entries: [self, self],
        ),
      );
      await tester.pumpWidget(h.app(home: const SessionsScreen()));
      await tester.pumpAndSettle();
      await snap(tester, 'sessions', lang);
    });

    // increment 10 (PRF-16, PRF-21): the "My account" block, with the upload
    // states kept in the store so that no clock but the fixed one is read
    for (final state in ['waiting', 'done']) {
      testWidgets('after-action, upload $state (${lang.code})', (tester) async {
        await phone(tester, height: 1900);
        final h = harness(language: lang);
        final at = t0.millisecondsSinceEpoch;
        const sid = '00000000-0000-4000-8000-000000000005';
        final session = GameSession(
          id: sid,
          startedAtMs: at,
          endedAtMs: at + 23 * 60000 + 5000,
          fieldId: 'f1',
          gameId: 7,
          gameName: 'Domingo',
          team: 'red',
          trackOn: true,
          track: [
            for (var i = 0; i < 4; i++)
              TrackPoint(
                tMs: at + 5000 * i,
                lat: 38.7 + 1e-4 * i,
                lon: -9.1,
                accuracyM: 4,
              ),
          ],
          entries: [
            SessionEntry(kind: EntryKind.self, type: 'hit', atMs: at + 300000),
          ],
        );
        await h.services.sessions.save(session);
        if (state == 'waiting') {
          await h.store.saveList('session_upload_queue', [
            {
              'id': sid,
              'kind': 'session',
              'site': 'https://campo.example.pt',
              'attempts': 1,
              'next_ms': at + 86400000 * 365,
            },
          ]);
        } else {
          await h.store.saveList('session_uploads', [
            {
              'id': sid,
              'site': 'https://campo.example.pt',
              'server_id': 'srv-1',
              'uploaded_at': at + 30 * 60000,
              'matched': false,
              'expires_at': '2027-12-10T15:23:05+00:00',
            },
          ]);
        }
        await tester.pumpWidget(
          h.app(
            home: AfterActionScreen(session, findHistory: (_) async => null),
          ),
        );
        await tester.pumpAndSettle();
        await tester.drag(find.byType(Scrollable).first, const Offset(0, -700));
        await tester.pumpAndSettle();
        await snap(tester, 'after_action_upload_$state', lang);
      });
    }
  }
}
