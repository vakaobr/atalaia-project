// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

// The switch "Record my track on this phone" and its permission flow (draft
// RFC increment 5; PRF-14, PRF-15): off by default and never ticked for the
// player, an explanation before anything is asked, the location permission,
// the host's preparation, iOS background updates only while it is on.

import 'package:atalaia_app/l10n/strings.dart';
import 'package:atalaia_app/position/field_bounds.dart';
import 'package:atalaia_app/position/track_recorder.dart';
import 'package:atalaia_app/position/track_switch.dart';
import 'package:atalaia_app/session/session_recorder.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/session_fixtures.dart';
import 'track_recorder_test.dart' show FakeLocation;

class Rig {
  Rig(this.h, this.loc, this.rec, this.track);
  final Harness h;
  final FakeLocation loc;
  final SessionRecorder rec;
  final TrackRecorder track;
  var started = 0;
  var stopped = 0;
  var prepared = 0;
  bool prepareResult = true;
}

Future<Rig> rig(
  WidgetTester tester, {
  bool session = true,
  bool permission = true,
  FakeLocation? location,
}) async {
  tester.view.physicalSize = const Size(800, 2000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final loc = location ?? FakeLocation();
  final h = harness(language: AppLanguage.en, location: loc);
  if (permission) h.device.granted.add('ACCESS_FINE_LOCATION');
  final clock = Clock();
  final (rec, _, _) = recorderOf(clock: clock);
  addTearDown(rec.dispose);
  late Rig r;
  final track = TrackRecorder(
    location: loc,
    session: rec,
    bounds: () => FieldBounds.none,
    onStopped: () async => r.stopped++,
    now: clock.call,
  );
  addTearDown(track.dispose);
  r = Rig(h, loc, rec, track);
  if (session) await rec.startManual(name: 'T');
  await tester.pumpWidget(
    h.app(
      home: Scaffold(
        body: TrackSwitch(
          recorder: track,
          prepare: () async {
            r.prepared++;
            return r.prepareResult;
          },
          onStarted: () async => r.started++,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return r;
}

bool isOn(WidgetTester tester) =>
    tester.widget<SwitchListTile>(find.byKey(const Key('track-switch'))).value;

Future<void> tap(WidgetTester tester, String key) async {
  await tester.tap(find.byKey(Key(key)));
  await tester.pumpAndSettle();
}

void main() {
  const s = Strings(AppLanguage.en);

  testWidgets('off by default, with the label the notice quotes', (
    tester,
  ) async {
    final r = await rig(tester);
    expect(isOn(tester), isFalse);
    expect(find.text(s.t('track.switch')), findsOneWidget);
    expect(s.t('track.switch'), 'Record my track on this phone');
    expect(
      const Strings(AppLanguage.pt).t('track.switch'),
      'Gravar o meu trajeto neste telemóvel',
    );
    expect(r.track.running, isFalse);
    expect(r.loc.listens, 0, reason: 'nothing read until the player says yes');
    expect(r.rec.session!.trackOn, isFalse);
    expect(r.h.device.calls, isEmpty, reason: 'nothing asked at the start');
  });

  testWidgets('without a session the switch cannot be turned on', (
    tester,
  ) async {
    await rig(tester, session: false);
    final sw = tester.widget<SwitchListTile>(
      find.byKey(const Key('track-switch')),
    );
    expect(sw.onChanged, isNull);
    expect(find.text(s.t('track.needs_session')), findsOneWidget);
  });

  testWidgets('cancel in the explanation: nothing asked, still off', (
    tester,
  ) async {
    final r = await rig(tester);
    await tap(tester, 'track-switch');
    expect(find.byKey(const Key('track-why')), findsOneWidget);
    expect(find.text(s.t('track.why_ios')), findsNothing);
    await tap(tester, 'track-why-cancel');
    expect(isOn(tester), isFalse);
    expect(r.h.device.calls, isEmpty);
    expect(r.prepared, 0);
    expect(r.loc.listens, 0);
  });

  testWidgets('yes, permission given: records, the host is told', (
    tester,
  ) async {
    final r = await rig(tester);
    await tap(tester, 'track-switch');
    await tap(tester, 'track-why-yes');
    expect(r.h.device.calls, ['permission ACCESS_FINE_LOCATION']);
    expect(r.prepared, 1);
    expect(r.started, 1);
    expect(isOn(tester), isTrue);
    expect(r.track.running, isTrue);
    expect(r.rec.session!.trackOn, isTrue);
    expect(find.byKey(const Key('track-error')), findsNothing);
    expect(find.text(s.t('track.android_note')), findsOneWidget);
    expect(
      r.loc.background,
      isEmpty,
      reason: 'Android needs no background switch: the service keeps it',
    );
    // and off again
    await tap(tester, 'track-switch');
    expect(isOn(tester), isFalse);
    expect(r.stopped, 1);
    expect(r.track.running, isFalse);
  });

  testWidgets('permission refused: off, and the reason is shown', (
    tester,
  ) async {
    final r = await rig(tester, permission: false);
    await tap(tester, 'track-switch');
    await tap(tester, 'track-why-yes');
    expect(isOn(tester), isFalse);
    expect(r.track.running, isFalse);
    expect(r.started, 0);
    expect(r.rec.session!.trackOn, isFalse);
    expect(find.text(s.t('player.location_denied')), findsOneWidget);
  });

  testWidgets('no location on the phone: off, and says so', (tester) async {
    final r = await rig(tester, location: NoLocation());
    await tap(tester, 'track-switch');
    await tap(tester, 'track-why-yes');
    expect(isOn(tester), isFalse);
    expect(find.text(s.t('track.no_location')), findsOneWidget);
    expect(r.h.device.calls, isEmpty, reason: 'no permission for nothing');
  });

  testWidgets('the host gives up (the player skipped a step): off', (
    tester,
  ) async {
    final r = await rig(tester);
    r.prepareResult = false;
    await tap(tester, 'track-switch');
    await tap(tester, 'track-why-yes');
    expect(isOn(tester), isFalse);
    expect(r.started, 0);
    expect(r.rec.session!.trackOn, isFalse);
  });

  testWidgets('the session ends: the switch goes off by itself', (
    tester,
  ) async {
    final r = await rig(tester);
    await tap(tester, 'track-switch');
    await tap(tester, 'track-why-yes');
    expect(isOn(tester), isTrue);
    r.rec.end();
    await tester.pumpAndSettle();
    expect(isOn(tester), isFalse);
    expect(r.stopped, 1);
  });

  group('on an iPhone', () {
    /// The body of a test on an iPhone; the override is undone inside the
    /// test, as the framework checks it there.
    void onIPhone(String name, Future<void> Function(WidgetTester) body) {
      testWidgets(name, (tester) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
        try {
          await body(tester);
        } finally {
          debugDefaultTargetPlatformOverride = null;
        }
      });
    }

    onIPhone('background updates are asked only when it is turned on', (
      tester,
    ) async {
      final r = await rig(tester);
      expect(r.loc.background, isEmpty, reason: 'not before the switch');
      await tap(tester, 'track-switch');
      expect(find.text(s.t('track.why_ios')), findsNothing);
      expect(
        find.textContaining(s.t('track.why_ios')),
        findsOneWidget,
        reason: 'the explanation names the blue indicator',
      );
      expect(r.loc.background, isEmpty, reason: 'not before the yes');
      await tap(tester, 'track-why-yes');
      expect(r.loc.background, [true]);
      expect(find.text(s.t('track.ios_note')), findsOneWidget);
      await tap(tester, 'track-switch');
      expect(r.loc.background, [true, false], reason: 'given back');
    });

    onIPhone('refused: background never turned on', (tester) async {
      final r = await rig(tester, permission: false);
      await tap(tester, 'track-switch');
      await tap(tester, 'track-why-yes');
      expect(r.loc.background, isEmpty);
      expect(find.text(s.t('player.location_denied_ios')), findsOneWidget);
    });

    onIPhone('the session ends: the background is given back', (tester) async {
      final r = await rig(tester);
      await tap(tester, 'track-switch');
      await tap(tester, 'track-why-yes');
      r.rec.end();
      await tester.pumpAndSettle();
      expect(r.loc.background, [true, false]);
    });
  });
}

/// A phone with no location provider.
class NoLocation extends FakeLocation {
  @override
  Future<bool> available() async => false;
}
