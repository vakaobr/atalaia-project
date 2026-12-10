// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

// The player's screen keeps the plan the player was shown in the running
// game's session (accepted RFC, section 9, question 6; decisions PLN-*): when
// the session starts, and again when the stream says the plan changed. It
// reads only what the player's token may already read, and a field with no
// plan keeps none.

import 'package:atalaia_app/l10n/strings.dart';
import 'package:atalaia_app/player/field_feed.dart';
import 'package:atalaia_app/player/player_screens.dart';
import 'package:atalaia_app/storage/app_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../position/floor_and_map_test.dart'
    show FakeFieldHttp, georefApi, json, levelsApi, settle;
import '../support/app_harness.dart';
import '../support/plan_fixtures.dart';
import '../support/session_fixtures.dart';

void main() {
  Future<(FakeFieldHttp, FieldFeed, Harness)> open(
    WidgetTester tester, {
    required List<Map<String, Object?>> Function() features,
  }) async {
    tester.view.physicalSize = const Size(360, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final fd = FieldFeed(
      FieldLink(
        Uri.parse('https://10.0.0.1:8443'),
        'tok',
        field: pinnedField(),
      ),
    );
    addTearDown(fd.dispose);
    fd.onMessage({
      'type': 'hello',
      'game': {
        'id': 1,
        'name': 'Domingo',
        'state': 'running',
        'teams': ['red', 'blue'],
      },
      'me': {'player_id': 'p1', 'role': 'player', 'team': 'red'},
    });
    final http = FakeFieldHttp({
      'GET /field/levels': (_) => json(levelsApi(count: 1, images: false)),
      'GET /field/features': (_) => json({'features': features()}),
      'GET /field/levels/0/georef': (_) => json({'georef': georefApi()}),
    });
    final h = harness(
      language: AppLanguage.en,
      settings: AppSettings(),
      fieldHttp: (_) => http,
    );
    await tester.pumpWidget(
      h.app(
        home: PlayerScreen(link: fd.link, feed: fd),
      ),
    );
    await settle(tester);
    // the feed says again that the game runs: the session starts
    fd.onMessage({'type': 'noop'});
    await settle(tester);
    return (http, fd, h);
  }

  testWidgets('the session starts with the plan the player is shown, and '
      'keeps the new one when it changes', (tester) async {
    var features = planFeatures();
    final (http, fd, h) = await open(tester, features: () => features);
    final kept = await h.services.sessions.forGame('f1', 1);
    expect(kept, isNotNull);
    expect(kept!.plan, isNotNull);
    expect(kept.plan!.features, hasLength(5));
    expect(kept.plan!.levels.single.corners, isNotNull);
    // only reads
    expect(http.calls.every((c) => c.startsWith('GET ')), isTrue);
    expect(http.posted, isEmpty);

    // the GM changed the plan: the stream says so, the session keeps it
    features = planFeatures().take(3).toList();
    fd.onMessage({'type': 'map_features', 'features': features});
    await settle(tester);
    final again = await h.services.sessions.forGame('f1', 1);
    expect(again!.plan!.features, hasLength(3));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a field with no map features keeps no plan', (tester) async {
    final (_, _, h) = await open(tester, features: () => const []);
    final kept = await h.services.sessions.forGame('f1', 1);
    expect(kept, isNotNull);
    expect(kept!.plan, isNull);
  });
}
