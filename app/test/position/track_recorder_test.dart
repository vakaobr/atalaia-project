// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

// The player's own track on the phone (draft RFC "player profile, game
// session and after-action", increment 5; PRF-14 to PRF-17): fixes become
// points in the session, between its start and its end, cut to the field's
// boundary, an interval apart; nothing is sent.

import 'dart:async';

import 'package:atalaia_app/platform/beacon_scan.dart';
import 'package:atalaia_app/platform/location.dart';
import 'package:atalaia_app/position/beacon_scanner.dart';
import 'package:atalaia_app/position/field_bounds.dart';
import 'package:atalaia_app/position/track_recorder.dart';
import 'package:atalaia_app/session/session_model.dart';
import 'package:atalaia_app/session/session_recorder.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/session_fixtures.dart';

class FakeLocation implements LocationService, BackgroundLocation {
  final out = StreamController<LocationFix>.broadcast();
  final background = <bool>[];
  var listens = 0;
  @override
  Future<bool> available() async => true;
  @override
  Future<bool> granted() async => true;
  @override
  Stream<LocationFix> fixes(Duration interval) {
    listens++;
    return out.stream;
  }

  @override
  Future<bool> setBackground(bool on) async {
    background.add(on);
    return true;
  }
}

/// A square field: 0.001 degrees on a side around (38.000, -9.000).
final square = FieldBounds({
  0: const GroundBoundary(0, [
    (38.000, -9.000),
    (38.000, -8.999),
    (38.001, -8.999),
    (38.001, -9.000),
  ]),
});

LocationFix fix(
  Clock c, {
  double lat = 38.0005,
  double lon = -8.9995,
  double? acc = 5,
  double? alt = 40,
}) => LocationFix(
  lat: lat,
  lon: lon,
  accuracyM: acc,
  altitudeM: alt,
  tMs: c.now.millisecondsSinceEpoch,
);

/// A scanner whose radio the test drives.
class FakeBeaconRadio implements BeaconScanService {
  final out = StreamController<BeaconWindow>.broadcast();
  @override
  Future<bool> available() async => true;
  @override
  Future<bool> granted() async => true;
  @override
  Future<bool> bluetoothOn() async => true;
  @override
  Stream<BeaconWindow> windows(List<String> uuids, Duration window) =>
      out.stream;
}

void main() {
  late Clock clock;
  late SessionRecorder rec;
  late FakeLocation loc;
  late FieldBounds? bounds;
  late TrackRecorder track;
  var stopped = 0;

  Future<void> manualSession() async {
    await rec.startManual(name: 'Test');
  }

  setUp(() async {
    clock = Clock();
    final (r, _, _) = recorderOf(clock: clock);
    rec = r;
    loc = FakeLocation();
    bounds = square;
    stopped = 0;
    track = TrackRecorder(
      location: loc,
      session: rec,
      bounds: () => bounds,
      level: () => null,
      onStopped: () async => stopped++,
      now: clock.call,
    );
    addTearDown(() {
      track.dispose();
      rec.dispose();
    });
  });

  /// One fix a ten seconds, [n] times, [lat]/[lon] as given.
  Future<void> feedFixes(
    int n, {
    double lat = 38.0005,
    double lon = -8.9995,
  }) async {
    for (var i = 0; i < n; i++) {
      loc.out.add(fix(clock, lat: lat, lon: lon));
      await Future<void>.delayed(Duration.zero);
      clock.advance(const Duration(seconds: 10));
    }
  }

  test('off until started, and not without a session', () async {
    expect(track.running, isFalse);
    expect(track.start(), isFalse, reason: 'a track is part of a session');
    expect(loc.listens, 0);
    await manualSession();
    expect(track.start(), isTrue);
    expect(track.running, isTrue);
    expect(rec.session!.trackOn, isTrue);
  });

  test('points: time, place, accuracy, altitude', () async {
    await manualSession();
    track.start();
    await feedFixes(3);
    final pts = rec.session!.trackPoints;
    expect(pts, hasLength(3));
    expect(pts.first.lat, 38.0005);
    expect(pts.first.lon, -8.9995);
    expect(pts.first.accuracyM, 5);
    expect(pts.first.altitudeM, 40);
    expect(pts[1].tMs - pts[0].tMs, 10000);
    expect(pts.every((p) => p.beaconId == null), isTrue);
  });

  test('one point an interval: faster fixes are skipped', () async {
    await manualSession();
    track.start();
    for (var i = 0; i < 6; i++) {
      loc.out.add(fix(clock));
      await Future<void>.delayed(Duration.zero);
      clock.advance(const Duration(seconds: 2));
    }
    // fixes at 0, 2, 4, 6, 8, 10 s: the first, and the one at 10 s
    expect(rec.session!.trackPoints, hasLength(2));
  });

  group('the field boundary cuts the track', () {
    test('a point outside is dropped, one inside is kept', () async {
      await manualSession();
      track.start();
      await feedFixes(1); // inside
      await feedFixes(1, lat: 38.003); // north of the field
      await feedFixes(1, lon: -8.99); // east of the field
      await feedFixes(1); // inside again
      expect(rec.session!.trackPoints, hasLength(2));
      expect(track.dropped, 2);
    });

    test('on the line counts as inside', () async {
      await manualSession();
      track.start();
      await feedFixes(1, lat: 38.0, lon: -8.9995); // on the south edge
      expect(rec.session!.trackPoints, hasLength(1));
    });

    test('a field without a boundary keeps everything', () async {
      bounds = FieldBounds.none;
      await manualSession();
      track.start();
      await feedFixes(2, lat: 40, lon: 0);
      expect(rec.session!.trackPoints, hasLength(2));
      expect(track.dropped, 0);
    });

    test('a level with no boundary of its own keeps the point', () async {
      final onLevel = TrackRecorder(
        location: loc,
        session: rec,
        bounds: () => square,
        level: () => 1, // the square is the field's level 0 only
        now: clock.call,
      );
      addTearDown(onLevel.dispose);
      await manualSession();
      onLevel.start();
      await feedFixes(1, lat: 40, lon: 0);
      expect(rec.session!.trackPoints, hasLength(1));
      expect(rec.session!.trackPoints.single.level, 1);
    });

    test('the boundary not read yet: nothing is kept, then judged', () async {
      bounds = null;
      await manualSession();
      track.start();
      await feedFixes(1); // inside
      await feedFixes(1, lat: 38.003); // outside, the way to the field
      await feedFixes(1); // inside
      expect(rec.session!.trackPoints, isEmpty);
      bounds = square;
      track.boundsChanged();
      final pts = rec.session!.trackPoints;
      expect(pts, hasLength(2), reason: 'the outside fix was never kept');
      expect(pts.every((p) => p.lat == 38.0005), isTrue);
    });

    test('the waiting fixes are never kept if the track stops', () async {
      bounds = null;
      await manualSession();
      track.start();
      await feedFixes(2);
      track.stop();
      bounds = square;
      track.boundsChanged();
      expect(rec.session!.trackPoints, isEmpty);
    });
  });

  group('only between the session start and end', () {
    test('a fix older than the session is not kept', () async {
      await manualSession();
      track.start();
      loc.out.add(
        LocationFix(
          lat: 38.0005,
          lon: -8.9995,
          tMs: clock.now.millisecondsSinceEpoch - 60000,
        ),
      );
      await Future<void>.delayed(Duration.zero);
      expect(rec.session!.trackPoints, isEmpty);
    });

    test('the session ends: the track stops and gives back', () async {
      await manualSession();
      track.start();
      await feedFixes(2);
      rec.end();
      await Future<void>.delayed(Duration.zero);
      expect(track.running, isFalse);
      expect(stopped, 1);
      expect(loc.background, [false], reason: 'iOS background given back');
      // a late fix after the end goes nowhere
      loc.out.add(fix(clock));
      await Future<void>.delayed(Duration.zero);
      expect(rec.session!.trackPoints, hasLength(2));
      expect(rec.session!.trackOn, isTrue, reason: 'it was a tracked session');
    });

    test('switched off by hand: what was kept stays', () async {
      await manualSession();
      track.start();
      await feedFixes(2);
      track.stop();
      await feedFixes(2);
      expect(rec.session!.trackPoints, hasLength(2));
      expect(stopped, 1);
    });

    test('a track is not started again for an ended session', () async {
      await manualSession();
      rec.end();
      expect(track.start(), isFalse);
    });
  });

  group('indoors, by beacon', () {
    late FakeBeaconRadio radio;
    late BeaconScanner scanner;
    setUp(() {
      radio = FakeBeaconRadio();
      scanner = BeaconScanner(
        service: radio,
        registry: const [
          RegisteredBeacon(
            uuid: 'E2C56DB5-DFFB-48D2-B060-D0F5A71096E0',
            major: 1,
            minor: 2,
          ),
        ],
        window: const Duration(seconds: 5),
      );
      addTearDown(scanner.dispose);
    });

    BeaconWindow heard() => BeaconWindow(
      tMs: clock.now.millisecondsSinceEpoch,
      sightings: const [
        BeaconSighting(
          uuid: 'E2C56DB5-DFFB-48D2-B060-D0F5A71096E0',
          major: 1,
          minor: 2,
          rssi: -60,
          count: 4,
        ),
      ],
    );

    test('a heard beacon makes the point, with the room', () async {
      final indoor = TrackRecorder(
        location: loc,
        session: rec,
        bounds: () => square,
        room: () => 'Kitchen',
        now: clock.call,
      );
      addTearDown(indoor.dispose);
      await manualSession();
      scanner.start();
      indoor.setBeacons(scanner);
      indoor.start();
      radio.out.add(heard());
      await Future<void>.delayed(Duration.zero);
      // a GPS fix far outside the field, indoors: the beacon is the position
      loc.out.add(fix(clock, lat: 40, lon: 0));
      await Future<void>.delayed(Duration.zero);
      final p = rec.session!.trackPoints.single;
      expect(p.beaconId, '1:2');
      expect(p.room, 'Kitchen');
      expect(p.hasFix, isFalse);
    });

    test('two windows without a beacon: back to GPS', () async {
      final indoor = TrackRecorder(
        location: loc,
        session: rec,
        bounds: () => square,
        now: clock.call,
      );
      addTearDown(indoor.dispose);
      await manualSession();
      scanner.start();
      indoor.setBeacons(scanner);
      indoor.start();
      radio.out.add(heard());
      await Future<void>.delayed(Duration.zero);
      clock.advance(const Duration(seconds: 11)); // more than two windows
      loc.out.add(fix(clock));
      await Future<void>.delayed(Duration.zero);
      final p = rec.session!.trackPoints.single;
      expect(p.hasFix, isTrue);
      expect(p.beaconId, isNull);
    });
  });

  test('it reads fixes itself: it works with no sharing at all', () async {
    await manualSession();
    track.start();
    expect(loc.listens, 1);
  });

  test('too many points: the session keeps its limit', () async {
    await manualSession();
    final s = rec.session!;
    s.trackOn = true;
    for (var i = 0; i < maxTrackPoints; i++) {
      expect(s.addTrackPoint(TrackPoint(tMs: i, lat: 1, lon: 1)), isTrue);
    }
    expect(s.addTrackPoint(const TrackPoint(tMs: 1, lat: 1, lon: 1)), isFalse);
  });
}
