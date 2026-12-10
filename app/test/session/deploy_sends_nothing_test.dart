// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

// The deploy screen sends NOTHING to the controller (decision PRF-13, draft
// RFC "player profile, game session and after-action", section 3): no
// network call and no game event comes out of a self-reported action, a
// session starting or ending, the kit choice or the note. Two guards: a
// fake client that fails the test on any request, and a look at what the
// session code can reach.

import 'dart:io';

import 'package:atalaia_app/checkin/checkin_client.dart';
import 'package:atalaia_app/l10n/strings.dart';
import 'package:atalaia_app/platform/location.dart';
import 'package:atalaia_app/player/player_screens.dart';
import 'package:atalaia_app/session/deploy_screen.dart';
import 'package:atalaia_app/session/session_model.dart';
import 'package:atalaia_app/site/site_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../position/track_recorder_test.dart' show FakeLocation;
import '../support/session_fixtures.dart';

/// Every request fails the test.
class ForbiddenField implements FieldHttp {
  final calls = <String>[];
  @override
  Future<FieldResponse> send(
    String method,
    String path, {
    Object? body,
    String? token,
  }) async {
    calls.add('$method $path');
    fail('the deploy screen sent $method $path to the controller');
  }
}

/// A site server that fails the test when it is asked anything.
class ForbiddenSite implements SiteHttp {
  @override
  Future<SiteResponse> send(
    String method,
    String path, {
    Object? body,
    String? bearer,
    String? refreshToken,
  }) async {
    fail('the deploy screen sent $method $path to a site server');
  }
}

/// A field that records every request and answers a read.
class ReadOnlyField implements FieldHttp {
  final calls = <String>[];
  @override
  Future<FieldResponse> send(
    String method,
    String path, {
    Object? body,
    String? token,
  }) async {
    calls.add('$method $path');
    return const FieldResponse(404, null);
  }
}

Future<void> tapKey(WidgetTester tester, String key) async {
  await tester.ensureVisible(find.byKey(Key(key)));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(Key(key)));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a manual session, every action: no controller, no site', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final field = ForbiddenField();
    final h = harness(
      language: AppLanguage.en,
      fieldHttp: (_) => field,
      siteHttp: (_) => ForbiddenSite(),
    );
    await tester.pumpWidget(h.app(home: const DeployScreen()));
    await tester.pumpAndSettle();
    await tapKey(tester, 'deploy-start');
    for (final type in ['hit', 'respawned', 'healed', 'kill']) {
      await tapKey(tester, 'deploy-self-$type');
    }
    await tapKey(tester, 'deploy-undo');
    await tapKey(tester, 'deploy-self-note');
    await tester.enterText(find.byKey(const Key('deploy-note-text')), 'ouch');
    await tapKey(tester, 'deploy-note-save');
    await tapKey(tester, 'deploy-screen-on');
    await tapKey(tester, 'deploy-end');
    expect(field.calls, isEmpty);
    // the phone's own controller was not started, no game input was made
    expect(h.controllerRuns, isEmpty);
    expect(h.controllerBoots, isEmpty);
  });

  testWidgets('the player view: a game, the deploy screen, a whole session', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final clock = Clock();
    final feed = playerFeed(clock: clock);
    addTearDown(feed.dispose);
    final field = ReadOnlyField();
    final h = harness(
      language: AppLanguage.en,
      fieldHttp: (_) => field,
      siteHttp: (_) => ForbiddenSite(),
    );
    await tester.pumpWidget(
      h.app(
        home: PlayerScreen(link: feed.link, feed: feed),
      ),
    );
    await tester.pumpAndSettle();
    // what the player view itself reads (the field plan, the branding) is
    // read-only: nothing here writes
    expect(field.calls.where((c) => !c.startsWith('GET ')), isEmpty);
    final before = List.of(field.calls);
    final feedEventsBefore = feed.events.length;

    await tapKey(tester, 'player-deploy');
    expect(find.byKey(const Key('deploy-self-hit')), findsOneWidget);
    for (final type in ['hit', 'respawned', 'healed', 'kill']) {
      await tapKey(tester, 'deploy-self-$type');
    }
    // the taps above resolved the timer; the player sets their own time: still nothing sent
    expect(find.byKey(const Key('timer-clock')), findsNothing);
    await tapKey(tester, 'timer-own');
    await tester.enterText(find.byKey(const Key('timer-own-field')), '90');
    await tester.tap(find.text(const Strings(AppLanguage.en).t('common.save')));
    await tester.pumpAndSettle();
    await tapKey(tester, 'deploy-self-note');
    await tester.enterText(find.byKey(const Key('deploy-note-text')), 'ouch');
    await tapKey(tester, 'deploy-note-save');
    await tapKey(tester, 'deploy-undo');
    await tapKey(tester, 'deploy-end');
    await tapKey(tester, 'deploy-end-yes');
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(
      field.calls,
      before,
      reason: 'no request at all came out of the deploy screen',
    );
    expect(field.calls.where((c) => !c.startsWith('GET ')), isEmpty);
    expect(feed.events.length, feedEventsBefore, reason: 'no game event');
    expect(h.controllerRuns, isEmpty);
    // the session is there, on the phone
    final saved = await h.services.sessions.forGame('f1', 7);
    expect(saved, isNotNull);
    // four buttons and a note, and the note undone
    expect(saved!.count(EntryKind.self), 4);
    expect(saved.ended, isTrue);
  });

  testWidgets('the track switch, on: still nothing sent (a manual session)', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final field = ForbiddenField();
    final loc = FakeLocation();
    final h = harness(
      language: AppLanguage.en,
      fieldHttp: (_) => field,
      siteHttp: (_) => ForbiddenSite(),
      location: loc,
    );
    h.device.granted.add('ACCESS_FINE_LOCATION');
    await tester.pumpWidget(h.app(home: const DeployScreen()));
    await tester.pumpAndSettle();
    await tapKey(tester, 'deploy-start');
    await tapKey(tester, 'track-switch');
    await tapKey(tester, 'track-why-yes');
    for (var i = 0; i < 3; i++) {
      loc.out.add(
        LocationFix(
          lat: 38.0005,
          lon: -8.9995,
          tMs: DateTime.now().millisecondsSinceEpoch + i * 10000,
        ),
      );
      await tester.pump();
    }
    await tapKey(tester, 'deploy-end');
    expect(field.calls, isEmpty);
    expect(h.controllerRuns, isEmpty);
    expect(h.controllerBoots, isEmpty);
    // the track is in the session on the phone, and only there
    final saved = (await h.services.sessions.open(
      h.services.sessions.summaries.single.id,
    ))!;
    expect(saved.trackOn, isTrue);
    expect(saved.trackPoints, isNotEmpty);
  });

  testWidgets('the player view, track on, with the fixes coming: no write', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final clock = Clock();
    final feed = playerFeed(clock: clock);
    addTearDown(feed.dispose);
    final field = ReadOnlyField();
    final loc = FakeLocation();
    final h = harness(
      language: AppLanguage.en,
      fieldHttp: (_) => field,
      siteHttp: (_) => ForbiddenSite(),
      location: loc,
    );
    h.device.granted.add('ACCESS_FINE_LOCATION');
    await tester.pumpWidget(
      h.app(
        home: PlayerScreen(link: feed.link, feed: feed),
      ),
    );
    await tester.pumpAndSettle();
    final eventsBefore = feed.events.length;
    await tapKey(tester, 'track-switch');
    await tapKey(tester, 'track-why-yes');
    for (var i = 0; i < 3; i++) {
      loc.out.add(
        LocationFix(
          lat: 38.0005,
          lon: -8.9995,
          tMs: DateTime.now().millisecondsSinceEpoch + i * 10000,
        ),
      );
      await tester.pump();
    }
    expect(
      field.calls.where((c) => !c.startsWith('GET ')),
      isEmpty,
      reason: 'the boundary is read, nothing is written',
    );
    expect(feed.events.length, eventsBefore);
    expect(h.controllerRuns, isEmpty);
    // the service that keeps a locked phone recording was asked for
    expect(h.foreground.calls.where((c) => c.startsWith('start')), isNotEmpty);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });

  test(
    'the feed has no way to send, and the session code reaches no client',
    () {
      // FeedSocket only reads: the stream is the one channel to the controller.
      final socketApi = File('lib/player/field_feed.dart').readAsStringSync();
      final iface = RegExp(r'abstract interface class FeedSocket \{[^}]*\}')
          .firstMatch(socketApi)!
          .group(0)!;
      expect(iface, isNot(contains('send')));
      expect(iface, isNot(contains('add(')));

      // The timer (increment 3) reads the recorder and the feed and buzzes
      // the phone: its imports are these and nothing else.
      final timerSource = File('lib/session/session_timer.dart')
          .readAsStringSync();
      final imports = {
        for (final m in RegExp(
          r"^import '([^']+)';",
          multiLine: true,
        ).allMatches(timerSource))
          m.group(1),
      };
      expect(imports, {
        'dart:async',
        'package:flutter/foundation.dart',
        '../player/field_feed.dart',
        'session_model.dart',
        'session_recorder.dart',
      });

      final forbidden = [
        'checkin_client',
        'site_client',
        'site_api',
        'dart:io',
        'package:http',
        'controller/',
        'platform/channels',
        'WebSocket',
        'FieldHttp',
        'CheckinClient',
      ];
      // The track's own code (increment 5) reads the phone's fixes and writes
      // the session: no client either.
      final trackFiles = [
        for (final f in Directory('lib/session').listSync().whereType<File>())
          f,
        File('lib/position/track_recorder.dart'),
        File('lib/position/track_switch.dart'),
      ];
      for (final f in trackFiles) {
        final text = f.readAsStringSync();
        for (final word in forbidden) {
          expect(
            text.contains(word),
            isFalse,
            reason: '${f.path} must not reach $word (PRF-13)',
          );
        }
      }
    },
  );
}
