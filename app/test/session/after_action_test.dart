// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

// The after-action view's data (draft RFC "player profile, game session and
// after-action", increment 6): the timeline merge of recorded and
// self-reported entries on one time axis, the counts kept apart, the time
// played.

import 'package:atalaia_app/session/after_action.dart';
import 'package:atalaia_app/session/session_model.dart';
import 'package:flutter_test/flutter_test.dart';

const id = '11111111-1111-4111-8111-111111111111';

SessionEntry rec(
  String type,
  int at,
  int? game, [
  Map<String, Object?>? data,
]) => SessionEntry(
  kind: EntryKind.recorded,
  type: type,
  atMs: at,
  gameMs: game,
  data: data ?? const {},
);

SessionEntry self(String type, int at, int? game) =>
    SessionEntry(kind: EntryKind.self, type: type, atMs: at, gameMs: game);

GameSession withEntries(List<SessionEntry> entries, {int? ended}) =>
    GameSession(id: id, startedAtMs: 1000, endedAtMs: ended, entries: entries);

List<String> order(GameSession s) => [
  for (final i in mergeTimeline(s))
    '${i.entry!.isSelf ? 's' : 'r'}:${i.entry!.type}',
];

void main() {
  group('the timeline', () {
    test(
      'one axis, oldest first, the two kinds mixed by when they happened',
      () {
        // saved in the order they came: recorded events carry the game's time
        final s = withEntries([
          rec('player.respawn', 100000, 10000),
          self('hit', 130000, 40000),
          rec('medic.heal', 150000, 60000),
          self('note', 160000, 70000),
        ]);
        expect(order(s), [
          'r:player.respawn',
          's:hit',
          'r:medic.heal',
          's:note',
        ]);
      },
    );

    test('a snapshot repeated after a reconnect does not move an event', () {
      // the heal happened at game time 60 s but was saved again at the
      // reconnect (phone time 400 s); the self-reported taps anchor the clock
      final s = withEntries([
        self('hit', 130000, 40000),
        rec('medic.heal', 400000, 60000),
        self('respawned', 150000, 60500),
      ]);
      expect(order(s), ['s:hit', 'r:medic.heal', 's:respawned']);
    });

    test('with no self-reported entry the earliest saved event anchors it', () {
      final s = withEntries([
        rec('b', 900000, 20000), // saved again after a reconnect
        rec('a', 100000, 10000), // saved live
      ]);
      expect(order(s), ['r:a', 'r:b']);
    });

    test('an entry with no game time sits at its own phone time', () {
      final s = withEntries([
        self('note', 105000, null),
        rec('x', 100000, 10000),
        rec('y', 110000, 20000),
      ]);
      expect(order(s), ['r:x', 's:note', 'r:y']);
    });

    test('a manual session has only the phone clock', () {
      final s = withEntries([
        self('kill', 3000, null),
        self('hit', 2000, null),
      ]);
      expect(order(s), ['s:hit', 's:kill']);
    });

    test('ties keep recorded before self-reported, then the saved order', () {
      final s = withEntries([
        self('hit', 5000, null),
        rec('a', 5000, null),
        rec('b', 5000, null),
      ]);
      expect(order(s), ['r:a', 'r:b', 's:hit']);
    });

    test('a later source of items merges in (the track, heart rate)', () {
      final s = withEntries([
        rec('a', 100000, 10000),
        rec('b', 300000, 210000),
      ]);
      final merged = mergeTimeline(
        s,
        extra: [const TimelineItem(TimelineKind.self, 200000)],
      );
      expect(merged.map((i) => i.entry?.type), ['a', null, 'b']);
    });

    test('empty is empty', () {
      expect(mergeTimeline(withEntries([])), isEmpty);
    });
  });

  group('the summary', () {
    test('recorded counts, and the money summed', () {
      final s = withEntries([
        rec('player.respawn', 1, 1),
        rec('player.respawn', 2, 2),
        rec('medic.heal', 3, 3),
        rec('kill.confirmed', 4, 4),
        rec('kill.denied', 5, 5),
        rec('money.collected', 6, 6, {'amount': 30}),
        rec('money.deposited', 7, 7, {'amount': 20}),
        rec('zone.captured', 8, 8),
        self('hit', 9, null),
      ]);
      final c = recordedCounts(s);
      expect((c.respawns, c.heals, c.tags, c.money), (2, 1, 2, 50));
      expect(c.any, isTrue);
    });

    test('self-reported counts are apart, in the buttons\' order', () {
      final s = withEntries([
        self('note', 1, null),
        self('hit', 2, null),
        self('hit', 3, null),
        rec('medic.heal', 4, 4),
      ]);
      expect(selfCounts(s).entries.map((e) => (e.key, e.value)), [
        ('hit', 2),
        ('note', 1),
      ]);
      expect(recordedCounts(s).heals, 1);
    });

    test('time played, never negative, to now for an open session', () {
      expect(timePlayed(withEntries([], ended: 61000)).inSeconds, 60);
      expect(timePlayed(withEntries([], ended: 500)), Duration.zero);
      expect(timePlayed(withEntries([]), nowMs: 4000).inSeconds, 3);
    });

    test('a mode id with no name reads as words', () {
      expect(modeFallback('org.atalaia.domination'), 'Domination');
      expect(modeFallback('last_stand'), 'Last stand');
    });
  });
}
