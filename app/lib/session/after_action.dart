// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

/// The after-action view's data (draft RFC "player profile, game session and
/// after-action", increment 6; decision PRF-18, AAR-*): what a finished
/// session says, drawn from the session file alone. Pure functions, no
/// widgets and no network (the link to the account's history is
/// lib/site/session_history.dart: this folder reaches no site, PRF-13).
///
/// Extension point: a later increment adds a source of timeline items (the
/// track's beacon and room changes, heart rate once the health increments are
/// allowed) as more [TimelineItem]s given to [mergeTimeline], and a section
/// (the map on the kept plan) given to `AfterActionView.extraSections`;
/// nothing in this file needs to change for either.
library;

import 'dart:math' as math;

import 'session_model.dart';

/// What a timeline line is: the two kinds of entry the session keeps, and a
/// `position` change of the player's own track (increment 5: the beacon or
/// room the phone is in). A later increment adds `health` (RFC section 5's
/// CSV `kind` column); the view draws only what it knows.
enum TimelineKind { recorded, self, position }

/// One line of the merged timeline: an entry and where it sits on the one
/// time axis, [axisMs] (milliseconds since the epoch on the phone's clock).
final class TimelineItem {
  const TimelineItem(this.kind, this.axisMs, {this.entry, this.point});
  final TimelineKind kind;
  final int axisMs;

  /// The session entry behind it (null for items a later source adds).
  final SessionEntry? entry;

  /// The track point behind a `position` item.
  final TrackPoint? point;
}

/// The track's beacon and room changes as timeline items, for
/// [mergeTimeline]'s `extra`: one when the phone first hears a beacon and
/// one each time the beacon (or room) changes. GPS points make none: they
/// are the map's. The points' times are the phone's own clock, as the axis.
List<TimelineItem> trackTimeline(GameSession session) {
  final items = <TimelineItem>[];
  String? last;
  for (final p in session.trackPoints) {
    final b = p.beaconId;
    if (b == null) {
      last = null; // back outdoors: the next beacon is a change again
      continue;
    }
    final key = '$b|${p.room ?? ''}';
    if (key == last) continue;
    last = key;
    items.add(TimelineItem(TimelineKind.position, p.tMs, point: p));
  }
  return items;
}

/// How far the track went, in metres: the GPS points in a row, a gap of more
/// than [maxGap] (a stretch indoors, a pause) not counted. Points with an
/// accuracy worse than [maxAccuracyM] are left out so GPS jitter does not
/// add up.
double trackDistanceM(
  Iterable<TrackPoint> points, {
  Duration maxGap = const Duration(minutes: 2),
  double maxAccuracyM = 50,
}) {
  var total = 0.0;
  TrackPoint? prev;
  for (final p in points) {
    if (!p.hasFix || (p.accuracyM != null && p.accuracyM! > maxAccuracyM)) {
      continue;
    }
    final q = prev;
    if (q != null && p.tMs - q.tMs <= maxGap.inMilliseconds) {
      total += _haversineM(q.lat!, q.lon!, p.lat!, p.lon!);
    }
    prev = p;
  }
  return total;
}

double _haversineM(double lat1, double lon1, double lat2, double lon2) {
  const r = 6371000.0;
  double rad(double d) => d * math.pi / 180;
  final dLat = rad(lat2 - lat1), dLon = rad(lon2 - lon1);
  final a =
      math.pow(math.sin(dLat / 2), 2) +
      math.cos(rad(lat1)) *
          math.cos(rad(lat2)) *
          math.pow(math.sin(dLon / 2), 2);
  return 2 * r * math.asin(math.min(1, math.sqrt(a)));
}

/// The recorded events and the self-reported entries on one time axis,
/// oldest first (the order they happened in).
///
/// A recorded entry's own `atMs` is when the phone *saved* it, which for the
/// events a reconnect's snapshot repeats is later than when it happened; its
/// game time is exact. A self-reported entry's `atMs` is exact (the player
/// tapped then) and it also carries the stream's game time. So the axis is
/// anchored on the phone's clock through the offset between the two clocks
/// (from the self-reported taps when there are any, else from the earliest
/// saved recorded event, the one saved live) and every entry with a game
/// time is placed by it. An entry with no game time sits at its `atMs`.
/// Ties keep recorded before self-reported, then the saved order.
List<TimelineItem> mergeTimeline(
  GameSession session, {
  Iterable<TimelineItem> extra = const [],
}) {
  final offset = _clockOffset(session);
  final items = <TimelineItem>[];
  for (final e in session.entries) {
    final g = e.gameMs;
    items.add(
      TimelineItem(
        e.isSelf ? TimelineKind.self : TimelineKind.recorded,
        g != null && offset != null ? offset + g : e.atMs,
        entry: e,
      ),
    );
  }
  items.addAll(extra);
  // List.sort is not stable: the index keeps the saved order on a tie.
  final order = {for (var i = 0; i < items.length; i++) items[i]: i};
  items.sort((a, b) {
    final c = a.axisMs.compareTo(b.axisMs);
    if (c != 0) return c;
    final k = a.kind.index.compareTo(b.kind.index);
    return k != 0 ? k : order[a]!.compareTo(order[b]!);
  });
  return items;
}

/// phone clock minus game clock, in milliseconds; null with nothing to
/// compare (a session with no game times).
int? _clockOffset(GameSession session) {
  final diffs = [
    for (final e in session.selfReported)
      if (e.gameMs != null) e.atMs - e.gameMs!,
  ];
  if (diffs.isNotEmpty) {
    diffs.sort();
    return diffs[diffs.length ~/ 2];
  }
  final rec = [
    for (final e in session.recorded)
      if (e.gameMs != null) e.atMs - e.gameMs!,
  ];
  if (rec.isEmpty) return null;
  rec.sort();
  return rec.first;
}

/// The counts the summary shows, kept apart by kind (PRF-1).
final class AfterActionCounts {
  const AfterActionCounts({
    this.respawns = 0,
    this.heals = 0,
    this.tags = 0,
    this.money = 0,
  });
  final int respawns;
  final int heals;
  final int tags;
  final int money;

  bool get any => respawns + heals + tags + money > 0;
}

/// The recorded counts: respawns, heals received, tags (confirmed kills and
/// recovered tags the stream named for the player or their team) and the
/// money collected and banked. They count what the phone kept, which is the
/// stream's events about the player and the team (AAR-4).
AfterActionCounts recordedCounts(GameSession session) {
  var respawns = 0, heals = 0, tags = 0, money = 0;
  for (final e in session.recorded) {
    switch (e.type) {
      case 'player.respawn':
        respawns++;
      case 'medic.heal':
        heals++;
      case 'kill.confirmed' || 'kill.denied':
        tags++;
      case 'money.collected' || 'money.deposited':
        final a = e.data['amount'];
        if (a is int) money += a;
    }
  }
  return AfterActionCounts(
    respawns: respawns,
    heals: heals,
    tags: tags,
    money: money,
  );
}

/// The self-reported counts by type, in the deploy screen's order, only the
/// types with at least one entry.
Map<String, int> selfCounts(GameSession session) {
  final out = <String, int>{};
  for (final t in selfReportTypes) {
    final n = session.count(EntryKind.self, t);
    if (n > 0) out[t] = n;
  }
  return out;
}

/// Time played: from the session's start to its end, on the phone's clock
/// (to now for one still open), never negative.
Duration timePlayed(GameSession session, {int? nowMs}) {
  final end = session.endedAtMs ?? nowMs ?? session.startedAtMs;
  final ms = end - session.startedAtMs;
  return Duration(milliseconds: ms < 0 ? 0 : ms);
}

/// A mode id as words when the app has no name for it: `org.atalaia.domination`
/// becomes `Domination`.
String modeFallback(String id) {
  final last = id.split('.').last.replaceAll(RegExp(r'[_-]+'), ' ').trim();
  if (last.isEmpty) return id;
  return last[0].toUpperCase() + last.substring(1);
}
