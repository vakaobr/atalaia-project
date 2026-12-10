// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

// The deploy screen and "My sessions" (draft RFC "player profile, game
// session and after-action", increment 2): a session starts by itself in the
// player view, or by hand with no field; the buttons, the undo, the replica
// and loadout from the arsenal; recorded entries drawn differently from
// self-reported ones (PRF-1); recording with the phone locked through the
// Android foreground service (PRF-14); and the sessions list with its keep
// time.

import 'package:atalaia_app/checkin/my_replicas.dart';
import 'package:atalaia_app/l10n/strings.dart';
import 'package:atalaia_app/player/field_feed.dart';
import 'package:atalaia_app/player/player_screens.dart';
import 'package:atalaia_app/session/deploy_screen.dart';
import 'package:atalaia_app/session/session_model.dart';
import 'package:atalaia_app/session/sessions_screen.dart';
import 'package:atalaia_app/storage/app_store.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/session_fixtures.dart';

const s = Strings(AppLanguage.en);

Future<void> tapKey(WidgetTester tester, String key) async {
  await tester.ensureVisible(find.byKey(Key(key)));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(Key(key)));
  await tester.pumpAndSettle();
}

Future<void> tall(WidgetTester tester) async {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

MyReplica rex() => MyReplica(
  id: '6f1d2a3b-4c5d-4e6f-8a9b-0c1d2e3f4a5b',
  type: 'aeg',
  replicaClass: 'rifle',
  makeModel: 'Tokyo Marui M4',
  nickname: 'Rex',
  loadouts: [
    Loadout(id: 'cqb', name: 'CQB', context: 'cqb', bbWeightG: 0.20),
    Loadout(id: 'woods', name: 'Woods', context: 'outdoor', bbWeightG: 0.30),
  ],
);

void main() {
  group('by hand, with no field', () {
    testWidgets('the player start screen offers it and the sessions list', (
      tester,
    ) async {
      await tall(tester);
      final h = harness(language: AppLanguage.en);
      await tester.pumpWidget(h.app(home: const PlayerStartScreen()));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('player-deploy-manual')), findsOneWidget);
      expect(find.byKey(const Key('player-sessions')), findsOneWidget);
      await tapKey(tester, 'player-deploy-manual');
      expect(find.byKey(const Key('deploy-start')), findsOneWidget);
      expect(find.text(s.t('deploy.manual_intro')), findsOneWidget);
      // the private notice is there before anything is tapped
      expect(find.byKey(const Key('deploy-private')), findsOneWidget);
      expect(find.byKey(const Key('deploy-self-hit')), findsNothing);
    });

    testWidgets('start, note, undo, end; it is saved on the phone', (
      tester,
    ) async {
      await tall(tester);
      final clock = Clock();
      final h = harness(language: AppLanguage.en);
      await h.services.checkins.saveReplica(rex());
      await tester.pumpWidget(h.app(home: DeployScreen(now: clock.call)));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('deploy-name')), 'Quarry');
      await tapKey(tester, 'deploy-start');
      expect(find.byKey(const Key('deploy-game')), findsOneWidget);
      expect(find.text('Quarry'), findsOneWidget);
      expect(find.byKey(const Key('deploy-empty')), findsOneWidget);

      await tapKey(tester, 'deploy-self-hit');
      expect(find.byKey(const Key('deploy-entry-0')), findsOneWidget);
      expect(find.byKey(const Key('entry-icon-self')), findsOneWidget);
      expect(find.byKey(const Key('entry-icon-recorded')), findsNothing);
      expect(find.text(s.t('deploy.kind_self')), findsOneWidget);
      expect(find.byKey(const Key('deploy-undo')), findsOneWidget);

      await tapKey(tester, 'deploy-self-healed');
      await tapKey(tester, 'deploy-self-note');
      await tester.enterText(find.byKey(const Key('deploy-note-text')), '  ');
      await tapKey(tester, 'deploy-note-save');
      expect(find.text(s.t('deploy.note_empty')), findsOneWidget);
      await tapKey(tester, 'deploy-self-note');
      await tester.enterText(
        find.byKey(const Key('deploy-note-text')),
        'ankle',
      );
      await tapKey(tester, 'deploy-note-save');
      expect(find.text('Note: ankle'), findsOneWidget);
      expect(
        find.text(s.t('deploy.counts', {'recorded': 0, 'self': 3})),
        findsOneWidget,
      );

      await tapKey(tester, 'deploy-undo'); // the note goes
      expect(find.text('Note: ankle'), findsNothing);
      clock.advance(const Duration(seconds: 11));
      await tester.pump(const Duration(seconds: 1));
      expect(find.byKey(const Key('deploy-undo')), findsNothing);

      await tapKey(tester, 'deploy-end'); // by hand: no game running to ask
      expect(find.text(s.t('deploy.ended')), findsWidgets);
      expect(find.byKey(const Key('deploy-self-hit')), findsNothing);
      // the after-action takes the screen when it ends
      expect(find.byKey(const Key('aar-game')), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      final saved = h.services.sessions.summaries;
      expect(saved.single.gameName, 'Quarry');
      expect(saved.single.self, 2);
      expect(saved.single.ended, isTrue);
    });

    testWidgets('the replica and loadout come from the arsenal and are kept', (
      tester,
    ) async {
      await tall(tester);
      final h = harness(language: AppLanguage.en);
      await h.services.checkins.saveReplica(rex());
      await tester.pumpWidget(h.app(home: const DeployScreen()));
      await tester.pumpAndSettle();
      await tapKey(tester, 'deploy-start');
      expect(find.byKey(const Key('deploy-kit-loadout')), findsNothing);
      await tester.tap(find.byKey(const Key('deploy-kit-replica')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Rex').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('deploy-kit-loadout')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Woods').last);
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      final id = h.services.sessions.summaries.single.id;
      final back = await h.services.sessions.open(id);
      expect(back!.kit!.replicaName, 'Rex');
      expect(back.kit!.loadoutId, 'woods');
      expect(back.kit!.loadoutName, 'Woods');
    });

    testWidgets('with no replicas it says where to add them', (tester) async {
      await tall(tester);
      final h = harness(language: AppLanguage.en);
      await tester.pumpWidget(h.app(home: const DeployScreen()));
      await tester.pumpAndSettle();
      await tapKey(tester, 'deploy-start');
      expect(find.byKey(const Key('deploy-kit-empty')), findsOneWidget);
    });

    testWidgets('the screen stays on only while the player chooses', (
      tester,
    ) async {
      await tall(tester);
      final h = harness(language: AppLanguage.en);
      await tester.pumpWidget(h.app(home: const DeployScreen()));
      await tester.pumpAndSettle();
      await tapKey(tester, 'deploy-start');
      expect(h.device.calls.where((c) => c.contains('keepScreenOn')), isEmpty);
      await tapKey(tester, 'deploy-screen-on');
      expect(h.device.calls, contains('keepScreenOn true'));
      await tester.pumpWidget(const SizedBox());
      expect(h.device.calls.last, 'keepScreenOn false');
    });

    testWidgets('the background line says what each platform does (PRF-14)', (
      tester,
    ) async {
      await tall(tester);
      for (final (platform, key) in [
        (TargetPlatform.android, 'deploy.background_android'),
        (TargetPlatform.iOS, 'deploy.background_ios'),
      ]) {
        debugDefaultTargetPlatformOverride = platform;
        final h = harness(language: AppLanguage.en);
        await tester.pumpWidget(h.app(home: const DeployScreen()));
        await tester.pumpAndSettle();
        await tapKey(tester, 'deploy-start');
        expect(find.text(s.t(key)), findsOneWidget, reason: '$platform');
        await tester.pumpWidget(const SizedBox());
      }
      debugDefaultTargetPlatformOverride = null;
    });
  });

  group('in the player view', () {
    Future<(Harness, FieldFeedHolder)> open(
      WidgetTester tester, {
      String state = 'running',
      bool buzz = true,
    }) async {
      await tall(tester);
      final clock = Clock();
      final feed = playerFeed(clock: clock, state: state);
      addTearDown(feed.dispose);
      final h = harness(
        language: AppLanguage.en,
        settings: AppSettings()..vibrateOnEvents = buzz,
      );
      await tester.pumpWidget(
        h.app(
          home: PlayerScreen(link: feed.link, feed: feed),
        ),
      );
      await tester.pumpAndSettle();
      return (h, FieldFeedHolder(feed, clock));
    }

    testWidgets('a running game starts the session by itself', (tester) async {
      final (h, f) = await open(tester);
      expect(find.byKey(const Key('player-deploy')), findsOneWidget);
      expect(find.text(s.t('deploy.card_recording', {'n': 0})), findsOneWidget);
      expect(h.services.sessions.summaries.single.gameId, 7);
      // a recorded event arrives and is shown on the deploy screen, apart
      liveEvent(
        f.feed,
        wireEvent('medic.heal', t: 700000, data: {'player': 'p1'}),
      );
      await tester.pumpAndSettle();
      await tapKey(tester, 'player-deploy');
      expect(find.byKey(const Key('entry-icon-recorded')), findsOneWidget);
      await tapKey(tester, 'deploy-self-hit');
      expect(find.byKey(const Key('entry-icon-self')), findsOneWidget);
      expect(find.text(s.t('deploy.kind_recorded')), findsOneWidget);
      expect(find.text(s.t('deploy.kind_self')), findsOneWidget);
      expect(
        find.text(s.t('deploy.counts', {'recorded': 1, 'self': 1})),
        findsOneWidget,
      );
    });

    testWidgets('a game not running yet waits; the card says it starts by '
        'itself', (tester) async {
      final (h, f) = await open(tester, state: 'ready');
      expect(h.services.sessions.summaries, isEmpty);
      await tapKey(tester, 'player-deploy');
      expect(find.byKey(const Key('deploy-waiting')), findsOneWidget);
      expect(find.text(s.t('deploy.waiting')), findsOneWidget);
      hello(
        f.feed,
        me: const {'player_id': 'p1', 'role': 'player', 'team': 'red'},
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('deploy-self-hit')), findsOneWidget);
    });

    testWidgets('ending the game ends the session', (tester) async {
      final (h, f) = await open(tester);
      hello(
        f.feed,
        state: 'ended',
        me: const {'player_id': 'p1', 'role': 'player', 'team': 'red'},
      );
      await tester.pumpAndSettle();
      expect(h.services.sessions.summaries.single.ended, isTrue);
      await tapKey(tester, 'player-deploy');
      expect(find.text(s.t('deploy.ended')), findsWidgets);
      expect(find.byKey(const Key('deploy-self-hit')), findsNothing);
      // the after-action takes the screen when it ends
      expect(find.byKey(const Key('aar-game')), findsOneWidget);
    });

    testWidgets('a locked phone keeps recording: the foreground service runs '
        'for the session even with the buzzes off (PRF-14)', (tester) async {
      final (h, _) = await open(tester, buzz: false);
      expect(
        h.foreground.calls,
        contains(
          'start ${s.t('player.session_title')} | ${s.t('player.session_text')}',
        ),
      );
      await tester.pumpWidget(const SizedBox());
      expect(h.foreground.calls.last, 'stop');
    });

    testWidgets('with the buzzes on the service keeps its buzz text', (
      tester,
    ) async {
      final (h, _) = await open(tester);
      expect(
        h.foreground.calls.where((c) => c.startsWith('start')).single,
        'start ${s.t('player.buzz_title')} | ${s.t('player.buzz_text')}',
      );
    });

    testWidgets('the service stops when the session ends', (tester) async {
      final (h, f) = await open(tester, buzz: false);
      hello(
        f.feed,
        state: 'ended',
        me: const {'player_id': 'p1', 'role': 'player', 'team': 'red'},
      );
      await tester.pumpAndSettle();
      expect(h.foreground.calls.last, 'stop');
    });

    testWidgets('no session, no service, with the buzzes off and no game', (
      tester,
    ) async {
      final (h, _) = await open(tester, state: 'ready', buzz: false);
      expect(h.foreground.calls, isEmpty);
    });
  });

  group('my sessions', () {
    Future<Harness> seeded(WidgetTester tester) async {
      await tall(tester);
      final h = harness(language: AppLanguage.en);
      for (final (id, name, started, ended) in [
        ('11111111-1111-4111-8111-111111111111', 'Domingo', 1000, 5000),
        ('22222222-2222-4222-8222-222222222222', 'Sábado', 9000, null),
      ]) {
        await h.services.sessions.save(
          GameSession(
            id: id,
            startedAtMs: started + t0.millisecondsSinceEpoch,
            endedAtMs: ended == null ? null : ended + t0.millisecondsSinceEpoch,
            fieldId: 'f1',
            gameId: started,
            gameName: name,
            entries: const [
              SessionEntry(
                kind: EntryKind.recorded,
                type: 'medic.heal',
                atMs: 1,
                gameMs: 1200,
                data: {'player': 'p1'},
              ),
              SessionEntry(kind: EntryKind.self, type: 'hit', atMs: 2),
            ],
          ),
        );
      }
      await tester.pumpWidget(h.app(home: const SessionsScreen()));
      await tester.pumpAndSettle();
      return h;
    }

    testWidgets('lists them newest first with their counts', (tester) async {
      await seeded(tester);
      expect(find.text('Domingo'), findsOneWidget);
      expect(find.text('Sábado'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Sábado')).dy,
        lessThan(tester.getTopLeft(find.text('Domingo')).dy),
      );
      expect(
        find.textContaining(
          s.t('deploy.counts', {'recorded': 1, 'self': 1}),
          findRichText: true,
        ),
        findsNWidgets(2),
      );
      expect(find.textContaining(s.t('deploy.not_ended')), findsOneWidget);
    });

    testWidgets('an ended session opens read only', (tester) async {
      await seeded(tester);
      await tester.tap(
        find.byKey(const Key('session-11111111-1111-4111-8111-111111111111')),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('entry-icon-recorded')), findsOneWidget);
      expect(find.byKey(const Key('entry-icon-self')), findsOneWidget);
      expect(find.byKey(const Key('deploy-self-hit')), findsNothing);
      expect(find.byKey(const Key('deploy-end')), findsNothing);
    });

    testWidgets('delete asks first, then removes it', (tester) async {
      final h = await seeded(tester);
      await tester.tap(
        find.byKey(
          const Key('session-delete-11111111-1111-4111-8111-111111111111'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(s.t('common.cancel')));
      await tester.pumpAndSettle();
      expect(h.services.sessions.summaries.length, 2);
      await tester.tap(
        find.byKey(
          const Key('session-delete-11111111-1111-4111-8111-111111111111'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('sessions-delete-yes')));
      await tester.pumpAndSettle();
      expect(h.services.sessions.summaries.single.gameName, 'Sábado');
      expect(find.text('Domingo'), findsNothing);
    });

    testWidgets('the keep time is chosen here and kept', (tester) async {
      final h = await seeded(tester);
      expect(find.text(s.t('sessions.keep_0')), findsOneWidget);
      await tester.tap(find.byKey(const Key('sessions-keep')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(s.t('sessions.keep_90')).last);
      await tester.pumpAndSettle();
      expect((await h.store.loadSettings()).sessionKeepDays, 90);
    });

    testWidgets('empty, it says so', (tester) async {
      await tall(tester);
      final h = harness(language: AppLanguage.en);
      await tester.pumpWidget(h.app(home: const SessionsScreen()));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sessions-none')), findsOneWidget);
    });
  });
}

class FieldFeedHolder {
  FieldFeedHolder(this.feed, this.clock);
  final FieldFeed feed;
  final Clock clock;
}
