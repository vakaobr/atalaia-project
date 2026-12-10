// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

// The deploy screen's timer (draft RFC "player profile, game session and
// after-action", increment 3; decisions PRF-11, PRF-12, PRF-13): where its
// times come from, in order (the game's own parameters, then bleed_out_s,
// then the field's house rule, then the player's own setting), the countdown
// after Hit, what stops it (a recorded respawn or heal naming the player, or
// the player's own tap) and the two buzzes.

import 'package:atalaia_app/session/session_model.dart';
import 'package:atalaia_app/session/session_timer.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/session_fixtures.dart';

SessionEntry hit(int atMs) =>
    SessionEntry(kind: EntryKind.self, type: 'hit', atMs: atMs);

SessionEntry self(String type, int atMs) =>
    SessionEntry(kind: EntryKind.self, type: type, atMs: atMs);

SessionEntry rec(String type, int atMs, Map<String, Object?> data) =>
    SessionEntry(kind: EntryKind.recorded, type: type, atMs: atMs, data: data);

TimerReading timer(
  List<SessionEntry> entries, {
  Map<String, Object?> params = const {},
  int? house,
  int own = 300,
  int now = 0,
  String? player = 'p1',
}) => computeTimer(
  entries: entries,
  playerId: player,
  params: params,
  houseBleedOutS: house,
  ownBleedOutS: own,
  nowMs: now,
);

void main() {
  group('where the times come from (PRF-11, PRF-12)', () {
    test('nothing from the game or the field: the player\'s own setting', () {
      final r = timer([hit(0)], own: 240, now: 1000);
      expect(r.kind, TimerKind.bleed);
      expect(r.source, TimeSource.player);
      expect((r.totalS, r.remainingS), (240, 239));
      expect(r.phase, TimerPhase.counting);
    });

    test('the field\'s house rule beats the player\'s setting', () {
      final r = timer([hit(0)], house: 420, own: 240);
      expect((r.source, r.totalS), (TimeSource.field, 420));
    });

    test('the game\'s own bleed_out_s beats the field and the player', () {
      final r = timer(
        [hit(0)],
        params: {'bleed_out_s': 90},
        house: 420,
        own: 240,
      );
      expect(
        (r.source, r.totalS, r.kind),
        (TimeSource.game, 90, TimerKind.bleed),
      );
    });

    test('a bleed_out_s of 0 or a wrong type is no time', () {
      expect(
        timer([hit(0)], params: {'bleed_out_s': 0}, house: 60).source,
        TimeSource.field,
      );
      expect(
        timer([hit(0)], params: {'bleed_out_s': '90'}, own: 61).source,
        TimeSource.player,
      );
    });

    test('Respawn and Lives: its respawn wait is the countdown', () {
      final r = timer(
        [hit(0)],
        params: {'respawn_cooldown_s': 45, 'bleed_out_s': 90},
        house: 420,
      );
      expect(
        (r.kind, r.source, r.totalS),
        (TimerKind.respawn, TimeSource.game, 45),
      );
      expect(r.respawnThenS, isNull);
    });

    test('no respawn wait (0) falls back to the bleed-out time', () {
      final r = timer([hit(0)], params: {'respawn_cooldown_s': 0}, house: 420);
      expect((r.kind, r.totalS), (TimerKind.bleed, 420));
    });

    test('Medic Kit: its times are shown, the bleed-out time counts', () {
      final r = timer(
        [hit(0)],
        params: {
          'heal_hold_s': 10,
          'cooldown_s': 60,
          'max_heals_per_player': 2,
          'respawn_cooldown_s': 30,
        },
        house: 300,
      );
      expect(
        (r.kind, r.source, r.totalS),
        (TimerKind.bleed, TimeSource.field, 300),
      );
      expect((r.healHoldS, r.healCooldownS, r.healsLeft), (10, 60, 2));
      expect(r.respawnThenS, 30);
    });

    test('heals left: the heals recorded for this player count', () {
      final params = {'heal_hold_s': 10, 'max_heals_per_player': 3};
      final entries = [
        rec('medic.heal', 5, {'player': 'p1', 'player_heals_used': 1}),
        rec('medic.heal', 6, {'player': 'p2', 'player_heals_used': 3}),
        rec('medic.heal', 7, {'player': 'p1', 'player_heals_used': 2}),
        hit(100),
      ];
      expect(timer(entries, params: params).healsLeft, 1);
      entries.insert(
        0,
        rec('medic.heal', 1, {'player': 'p1', 'player_heals_used': 3}),
      );
      expect(timer(entries, params: params).healsLeft, 0);
      // no limit (0) or no medic kit: not known
      expect(
        timer(
          entries,
          params: {'heal_hold_s': 10, 'max_heals_per_player': 0},
        ).healsLeft,
        isNull,
      );
      expect(
        timer(entries, params: {'max_heals_per_player': 3}).healsLeft,
        isNull,
      );
    });
  });

  group('the countdown', () {
    test('no Hit: idle, with the plan', () {
      final r = timer([self('respawned', 0)], house: 200);
      expect(r.phase, TimerPhase.idle);
      expect((r.totalS, r.source), (200, TimeSource.field));
    });

    test('counts down from the newest Hit, then expires', () {
      final entries = [hit(0), hit(50000)];
      final r = timer(entries, own: 60, now: 55000);
      expect(
        (r.phase, r.remainingS, r.hitAtMs),
        (TimerPhase.counting, 55, 50000),
      );
      expect(timer(entries, own: 60, now: 109999).remainingS, 1);
      expect(timer(entries, own: 60, now: 110000).phase, TimerPhase.expired);
      expect(timer(entries, own: 60, now: 999999).phase, TimerPhase.expired);
    });

    test('a recorded respawn or heal naming the player resolves it', () {
      for (final (type, by) in [
        ('player.respawn', 'respawn'),
        ('medic.heal', 'heal'),
      ]) {
        final r = timer([
          hit(0),
          rec(type, 5, {'player': 'p1'}),
        ], now: 10);
        expect(r.phase, TimerPhase.resolved, reason: type);
        expect((r.resolvedBy, r.resolvedBySelf), (by, false));
      }
    });

    test('an event naming another player, or before the Hit, does not', () {
      expect(
        timer([
          hit(0),
          rec('medic.heal', 5, {'player': 'p2'}),
        ], now: 10).phase,
        TimerPhase.counting,
      );
      expect(
        timer([
          rec('medic.heal', 5, {'player': 'p1'}),
          hit(10),
        ], now: 20).phase,
        TimerPhase.counting,
      );
      expect(
        timer(
          [
            hit(0),
            rec('player.respawn', 5, {'player': 'p1'}),
          ],
          player: null,
          now: 10,
        ).phase,
        TimerPhase.counting,
        reason: 'a phone that does not know who it is cannot match',
      );
      // other recorded events (a zone captured) do not stop it
      expect(
        timer([
          hit(0),
          rec('zone.captured', 5, {'player': 'p1'}),
        ], now: 10).phase,
        TimerPhase.counting,
      );
    });

    test('the player\'s own Respawned or Healed stops it, said as theirs', () {
      for (final (type, by) in [('respawned', 'respawn'), ('healed', 'heal')]) {
        final r = timer([hit(0), self(type, 5)], now: 10);
        expect(
          (r.phase, r.resolvedBy, r.resolvedBySelf),
          (TimerPhase.resolved, by, true),
        );
      }
    });

    test('a resolved Hit is over; a new Hit starts again', () {
      final entries = [
        hit(0),
        rec('player.respawn', 5, {'player': 'p1'}),
        hit(100),
      ];
      final r = timer(entries, own: 30, now: 5000);
      expect((r.phase, r.hitAtMs), (TimerPhase.counting, 100));
    });
  });

  group('the buzzes', () {
    SessionTimer make(
      Clock clock,
      List<List<int>> buzzes, {
      bool enabled = true,
      int own = 30,
    }) {
      final (recorder, _, _) = recorderOf(clock: clock);
      return SessionTimer(
        recorder: recorder,
        ownBleedOutS: () => own,
        vibrate: buzzes.add,
        vibrateEnabled: () => enabled,
        now: clock.call,
      );
    }

    test('10 s left and zero, once each per Hit, none when resolved', () async {
      final clock = Clock();
      final buzzes = <List<int>>[];
      final (recorder, _, _) = recorderOf(clock: clock);
      final timer = SessionTimer(
        recorder: recorder,
        ownBleedOutS: () => 30,
        vibrate: buzzes.add,
        vibrateEnabled: () => true,
        now: clock.call,
      );
      addTearDown(timer.dispose);
      await recorder.startManual(name: 'x');
      recorder.addSelf('hit');
      expect(buzzes, isEmpty);
      expect(timer.reading.remainingS, 30);
      clock.advance(const Duration(seconds: 19));
      recorder.addSelf('note', note: 'nudges the listeners');
      expect(buzzes, isEmpty);
      clock.advance(const Duration(seconds: 1));
      recorder.addSelf('note', note: 'again');
      expect(buzzes, [timerWarnPattern]);
      clock.advance(const Duration(seconds: 3));
      recorder.addSelf('note', note: 'and again');
      expect(buzzes, [timerWarnPattern], reason: 'once');
      clock.advance(const Duration(seconds: 8));
      recorder.addSelf('note', note: 'zero');
      expect(buzzes, [timerWarnPattern, timerEndPattern]);
      clock.advance(const Duration(seconds: 1));
      recorder.addSelf('note', note: 'after');
      expect(buzzes.length, 2, reason: 'once');
      // the next Hit buzzes again, unless resolved before
      recorder.addSelf('hit');
      clock.advance(const Duration(seconds: 21));
      recorder.addSelf('note', note: 'warn');
      expect(buzzes.length, 3, reason: 'the warning of the second Hit');
      clock.advance(const Duration(seconds: 4));
      recorder.addSelf('healed');
      clock.advance(const Duration(seconds: 10));
      recorder.addSelf('note', note: 'quiet');
      expect(buzzes.length, 3, reason: 'resolved: no buzz at zero');
    });

    test('the buzz setting off: no buzz; a Hit long over: no buzz', () async {
      final clock = Clock();
      final buzzes = <List<int>>[];
      final off = make(clock, buzzes, enabled: false);
      addTearDown(off.dispose);
      await off.recorder.startManual();
      off.recorder.addSelf('hit');
      clock.advance(const Duration(seconds: 40));
      off.recorder.addSelf('note', note: 'x');
      expect(buzzes, isEmpty);
      expect(off.reading.phase, TimerPhase.expired);

      // a session reopened long after: expired, and quiet
      final late = make(clock, buzzes);
      addTearDown(late.dispose);
      await late.recorder.startManual();
      late.recorder.addSelf('hit');
      clock.advance(const Duration(minutes: 20));
      late.recorder.addSelf('note', note: 'y');
      expect(buzzes, isEmpty);
    });
  });
}
