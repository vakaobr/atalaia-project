// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

// The timer on the deploy screen (draft RFC "player profile, game session
// and after-action", increment 3; decisions PRF-11, PRF-12, PRF-13): the
// countdown after Hit, where its time is said to come from, the player's own
// time, the buzzes, what stops it, and that none of it reaches the field.

import 'package:atalaia_app/l10n/strings.dart';
import 'package:atalaia_app/player/field_feed.dart';
import 'package:atalaia_app/player/player_screens.dart';
import 'package:atalaia_app/session/deploy_screen.dart';
import 'package:atalaia_app/storage/app_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/session_fixtures.dart';
import 'deploy_sends_nothing_test.dart' show ForbiddenField, ForbiddenSite;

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

String textOf(WidgetTester tester, String key) =>
    tester.widget<Text>(find.byKey(Key(key))).data!;

Iterable<String> vibrations(Harness h) =>
    h.device.calls.where((c) => c.startsWith('vibrate'));

void main() {
  group('by hand, with only the player\'s own time', () {
    testWidgets('Hit starts it, buzzes at 10 s and at zero, says whose time '
        'it is', (tester) async {
      await tall(tester);
      final clock = Clock();
      final h = harness(
        language: AppLanguage.en,
        settings: AppSettings()..timerBleedOutS = 30,
      );
      await tester.pumpWidget(h.app(home: DeployScreen(now: clock.call)));
      await tester.pumpAndSettle();
      await tapKey(tester, 'deploy-start');
      // before a hit: the plan, no countdown
      expect(find.byKey(const Key('timer-clock')), findsNothing);
      expect(textOf(tester, 'timer-headline'), s.t('timer.idle'));
      await tapKey(tester, 'deploy-self-hit');
      expect(textOf(tester, 'timer-clock'), '0:30');
      expect(
        textOf(tester, 'timer-source'),
        s.t('timer.from', {'time': '0:30', 'source': s.t('timer.src_player')}),
      );
      expect(textOf(tester, 'timer-headline'), s.t('timer.bleed'));
      expect(textOf(tester, 'timer-advice'), s.t('timer.advice'));
      expect(vibrations(h), isEmpty);

      clock.advance(const Duration(seconds: 20));
      await tester.pump(const Duration(seconds: 1));
      expect(textOf(tester, 'timer-clock'), '0:10');
      expect(vibrations(h), ['vibrate [0, 200, 120, 200]']);
      clock.advance(const Duration(seconds: 10));
      await tester.pump(const Duration(seconds: 1));
      expect(find.byKey(const Key('timer-clock')), findsNothing);
      expect(textOf(tester, 'timer-headline'), s.t('timer.over_bleed'));
      expect(vibrations(h), [
        'vibrate [0, 200, 120, 200]',
        'vibrate [0, 600, 300, 600]',
      ]);
      clock.advance(const Duration(seconds: 5));
      await tester.pump(const Duration(seconds: 1));
      expect(vibrations(h).length, 2);
    });

    testWidgets('the player\'s Healed stops it and says it was the player\'s '
        'own tap', (tester) async {
      await tall(tester);
      final clock = Clock();
      final h = harness(language: AppLanguage.en);
      await tester.pumpWidget(h.app(home: DeployScreen(now: clock.call)));
      await tester.pumpAndSettle();
      await tapKey(tester, 'deploy-start');
      await tapKey(tester, 'deploy-self-hit');
      expect(textOf(tester, 'timer-clock'), '5:00');
      await tapKey(tester, 'deploy-self-healed');
      expect(find.byKey(const Key('timer-clock')), findsNothing);
      expect(textOf(tester, 'timer-headline'), s.t('timer.self_heal'));
    });

    testWidgets('the player sets their own time; 0, 1801 and text are '
        'refused', (tester) async {
      await tall(tester);
      final clock = Clock();
      final h = harness(language: AppLanguage.en);
      await tester.pumpWidget(h.app(home: DeployScreen(now: clock.call)));
      await tester.pumpAndSettle();
      await tapKey(tester, 'deploy-start');
      expect(find.text(s.t('timer.own_set', {'time': '5:00'})), findsOneWidget);
      for (final bad in ['0', '1801', 'x']) {
        await tapKey(tester, 'timer-own');
        await tester.enterText(find.byKey(const Key('timer-own-field')), bad);
        await tester.tap(find.text(s.t('common.save')));
        await tester.pumpAndSettle();
        expect(find.text(s.t('timer.own_bad')), findsOneWidget, reason: bad);
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
      }
      expect(h.settings.timerBleedOutS, 300);
      await tapKey(tester, 'timer-own');
      await tester.enterText(find.byKey(const Key('timer-own-field')), '120');
      await tester.tap(find.text(s.t('common.save')));
      await tester.pumpAndSettle();
      expect(h.settings.timerBleedOutS, 120);
      expect(find.text(s.t('timer.own_set', {'time': '2:00'})), findsOneWidget);
      await tapKey(tester, 'deploy-self-hit');
      expect(textOf(tester, 'timer-clock'), '2:00');
    });

    testWidgets('with the buzzes off the phone does not vibrate', (
      tester,
    ) async {
      await tall(tester);
      final clock = Clock();
      final h = harness(
        language: AppLanguage.en,
        settings: AppSettings()
          ..timerBleedOutS = 15
          ..vibrateOnEvents = false,
      );
      await tester.pumpWidget(h.app(home: DeployScreen(now: clock.call)));
      await tester.pumpAndSettle();
      await tapKey(tester, 'deploy-start');
      await tapKey(tester, 'deploy-self-hit');
      clock.advance(const Duration(seconds: 20));
      await tester.pump(const Duration(seconds: 1));
      expect(textOf(tester, 'timer-headline'), s.t('timer.over_bleed'));
      expect(vibrations(h), isEmpty);
    });
  });

  group('in the player view, from the game and the field', () {
    Future<FieldFeed> open(
      WidgetTester tester, {
      Map<String, Object?>? params,
      Map<String, Object?>? houseRules,
    }) async {
      await tall(tester);
      final feed = playerFeed(
        me: {
          'player_id': 'p1',
          'role': 'player',
          'team': 'red',
          'house_rules': ?houseRules,
        },
        params: params,
      );
      addTearDown(feed.dispose);
      final h = harness(language: AppLanguage.en);
      await tester.pumpWidget(
        h.app(
          home: PlayerScreen(link: feed.link, feed: feed),
        ),
      );
      await tester.pumpAndSettle();
      await tapKey(tester, 'player-deploy');
      return feed;
    }

    testWidgets(
      'the field\'s house rule is the time, said to be the field\'s',
      (tester) async {
        await open(tester, houseRules: {'bleed_out_s': 420});
        await tapKey(tester, 'deploy-self-hit');
        expect(textOf(tester, 'timer-clock'), '7:00');
        expect(
          textOf(tester, 'timer-source'),
          s.t('timer.from', {'time': '7:00', 'source': s.t('timer.src_field')}),
        );
      },
    );

    testWidgets('the game\'s bleed_out_s beats the field\'s rule', (
      tester,
    ) async {
      await open(
        tester,
        params: {'bleed_out_s': 90},
        houseRules: {'bleed_out_s': 420},
      );
      await tapKey(tester, 'deploy-self-hit');
      expect(textOf(tester, 'timer-clock'), '1:30');
      expect(
        textOf(tester, 'timer-source'),
        s.t('timer.from', {'time': '1:30', 'source': s.t('timer.src_game')}),
      );
    });

    testWidgets('a house rule out of range is ignored', (tester) async {
      await open(tester, houseRules: {'bleed_out_s': 5000});
      await tapKey(tester, 'deploy-self-hit');
      expect(
        textOf(tester, 'timer-source'),
        s.t('timer.from', {'time': '5:00', 'source': s.t('timer.src_player')}),
      );
    });

    testWidgets('Respawn and Lives: the respawn wait counts', (tester) async {
      await open(tester, params: {'respawn_cooldown_s': 45, 'lives': 3});
      await tapKey(tester, 'deploy-self-hit');
      expect(textOf(tester, 'timer-clock'), '0:45');
      expect(textOf(tester, 'timer-headline'), s.t('timer.respawn'));
      expect(find.byKey(const Key('timer-heal-hold')), findsNothing);
    });

    testWidgets('Medic Kit: its hold, its wait and the heals left; a heal the '
        'game records stops the timer', (tester) async {
      final feed = await open(
        tester,
        params: {
          'heal_hold_s': 10,
          'cooldown_s': 60,
          'max_heals_per_player': 2,
          'respawn_cooldown_s': 30,
        },
        houseRules: {'bleed_out_s': 300},
      );
      await tapKey(tester, 'deploy-self-hit');
      expect(textOf(tester, 'timer-clock'), '5:00');
      expect(
        textOf(tester, 'timer-heal-hold'),
        s.t('timer.heal_hold', {'time': '0:10'}),
      );
      expect(
        textOf(tester, 'timer-heal-wait'),
        s.t('timer.heal_wait', {'time': '1:00'}),
      );
      expect(
        textOf(tester, 'timer-then-respawn'),
        s.t('timer.then_respawn', {'time': '0:30'}),
      );
      expect(
        textOf(tester, 'timer-heals-left'),
        s.t('timer.heals_left', {'n': 2}),
      );
      // another player's heal does not stop it
      liveEvent(
        feed,
        wireEvent(
          'medic.heal',
          t: 650000,
          data: {'player': 'p2', 'player_heals_used': 1},
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('timer-clock')), findsOneWidget);
      // this player's heal does, and the heals left follow
      liveEvent(
        feed,
        wireEvent(
          'medic.heal',
          t: 660000,
          data: {'player': 'p1', 'remaining': 3, 'player_heals_used': 1},
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('timer-clock')), findsNothing);
      expect(textOf(tester, 'timer-headline'), s.t('timer.stopped_heal'));
      expect(
        textOf(tester, 'timer-heals-left'),
        s.t('timer.heals_left', {'n': 1}),
      );
    });

    testWidgets('a respawn the game records stops it', (tester) async {
      final feed = await open(tester, params: {'respawn_cooldown_s': 45});
      await tapKey(tester, 'deploy-self-hit');
      liveEvent(
        feed,
        wireEvent(
          'player.respawn',
          t: 700000,
          data: {'player': 'p1', 'lives_left': 2},
        ),
      );
      await tester.pumpAndSettle();
      expect(textOf(tester, 'timer-headline'), s.t('timer.stopped_respawn'));
    });

    testWidgets('no heals left is said', (tester) async {
      final feed = await open(
        tester,
        params: {'heal_hold_s': 10, 'max_heals_per_player': 1},
      );
      liveEvent(
        feed,
        wireEvent(
          'medic.heal',
          t: 650000,
          data: {'player': 'p1', 'player_heals_used': 1},
        ),
      );
      await tester.pumpAndSettle();
      await tapKey(tester, 'deploy-self-hit');
      expect(textOf(tester, 'timer-heals-left'), s.t('timer.heals_none'));
    });
  });

  testWidgets('the timer, its time and its buzzes send nothing (PRF-13)', (
    tester,
  ) async {
    await tall(tester);
    final clock = Clock();
    final field = ForbiddenField();
    final h = harness(
      language: AppLanguage.en,
      settings: AppSettings()..timerBleedOutS = 20,
      fieldHttp: (_) => field,
      siteHttp: (_) => ForbiddenSite(),
    );
    await tester.pumpWidget(h.app(home: DeployScreen(now: clock.call)));
    await tester.pumpAndSettle();
    await tapKey(tester, 'deploy-start');
    await tapKey(tester, 'deploy-self-hit');
    await tapKey(tester, 'timer-own');
    await tester.enterText(find.byKey(const Key('timer-own-field')), '40');
    await tester.tap(find.text(s.t('common.save')));
    await tester.pumpAndSettle();
    clock.advance(const Duration(seconds: 35));
    await tester.pump(const Duration(seconds: 1));
    clock.advance(const Duration(seconds: 10));
    await tester.pump(const Duration(seconds: 1));
    await tapKey(tester, 'deploy-self-respawned');
    expect(vibrations(h), isNotEmpty, reason: 'it buzzed: on the phone only');
    expect(field.calls, isEmpty);
    expect(h.controllerRuns, isEmpty);
    expect(h.controllerBoots, isEmpty);
  });
}
