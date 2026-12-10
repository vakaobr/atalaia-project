// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

// The session recorder (draft RFC "player profile, game session and
// after-action", increment 2; decisions PRF-1, PRF-10): it starts by itself
// when the player's stream shows a running game, saves the game's own events
// that concern the player (recorded) and the player's taps (self-reported)
// apart, once each across a reconnect, and ends with the game or by hand.

import 'package:atalaia_app/session/session_model.dart';
import 'package:atalaia_app/session/session_recorder.dart';
import 'package:atalaia_app/session/session_store.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/session_fixtures.dart';

void main() {
  group('starting (PRF-10)', () {
    test('by itself, when the stream shows a running game', () async {
      final (rec, store, _) = recorderOf();
      addTearDown(rec.dispose);
      final feed = playerFeed(state: 'ready');
      rec.attach(feed, fieldId: 'f1');
      feed.onMessage({'type': 'noop'});
      expect(rec.session, isNull, reason: 'a game not started yet');
      hello(
        feed,
        state: 'running',
        me: const {'player_id': 'p1', 'role': 'player', 'team': 'red'},
      );
      await rec.flush();
      await Future<void>.delayed(Duration.zero);
      expect(rec.active, isTrue);
      expect(rec.session!.fieldId, 'f1');
      expect(rec.session!.gameId, 7);
      expect(rec.session!.gameName, 'Domingo');
      expect(rec.session!.team, 'red');
      expect(rec.session!.manual, isFalse);
      await rec.flush();
      expect(store.summaries.single.gameId, 7);
    });

    for (final role in ['spectator', 'marshal', 'gm']) {
      test('not for a $role', () async {
        final (rec, _, _) = recorderOf();
        addTearDown(rec.dispose);
        final feed = playerFeed(
          me: {'player_id': 'p1', 'role': role, 'team': 'red'},
        );
        rec.attach(feed, fieldId: 'f1');
        feed.onMessage({'type': 'noop'});
        await Future<void>.delayed(Duration.zero);
        expect(rec.session, isNull);
      });
    }

    test('not without a check-in (no player token)', () async {
      final (rec, _, _) = recorderOf();
      addTearDown(rec.dispose);
      final feed = playerFeed(me: null, field: false);
      rec.attach(feed, fieldId: 'link:x');
      feed.onMessage({'type': 'noop'});
      await Future<void>.delayed(Duration.zero);
      expect(rec.session, isNull);
    });

    test('by hand, with no field: only the self-reported part', () async {
      final clock = Clock();
      final (rec, store, _) = recorderOf(clock: clock);
      addTearDown(rec.dispose);
      await rec.startManual(name: '  Sunday at the quarry ');
      expect(rec.active, isTrue);
      expect(rec.session!.manual, isTrue);
      expect(rec.session!.gameName, 'Sunday at the quarry');
      expect(rec.session!.fieldId, isNull);
      expect(rec.addSelf('hit'), isTrue);
      expect(rec.session!.entries.single.gameMs, isNull);
      expect(rec.session!.count(EntryKind.recorded), 0);
      await rec.flush();
      expect(store.summaries.single.manual, isTrue);
      // a second start while one runs changes nothing
      await rec.startManual(name: 'other');
      expect(rec.session!.gameName, 'Sunday at the quarry');
    });
  });

  group('recorded events (PRF-1)', () {
    test(
      'keeps what names the player and their team\'s, nothing else',
      () async {
        final (rec, _, _) = recorderOf();
        addTearDown(rec.dispose);
        final feed = playerFeed(
          events: [
            wireEvent(
              'player.respawn',
              t: 1000,
              data: {'player': 'p1', 'lives_left': 2},
            ),
            wireEvent(
              'player.respawn',
              t: 1100,
              data: {'player': 'p2', 'lives_left': 1},
            ),
            wireEvent('medic.heal', t: 1200, data: {'player': 'p1'}),
            wireEvent('zone.captured', t: 1300, team: 'red'),
            wireEvent('zone.captured', t: 1400, team: 'blue'),
            wireEvent(
              'gm.message',
              t: 1500,
              data: {'text': 'hi', 'audience': 'all'},
            ),
            wireEvent('node.online', t: 1600, team: 'red'),
            wireEvent('kill.confirmed', t: 1700, data: {'owner': 'p1'}),
            wireEvent('vip.extracted', t: 1800, data: {'holder': 'p1'}),
          ],
        );
        rec.attach(feed, fieldId: 'f1');
        feed.onMessage({'type': 'noop'});
        await Future<void>.delayed(Duration.zero);
        final types = rec.session!.recorded.map((e) => '${e.type}@${e.gameMs}');
        expect(types, [
          'player.respawn@1000',
          'medic.heal@1200',
          'zone.captured@1300',
          'gm.message@1500',
          'kill.confirmed@1700',
          'vip.extracted@1800',
        ]);
        expect(
          rec.session!.recorded.every((e) => e.kind == EntryKind.recorded),
          isTrue,
        );
      },
    );

    test(
      'live events are saved as they arrive, once, across a reconnect',
      () async {
        final (rec, _, _) = recorderOf();
        addTearDown(rec.dispose);
        final feed = playerFeed(
          events: [
            wireEvent('medic.heal', t: 1200, data: {'player': 'p1'}),
          ],
        );
        rec.attach(feed, fieldId: 'f1');
        feed.onMessage({'type': 'noop'});
        await Future<void>.delayed(Duration.zero);
        liveEvent(
          feed,
          wireEvent('player.respawn', t: 2000, data: {'player': 'p1'}),
        );
        expect(rec.session!.count(EntryKind.recorded), 2);
        // the connection drops; the next snapshot repeats both and adds one
        hello(
          feed,
          me: const {'player_id': 'p1', 'role': 'player', 'team': 'red'},
          events: [
            wireEvent('medic.heal', t: 1200, data: {'player': 'p1'}),
            wireEvent('player.respawn', t: 2000, data: {'player': 'p1'}),
            wireEvent('medic.heal', t: 3000, data: {'player': 'p1'}),
          ],
        );
        expect(rec.session!.count(EntryKind.recorded), 3);
        expect(rec.session!.recorded.map((e) => e.gameMs), [1200, 2000, 3000]);
      },
    );

    test(
      'the same game after the app restarted carries on in its session',
      () async {
        final clock = Clock();
        final (rec, _, backing) = recorderOf(clock: clock);
        final feed = playerFeed(
          clock: clock,
          events: [
            wireEvent('medic.heal', t: 1200, data: {'player': 'p1'}),
          ],
        );
        rec.attach(feed, fieldId: 'f1');
        feed.onMessage({'type': 'noop'});
        await Future<void>.delayed(Duration.zero);
        rec.addSelf('hit');
        await rec.flush();
        final id = rec.session!.id;
        rec.dispose();
        // the player left the view and came back: a new recorder and store
        // over what is on the phone
        final sessions = SessionStore(backing, now: clock.call);
        await sessions.load();
        final again = SessionRecorder(sessions, now: clock.call);
        addTearDown(again.dispose);
        final feed2 = playerFeed(
          clock: clock,
          events: [
            wireEvent('medic.heal', t: 1200, data: {'player': 'p1'}),
            wireEvent('medic.heal', t: 2200, data: {'player': 'p1'}),
          ],
        );
        again.attach(feed2, fieldId: 'f1');
        feed2.onMessage({'type': 'noop'});
        await Future<void>.delayed(Duration.zero);
        await Future<void>.delayed(Duration.zero);
        expect(again.session!.id, id);
        expect(again.session!.count(EntryKind.self), 1);
        expect(again.session!.recorded.map((e) => e.gameMs), [1200, 2200]);
        expect(sessions.summaries.length, 1);
      },
    );
  });

  group('ending', () {
    test('with the game, keeping the final totals', () async {
      final (rec, _, _) = recorderOf();
      addTearDown(rec.dispose);
      final feed = playerFeed();
      rec.attach(feed, fieldId: 'f1');
      feed.onMessage({'type': 'noop'});
      await Future<void>.delayed(Duration.zero);
      hello(
        feed,
        state: 'ended',
        totals: {'red': 9, 'blue': 4},
        me: const {'player_id': 'p1', 'role': 'player', 'team': 'red'},
      );
      expect(rec.active, isFalse);
      expect(rec.session!.ended, isTrue);
      expect(rec.session!.totals, {'red': 9, 'blue': 4});
      // an ended game is not recorded again, even if the stream says running
      hello(
        feed,
        me: const {'player_id': 'p1', 'role': 'player', 'team': 'red'},
      );
      await Future<void>.delayed(Duration.zero);
      expect(rec.active, isFalse);
    });

    test('by hand, and nothing is saved after that', () async {
      final (rec, _, _) = recorderOf();
      addTearDown(rec.dispose);
      final feed = playerFeed();
      rec.attach(feed, fieldId: 'f1');
      feed.onMessage({'type': 'noop'});
      await Future<void>.delayed(Duration.zero);
      rec.end();
      expect(rec.active, isFalse);
      liveEvent(feed, wireEvent('medic.heal', t: 5000, data: {'player': 'p1'}));
      expect(rec.session!.recorded, isEmpty);
      expect(rec.addSelf('hit'), isFalse);
      // the game still runs, and no second session starts for it
      await Future<void>.delayed(Duration.zero);
      expect(rec.active, isFalse);
    });

    test('another game ends the old session and starts a new one', () async {
      final (rec, store, _) = recorderOf();
      addTearDown(rec.dispose);
      final feed = playerFeed();
      rec.attach(feed, fieldId: 'f1');
      feed.onMessage({'type': 'noop'});
      await Future<void>.delayed(Duration.zero);
      final first = rec.session!.id;
      hello(
        feed,
        gameId: 8,
        name: 'Outro',
        me: const {'player_id': 'p1', 'role': 'player', 'team': 'red'},
      );
      await Future<void>.delayed(Duration.zero);
      await rec.flush();
      expect(rec.session!.id, isNot(first));
      expect(rec.session!.gameId, 8);
      expect(store.summaries.length, 2);
      expect(store.summaries.where((s) => s.ended).length, 1);
    });
  });

  group('self-reported entries (PRF-1, PRF-13)', () {
    test(
      'each type is saved apart from the recorded ones, with both times',
      () async {
        final clock = Clock();
        final (rec, _, _) = recorderOf(clock: clock);
        addTearDown(rec.dispose);
        final feed = playerFeed(clock: clock);
        rec.attach(feed, fieldId: 'f1');
        feed.onMessage({'type': 'noop'});
        await Future<void>.delayed(Duration.zero);
        for (final type in ['hit', 'respawned', 'healed', 'kill']) {
          clock.advance(const Duration(seconds: 30));
          expect(rec.addSelf(type), isTrue, reason: type);
        }
        expect(rec.addSelf('note', note: '  low on mags '), isTrue);
        final self = rec.session!.selfReported.toList();
        expect(self.map((e) => e.type), [
          'hit',
          'respawned',
          'healed',
          'kill',
          'note',
        ]);
        expect(self.every((e) => e.kind == EntryKind.self), isTrue);
        expect(self.last.note, 'low on mags');
        expect(self.first.atMs, t0.millisecondsSinceEpoch + 30000);
        expect(
          self.first.gameMs,
          600000 + 30000,
          reason: 'the stream\'s clock',
        );
        expect(self.first.team, 'red');
        expect(rec.session!.count(EntryKind.recorded), 0);
      },
    );

    test(
      'refuses what is not a self-report, an empty note and too many',
      () async {
        final (rec, _, _) = recorderOf();
        addTearDown(rec.dispose);
        await rec.startManual();
        expect(rec.addSelf('medic.heal'), isFalse);
        expect(rec.addSelf('note'), isFalse);
        expect(rec.addSelf('note', note: '   '), isFalse);
        expect(rec.addSelf('note', note: 'x' * 500), isTrue);
        expect(rec.session!.entries.single.note!.runes.length, maxNoteLength);
        for (var i = 1; i < maxSelfEntries; i++) {
          expect(rec.addSelf('hit'), isTrue);
        }
        expect(rec.addSelf('hit'), isFalse, reason: 'the cap');
      },
    );

    test('undo removes the last one only within ten seconds', () async {
      final clock = Clock();
      final (rec, _, _) = recorderOf(clock: clock);
      addTearDown(rec.dispose);
      await rec.startManual();
      rec.addSelf('hit');
      clock.advance(const Duration(seconds: 3));
      rec.addSelf('healed');
      expect(rec.undoable!.type, 'healed');
      expect(rec.undoLast(), isTrue);
      expect(rec.session!.selfReported.map((e) => e.type), ['hit']);
      // the "hit" is now 3 s old: undoable until 10 s
      clock.advance(const Duration(seconds: 7));
      expect(rec.undoable, isNotNull);
      clock.advance(const Duration(seconds: 1));
      expect(rec.undoable, isNull);
      expect(rec.undoLast(), isFalse);
      expect(rec.session!.selfReported.length, 1);
    });

    test('undo never removes a recorded entry', () async {
      final clock = Clock();
      final (rec, _, _) = recorderOf(clock: clock);
      addTearDown(rec.dispose);
      final feed = playerFeed(
        clock: clock,
        events: [
          wireEvent('medic.heal', t: 1200, data: {'player': 'p1'}),
        ],
      );
      rec.attach(feed, fieldId: 'f1');
      feed.onMessage({'type': 'noop'});
      await Future<void>.delayed(Duration.zero);
      expect(rec.undoable, isNull);
      expect(rec.undoLast(), isFalse);
      expect(rec.session!.count(EntryKind.recorded), 1);
    });

    test('a self-reported entry changes nothing in the feed', () async {
      final (rec, _, _) = recorderOf();
      addTearDown(rec.dispose);
      final feed = playerFeed();
      rec.attach(feed, fieldId: 'f1');
      feed.onMessage({'type': 'noop'});
      await Future<void>.delayed(Duration.zero);
      final before = (
        feed.events.length,
        Map.of(feed.totals),
        Map.of(feed.lives),
      );
      rec.addSelf('hit');
      rec.addSelf('respawned');
      rec.addSelf('kill');
      expect(feed.events.length, before.$1);
      expect(feed.totals, before.$2);
      expect(feed.lives, before.$3);
    });
  });

  test(
    'the replica and loadout of the session are kept with their names',
    () async {
      final (rec, store, _) = recorderOf();
      addTearDown(rec.dispose);
      await rec.startManual();
      rec.setKit(
        const SessionKit(
          replicaId: 'r1',
          replicaName: 'Rex',
          loadoutId: 'l1',
          loadoutName: 'CQB',
        ),
      );
      await rec.flush();
      final back = await store.open(rec.session!.id);
      expect(back!.kit!.replicaName, 'Rex');
      expect(back.kit!.loadoutName, 'CQB');
      rec.setKit(null);
      await rec.flush();
      expect((await store.open(rec.session!.id))!.kit, isNull);
    },
  );
}
