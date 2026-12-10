// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

/// The player's own track, recorded on the phone (draft RFC "player profile,
/// game session and after-action", increment 5; decisions PRF-14 to PRF-17,
/// TRC-*): the phone's GPS fixes, and indoors the beacon it hears strongest,
/// saved as points into the personal game session ([SessionRecorder]) and
/// nowhere else.
///
/// The rules, from the RFC's section 4 and the privacy notice's 2.5:
///
///   - it works with or without position sharing: it reads the phone's own
///     fixes through its own subscription and sends NOTHING to anyone (this
///     file reaches no client of any kind; test/session/
///     deploy_sends_nothing_test.dart keeps it so);
///   - a point is kept only while a session runs: never before its start,
///     never after its end ([SessionRecorder.addTrackPoint]);
///   - a point outside the field's boundary is dropped, so the way to and
///     from the field is never recorded. While the boundary is not known yet
///     (the field has one, the phone has not read it) fixes wait in memory
///     and are judged when it is: a point is never kept "just in case";
///   - one point every [interval] (5 to 10 s): fixes that come faster are
///     skipped;
///   - indoors, a phone that heard a registered beacon in the last two beacon
///     windows records the beacon (and the room, when known) instead of the
///     GPS fix, as the position reporter does (BLE-4);
///   - the switch is the player's, off by default, asked per session.
///
/// The Android foreground service (type `location`) and iOS's background
/// location mode that keep this running with the phone locked are the
/// host's to start (lib/position/track_switch.dart): this class is only the
/// logic from fixes to points.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../platform/location.dart';
import '../session/session_model.dart';
import '../session/session_recorder.dart';
import 'beacon_scanner.dart';
import 'field_bounds.dart';

/// The recording interval the RFC allows: 5 to 10 s (the reporter's is 10 s
/// by default and the controller may ask for 5 to 60).
const trackIntervalMin = Duration(seconds: 5);
const trackIntervalMax = Duration(seconds: 10);

/// Fixes held while the field's boundary is not known yet (about ten
/// minutes at the default interval); the oldest give way.
const maxWaitingFixes = 60;

class TrackRecorder extends ChangeNotifier {
  TrackRecorder({
    required this.location,
    required this.session,
    required this.bounds,
    this.level,
    this.room,
    this.onStopped,
    Duration interval = trackIntervalMax,
    DateTime Function()? now,
  }) : interval = _clamp(interval),
       _now = now ?? DateTime.now;

  final LocationService location;
  final SessionRecorder session;

  /// The field's boundaries as the phone knows them: [FieldBounds.none] for
  /// a field without one (and for a session by hand, which has no field),
  /// null while they have not been read yet (nothing is kept meanwhile).
  final FieldBounds? Function() bounds;

  /// The floor the player gave, and the room the controller named, when the
  /// phone knows them (both optional).
  final int? Function()? level;
  final String? Function()? room;

  /// The recording stopped, by the player, with the session's end or because
  /// the location stream failed: the host gives back what it started for it
  /// (the Android foreground service). iOS's background updates are given
  /// back here.
  final Future<void> Function()? onStopped;
  final Duration interval;
  final DateTime Function() _now;

  static Duration _clamp(Duration d) => d < trackIntervalMin
      ? trackIntervalMin
      : d > trackIntervalMax
      ? trackIntervalMax
      : d;

  StreamSubscription<LocationFix>? _sub;
  StreamSubscription<BeaconReading>? _beaconSub;
  BeaconScanner? _beacons;
  BeaconReading? _lastBeacon;
  int? _beaconSeenMs;
  int? _lastPointMs;
  final _waiting = <LocationFix>[];

  /// Whether it is listening for fixes.
  bool get running => _sub != null;

  /// Points kept by this recorder since [start].
  int saved = 0;

  /// Points dropped for lying outside the field's boundary.
  int dropped = 0;

  /// Why it stopped by itself (the location stream failed), or null.
  String? stopReason;

  /// The beacon scanner whose readings make indoor points (null: GPS only).
  /// The host owns the scanner; this only listens.
  void setBeacons(BeaconScanner? scanner) {
    if (identical(scanner, _beacons)) return;
    unawaited(_beaconSub?.cancel());
    _beaconSub = null;
    _beacons = scanner;
    _lastBeacon = null;
    _beaconSeenMs = null;
    if (scanner != null && running) _listenBeacons(scanner);
  }

  void _listenBeacons(BeaconScanner scanner) {
    _beaconSub = scanner.readings.listen((r) {
      _lastBeacon = r;
      _beaconSeenMs = _now().millisecondsSinceEpoch;
    });
  }

  /// Whether a registered beacon was heard in the last two beacon windows:
  /// the phone is indoors and the beacon is its position.
  bool _indoors(int nowMs) {
    final b = _beacons, at = _beaconSeenMs;
    return b != null && at != null && nowMs - at <= b.window.inMilliseconds * 2;
  }

  /// Starts recording into the running session. False when there is none
  /// (a track is part of a session, never on its own).
  bool start() {
    if (running) return true;
    if (!session.startTrack()) return false;
    stopReason = null;
    _lastPointMs = null;
    session.addListener(_sessionChanged);
    _sub = location
        .fixes(interval)
        .listen(onFix, onError: (Object e) => stop('$e'));
    final b = _beacons;
    if (b != null) _listenBeacons(b);
    notifyListeners();
    return true;
  }

  /// The track ends with its session.
  void _sessionChanged() {
    if (running && !session.active) stop();
  }

  /// One fix, as it arrives (public for the tests, which feed fakes).
  void onFix(LocationFix f) {
    if (!session.active) {
      if (running) stop(); // the track ends with the session
      return;
    }
    _drainWaiting();
    final nowMs = _now().millisecondsSinceEpoch;
    final t = f.tMs > 0 ? f.tMs : nowMs;
    final last = _lastPointMs;
    if (last != null && t - last < interval.inMilliseconds * 0.8) return;
    if (_indoors(nowMs)) {
      _lastPointMs = t;
      _keep(
        TrackPoint(
          tMs: t,
          level: level?.call(),
          beaconId: _lastBeacon!.beaconId,
          room: room?.call(),
        ),
      );
      return;
    }
    if (bounds() == null) {
      _waiting.add(f);
      if (_waiting.length > maxWaitingFixes) _waiting.removeAt(0);
      return;
    }
    _lastPointMs = t;
    _judge(f, t);
  }

  /// The field's boundary became known (or changed): the fixes that waited
  /// are judged now.
  void boundsChanged() => _drainWaiting();

  void _drainWaiting() {
    if (_waiting.isEmpty || bounds() == null) return;
    final waiting = List.of(_waiting);
    _waiting.clear();
    int? last;
    for (final f in waiting) {
      final t = f.tMs > 0 ? f.tMs : _now().millisecondsSinceEpoch;
      if (last != null && t - last < interval.inMilliseconds * 0.8) continue;
      last = t;
      _judge(f, t);
    }
    if (last != null && (_lastPointMs == null || last > _lastPointMs!)) {
      _lastPointMs = last;
    }
  }

  /// Keeps the fix when it is inside the boundary (or there is none).
  void _judge(LocationFix f, int t) {
    final fieldBounds = bounds();
    if (fieldBounds == null) return;
    final lvl = level?.call();
    final out = fieldBounds.distanceOutsideM(f.lat, f.lon, lvl);
    if (out != null && out > 0) {
      dropped++;
      return;
    }
    final alt = f.altitudeM;
    final acc = f.accuracyM;
    _keep(
      TrackPoint(
        tMs: t,
        lat: f.lat,
        lon: f.lon,
        accuracyM: acc?.clamp(0, 10000).toDouble(),
        altitudeM: alt != null && alt >= -1000 && alt <= 10000 ? alt : null,
        level: lvl,
      ),
    );
  }

  void _keep(TrackPoint p) {
    if (session.addTrackPoint(p)) {
      saved++;
      notifyListeners();
    }
  }

  /// Stops recording; what was kept stays in the session.
  void stop([String? reason]) {
    final was = running;
    unawaited(_sub?.cancel());
    _sub = null;
    unawaited(_beaconSub?.cancel());
    _beaconSub = null;
    _waiting.clear(); // never judged, never kept
    _lastBeacon = null;
    _beaconSeenMs = null;
    stopReason = reason;
    session.removeListener(_sessionChanged);
    if (!was) return;
    unawaited(session.flush()); // what waited for the next write
    final loc = location;
    if (loc is BackgroundLocation) {
      unawaited((loc as BackgroundLocation).setBackground(false));
    }
    notifyListeners();
    final done = onStopped;
    if (done != null) unawaited(done());
  }

  @override
  void dispose() {
    session.removeListener(_sessionChanged);
    unawaited(_sub?.cancel());
    _sub = null;
    unawaited(_beaconSub?.cancel());
    _beaconSub = null;
    super.dispose();
  }
}
