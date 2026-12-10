// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

/// A player's feed and a session store for the deploy screen's tests (draft
/// RFC "player profile, game session and after-action", increment 2).
library;

import 'dart:typed_data';

import 'package:atalaia_app/checkin/field_trust.dart';
import 'package:atalaia_app/player/field_feed.dart';
import 'package:atalaia_app/session/session_recorder.dart';
import 'package:atalaia_app/session/session_store.dart';
import 'package:atalaia_app/storage/app_store.dart';

/// 2026-12-10 15:00 UTC, the clock of every test here.
final t0 = DateTime.utc(2026, 12, 10, 15);

PinnedField pinnedField() => PinnedField(
  fieldId: 'f1',
  fieldName: 'Campo Norte',
  caPem: '',
  caSha256: Uint8List(32),
  urls: const ['https://10.0.0.1:8443'],
);

/// A wire event as the controller sends it.
Map<String, Object?> wireEvent(
  String type, {
  int t = 1000,
  int node = 1,
  String? team,
  Map<String, Object?> data = const {},
}) => {'node': node, 't': t, 'type': type, 'team': ?team, 'data': data};

/// A feed that never connects, with its clock in the test's hands.
class Clock {
  Clock([DateTime? start]) : now = start ?? t0;
  DateTime now;
  DateTime call() => now;
  void advance(Duration d) => now = now.add(d);
}

FieldFeed playerFeed({
  Clock? clock,
  String state = 'running',
  int gameId = 7,
  String name = 'Domingo',
  Map<String, Object?>? me = const {
    'player_id': 'p1',
    'role': 'player',
    'team': 'red',
  },
  List<Map<String, Object?>> events = const [],
  Map<String, Object?>? params,
  bool field = true,
}) {
  final c = clock ?? Clock();
  final feed = FieldFeed(
    field
        ? FieldLink(
            Uri.parse('https://10.0.0.1:8443'),
            'tok',
            field: pinnedField(),
          )
        : FieldLink.parse('10.0.0.1', 'c')!,
    connect: (_) => Future.error(StateError('offline')),
    now: c.call,
  );
  feed.state = FeedState.open;
  hello(
    feed,
    state: state,
    gameId: gameId,
    name: name,
    me: me,
    events: events,
    params: params,
  );
  return feed;
}

void hello(
  FieldFeed feed, {
  String state = 'running',
  int gameId = 7,
  String name = 'Domingo',
  Map<String, Object?>? me,
  List<Map<String, Object?>> events = const [],
  Map<String, int>? totals,
  Map<String, Object?>? params,
}) => feed.onMessage({
  'type': 'hello',
  'game': {
    'id': gameId,
    'name': name,
    'state': state,
    'teams': ['red', 'blue'],
    'duration_ms': 3600000,
    'game_time_ms': 600000,
    'live': true,
    'params': ?params,
  },
  'score': {
    'teams': totals ?? {'red': 3, 'blue': 1},
  },
  'me': ?me,
  'events': events,
});

void liveEvent(FieldFeed feed, Map<String, Object?> event) =>
    feed.onMessage({'type': 'event', 'game': 7, 'event': event});

/// A recorder over an in-memory store, with ids counting up.
(SessionRecorder, SessionStore, MemoryAppStore) recorderOf({Clock? clock}) {
  final c = clock ?? Clock();
  final store = MemoryAppStore(AppSettings());
  final sessions = SessionStore(store, now: c.call);
  var n = 0;
  final recorder = SessionRecorder(
    sessions,
    now: c.call,
    newId: () => '00000000-0000-4000-8000-${(++n).toString().padLeft(12, '0')}',
  );
  return (recorder, sessions, store);
}
