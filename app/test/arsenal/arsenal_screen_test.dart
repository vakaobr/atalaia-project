// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

// "My replicas", the arsenal's screens (decisions PRF-6, PRF-7): the list,
// a replica's page with its details, photo and loadouts, and the energy
// estimate that says it is not a chrono reading; reached from the player's
// start screen.

import 'dart:io';
import 'dart:typed_data';

import 'package:atalaia_app/arsenal/arsenal_screen.dart';
import 'package:atalaia_app/checkin/my_replicas.dart';
import 'package:atalaia_app/chrono/limit_template.dart';
import 'package:atalaia_app/l10n/strings.dart';
import 'package:atalaia_app/player/player_screens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/fake_site.dart';
import '../support/fakes.dart';

const id = '6f1d2a3b-4c5d-4e6f-8a9b-0c1d2e3f4a5b';
const s = Strings(AppLanguage.en);
final jpeg = Uint8List.fromList([0xff, 0xd8, 0xff, 0xe0, 0, 16, 1, 2, 3]);

List<LimitTemplate> templates() => [
  LimitTemplate.parse(
    File('lib/chrono/limit_templates/portugal.yaml').readAsStringSync(),
  ),
];

MyReplica m4({List<Loadout>? loadouts, Map<String, String>? ids}) => MyReplica(
  id: id,
  type: 'aeg',
  replicaClass: 'rifle',
  makeModel: 'Tokyo Marui M4',
  replicaIds: ids,
  loadouts: loadouts,
);

Future<Harness> start(
  WidgetTester tester, {
  List<MyReplica> replicas = const [],
  FakePhotos? photos,
  FakeSite? site,
}) async {
  tester.view.physicalSize = const Size(800, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final h = harness(
    language: AppLanguage.en,
    photos: photos ?? FakePhotos(),
    siteHttp: site?.http,
  );
  for (final r in replicas) {
    await h.services.checkins.saveReplica(r);
  }
  if (site != null) {
    await h.services.sites
        .of(Uri.parse('https://site.example'))
        .login(site.username, site.password);
  }
  await tester.pumpWidget(h.app(home: ArsenalScreen(templates: templates())));
  await tester.pumpAndSettle();
  return h;
}

Future<void> openFirst(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('arsenal-$id')));
  await tester.pumpAndSettle();
}

Future<void> tapKey(WidgetTester tester, String key) async {
  await tester.ensureVisible(find.byKey(Key(key)));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(Key(key)));
  await tester.pumpAndSettle();
}

Future<void> pickDropdown(WidgetTester tester, String key, String text) async {
  await tester.tap(find.byKey(Key(key)));
  await tester.pumpAndSettle();
  await tester.tap(find.text(text).last);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the player start screen opens My replicas', (tester) async {
    final h = harness(language: AppLanguage.en);
    await tester.pumpWidget(h.app(home: const PlayerStartScreen()));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('player-arsenal')));
    await tester.tap(find.byKey(const Key('player-arsenal')));
    await tester.pumpAndSettle();
    expect(find.byType(ArsenalScreen), findsOneWidget);
    expect(find.text(s.t('arsenal.intro')), findsOneWidget);
    expect(find.text(s.t('arsenal.none')), findsOneWidget);
  });

  testWidgets('a new replica is added and opened, then its details edited', (
    tester,
  ) async {
    final h = await start(tester);
    await tester.tap(find.byKey(const Key('arsenal-add')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('replica-make')), 'VFC HK416');
    await tester.tap(find.byKey(const Key('replica-save')));
    await tester.pumpAndSettle();
    expect(find.byType(ReplicaScreen), findsOneWidget);
    final added = h.services.checkins.replicas.single;
    expect(added.makeModel, 'VFC HK416');
    expect(added.updatedAt, isNotNull);

    await tester.tap(find.byKey(const Key('replica-edit')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('arsenal-nickname')), ' Rex ');
    await tester.enterText(
      find.byKey(const Key('arsenal-notes')),
      'Hop-up at half.',
    );
    await pickDropdown(tester, 'arsenal-bb', '0.28 g');
    await tester.enterText(find.byKey(const Key('arsenal-weight')), '3,2');
    await tester.tap(find.byKey(const Key('arsenal-save')));
    await tester.pumpAndSettle();
    final r = h.services.checkins.replicas.single;
    expect(r.nickname, 'Rex');
    expect(r.notes, 'Hop-up at half.');
    expect(r.bbWeightG, 0.28);
    expect(r.weightKg, 3.2);
    // The declaration's fields stay as they were.
    expect(r.type, added.type);
    expect(r.replicaClass, added.replicaClass);
    expect(r.makeModel, 'VFC HK416');
    expect(find.text('Rex'), findsWidgets); // the title
    expect(find.text('0.28 g · 3.20 kg'), findsOneWidget);
    expect(find.text('Hop-up at half.'), findsOneWidget);
    // Kept on the phone.
    final kept = await h.store.loadList('my_replicas');
    expect(kept.single['nickname'], 'Rex');

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Rex'), findsOneWidget);
  });

  testWidgets('a weight out of range is refused', (tester) async {
    final h = await start(tester, replicas: [m4()]);
    await openFirst(tester);
    await tester.tap(find.byKey(const Key('replica-edit')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('arsenal-weight')), '25');
    await tester.tap(find.byKey(const Key('arsenal-save')));
    await tester.pumpAndSettle();
    expect(
      find.text(s.t('arsenal.bad_number', {'min': '0.01', 'max': '20'})),
      findsOneWidget,
    );
    expect(h.services.checkins.replicas.single.weightKg, isNull);
  });

  testWidgets('loadouts are added, changed and removed; 8 at most', (
    tester,
  ) async {
    final h = await start(tester, replicas: [m4()]);
    await openFirst(tester);
    expect(find.text(s.t('arsenal.loadout_none')), findsOneWidget);
    await tapKey(tester, 'loadout-add');
    // No name: refused.
    await tester.tap(find.byKey(const Key('loadout-save')));
    await tester.pumpAndSettle();
    expect(find.text(s.t('arsenal.need_name')), findsOneWidget);
    await tester.enterText(find.byKey(const Key('loadout-name')), 'Indoor');
    await pickDropdown(tester, 'loadout-context', 'CQB');
    await pickDropdown(tester, 'loadout-bb', '0.25 g');
    await tester.enterText(find.byKey(const Key('loadout-mags')), '4');
    await tester.enterText(find.byKey(const Key('loadout-extra')), '2.5');
    await tester.tap(find.byKey(const Key('loadout-save')));
    await tester.pumpAndSettle();
    var l = h.services.checkins.replicas.single.loadouts.single;
    expect(l.name, 'Indoor');
    expect(l.context, 'cqb');
    expect(l.bbWeightG, 0.25);
    expect(l.magazines, 4);
    expect(l.extraKg, 2.5);
    expect(
      find.text('CQB · 0.25 g · 4 magazines · 2.50 kg carried'),
      findsOneWidget,
    );

    // Changed in place.
    await tester.tap(find.byKey(Key('loadout-${l.id}')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('loadout-mags')), '1.5');
    await tester.tap(find.byKey(const Key('loadout-save')));
    await tester.pumpAndSettle();
    expect(
      find.text(s.t('arsenal.bad_number', {'min': 0, 'max': 50})),
      findsOneWidget,
    );
    await tester.enterText(find.byKey(const Key('loadout-mags')), '1');
    await tester.tap(find.byKey(const Key('loadout-save')));
    await tester.pumpAndSettle();
    l = h.services.checkins.replicas.single.loadouts.single;
    expect(l.magazines, 1);
    expect(find.textContaining('1 magazine'), findsOneWidget);

    await tapKey(tester, 'loadout-delete-${l.id}');
    expect(h.services.checkins.replicas.single.loadouts, isEmpty);
  });

  testWidgets('with 8 loadouts no more can be added', (tester) async {
    await start(
      tester,
      replicas: [
        m4(
          loadouts: [
            for (var i = 0; i < 8; i++) Loadout(id: 'l$i', name: 'L$i'),
          ],
        ),
      ],
    );
    await openFirst(tester);
    await tester.ensureVisible(find.byKey(const Key('loadout-add')));
    final add = tester.widget<TextButton>(find.byKey(const Key('loadout-add')));
    expect(add.onPressed, isNull);
    expect(find.text(s.t('arsenal.loadout_full', {'max': 8})), findsOneWidget);
  });

  testWidgets('a photo from the camera or the gallery is kept on the phone', (
    tester,
  ) async {
    final photos = FakePhotos(next: jpeg);
    final h = await start(tester, replicas: [m4()], photos: photos);
    await openFirst(tester);
    expect(find.text(s.t('arsenal.photo_note')), findsOneWidget);
    expect(find.byKey(const Key('photo-remove')), findsNothing);
    await tester.tap(find.byKey(const Key('photo-take')));
    await tester.pumpAndSettle();
    expect(photos.asked.single, ('take', 1280));
    expect(await h.store.loadBlob('replica-$id'), jpeg);
    expect(h.services.checkins.replicas.single.photoBlob, 'replica-$id');

    // Not a JPEG: refused, the old photo stays.
    photos.next = Uint8List.fromList([1, 2, 3, 4]);
    await tester.tap(find.byKey(const Key('photo-pick')));
    await tester.pumpAndSettle();
    expect(photos.asked.last, ('pick', 1280));
    expect(find.text(s.t('arsenal.photo_failed')), findsOneWidget);
    expect(await h.store.loadBlob('replica-$id'), jpeg);

    // Cancelled: nothing changes, no error.
    photos.next = null;
    await tester.tap(find.byKey(const Key('photo-pick')));
    await tester.pumpAndSettle();
    expect(find.text(s.t('arsenal.photo_failed')), findsNothing);

    await tester.tap(find.byKey(const Key('photo-remove')));
    await tester.pumpAndSettle();
    expect(await h.store.loadBlob('replica-$id'), isNull);
    expect(h.services.checkins.replicas.single.photoBlob, isNull);
  });

  testWidgets('without a camera or gallery the buttons are not offered', (
    tester,
  ) async {
    await start(
      tester,
      replicas: [m4()],
      photos: FakePhotos(camera: false, gallery: false),
    );
    await openFirst(tester);
    expect(find.byKey(const Key('photo-take')), findsNothing);
    expect(find.byKey(const Key('photo-pick')), findsNothing);
    expect(find.text(s.t('arsenal.photo_unavailable')), findsOneWidget);
  });

  testWidgets('the energy estimate is labelled and compares with the limit', (
    tester,
  ) async {
    await start(
      tester,
      replicas: [
        m4(
          loadouts: [Loadout(id: 'heavy', name: 'Heavy', bbWeightG: 0.30)],
        ),
      ],
    );
    await openFirst(tester);
    expect(find.byKey(const Key('estimate-label')), findsOneWidget);
    expect(find.text(s.t('estimate.label')), findsOneWidget);
    expect(find.byKey(const Key('estimate-none')), findsOneWidget);
    // Portugal's rifle limit: 1.14 J, and the template says it is unverified.
    expect(
      find.text(s.t('estimate.limit', {'class': 'Rifle', 'j': '1.14'})),
      findsOneWidget,
    );
    expect(find.textContaining('unverified'), findsWidgets);

    await tester.enterText(find.byKey(const Key('estimate-speed')), '328');
    await tester.pumpAndSettle();
    expect(find.text(s.t('estimate.typed')), findsOneWidget);
    // 328 fps = 99.97 m/s: 1.00 J with 0.20 g (no usual weight set), 1.50 J
    // with the heavy loadout's 0.30 g.
    expect(
      find.text('Usual BB: 0.20 g at 100.0 m/s, about 1.00 J'),
      findsOneWidget,
    );
    expect(
      find.text('Heavy: 0.30 g at 100.0 m/s, about 1.50 J'),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('estimate-row-usual')),
        matching: find.text(s.t('estimate.level_below')),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('estimate-row-heavy')),
        matching: find.text(s.t('estimate.level_over')),
      ),
      findsOneWidget,
    );
    expect(find.text(s.t('estimate.heavier')), findsOneWidget);

    // The unit turns the figure over.
    await tester.tap(find.text('m/s'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<TextField>(find.byKey(const Key('estimate-speed')))
          .controller!
          .text,
      '100.0',
    );
  });

  testWidgets('the latest chrono reading comes from the logged-in site', (
    tester,
  ) async {
    final site = FakeSite();
    await start(
      tester,
      replicas: [
        m4(ids: {'field-1': 'rep-1'}),
      ],
      site: site,
    );
    await openFirst(tester);
    await tapKey(tester, 'estimate-fetch');
    expect(site.requests.where((r) => r.contains('/me/chrono')), isNotEmpty);
    // Campo Norte's latest reading of rep-1: 110.0 m/s with 0.25 g.
    expect(
      tester
          .widget<TextField>(find.byKey(const Key('estimate-speed')))
          .controller!
          .text,
      '361',
    );
    expect(find.textContaining('Campo Norte'), findsOneWidget);
    expect(
      find.text('Usual BB: 0.20 g at 110.0 m/s, about 1.21 J'),
      findsOneWidget,
    );
  });

  testWidgets('no reading of this replica on the site says so', (tester) async {
    await start(tester, replicas: [m4()], site: FakeSite());
    await openFirst(tester);
    await tapKey(tester, 'estimate-fetch');
    expect(find.text(s.t('estimate.fetch_none')), findsOneWidget);
  });

  testWidgets('without a site login there is no fetch button', (tester) async {
    await start(tester, replicas: [m4()]);
    await openFirst(tester);
    expect(find.byKey(const Key('estimate-fetch')), findsNothing);
  });

  testWidgets('a replica is removed after a confirmation', (tester) async {
    final h = await start(tester, replicas: [m4()]);
    await h.store.saveBlob('replica-$id', jpeg);
    await openFirst(tester);
    await tester.tap(find.byKey(const Key('replica-delete')));
    await tester.pumpAndSettle();
    expect(find.text(s.t('arsenal.delete_text')), findsOneWidget);
    await tester.tap(find.text(s.t('arsenal.delete_yes')));
    await tester.pumpAndSettle();
    expect(h.services.checkins.replicas, isEmpty);
    expect(find.byType(ReplicaScreen), findsNothing);
    expect(find.text(s.t('arsenal.none')), findsOneWidget);
  });

  testWidgets('with 50 replicas the list is full', (tester) async {
    await start(
      tester,
      replicas: [
        for (var i = 0; i < maxMyReplicas; i++)
          MyReplica(id: 'r$i', type: 'aeg', replicaClass: 'rifle'),
      ],
    );
    expect(find.byKey(const Key('arsenal-full')), findsOneWidget);
    final fab = tester.widget<FloatingActionButton>(
      find.byKey(const Key('arsenal-add')),
    );
    expect(fab.onPressed, isNull);
  });
}
