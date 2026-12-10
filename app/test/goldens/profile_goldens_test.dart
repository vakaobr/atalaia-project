// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

// The player's profile on a site server (lib/site/profile_screen.dart, RFC 0000
// increment 9) in every language on a 360-wide phone: a profile with a call
// sign, a photo kept and the cut-out offered; a new account with the field's
// staff notice that a call sign was cleared; and the notice shown before a
// photo is uploaded.

@Tags(['golden'])
library;

import 'dart:typed_data';

import 'package:atalaia_app/l10n/strings.dart';
import 'package:atalaia_app/site/profile_screen.dart';
import 'package:atalaia_app/site/site_link.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/fake_site.dart';
import '../support/fakes.dart';
import '../site/site_screens_test.dart' show tapKey;

final link = SiteGameLink(Uri.parse('https://campo.example.pt'), 'campo-norte');

Future<void> snap(WidgetTester tester, String name, AppLanguage lang) =>
    expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('images/profile/${name}_${lang.code}.png'),
    );

void main() {
  for (final lang in AppLanguage.values) {
    Future<void> open(
      WidgetTester tester,
      FakeSite site, {
      FakePhotos? photos,
    }) async {
      tester.view.physicalSize = const Size(360, 1500);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      // The photo's bytes are not fetched: the screen shows its placeholder,
      // so the images do not depend on how the test machine decodes a file.
      site.refusals['GET /profiles/u-1/photo'] = (404, 'photo_not_found');
      final h = harness(language: lang, siteHttp: site.http, photos: photos);
      final session = h.services.sites.of(link.site);
      await session.login(site.username, site.password);
      await tester.pumpWidget(
        h.app(home: PlayerProfileScreen(session: session)),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('a profile with a call sign and a photo (${lang.code})', (
      tester,
    ) async {
      final site = FakeSite()
        ..profileCallSign = 'Falcão'
        ..profileLeaderboard = true
        ..profileKudosGive = false
        ..profilePhoto = Uint8List.fromList([0x89, 0x50, 0x4e, 0x47, 1, 2, 3]);
      await open(tester, site, photos: FakePhotos(canCutout: true));
      await snap(tester, 'profile', lang);
    });

    testWidgets('a new account whose call sign was cleared (${lang.code})', (
      tester,
    ) async {
      final site = FakeSite()..profileClearedAt = '2026-12-09T10:00:00+00:00';
      await open(tester, site, photos: FakePhotos());
      await snap(tester, 'profile_new', lang);
    });

    testWidgets('the notice before a photo is uploaded (${lang.code})', (
      tester,
    ) async {
      final photos = FakePhotos(
        next: Uint8List.fromList([0xff, 0xd8, 0xff, 1]),
      );
      await open(tester, FakeSite(), photos: photos);
      await tapKey(tester, 'profile-photo-gallery');
      expect(find.byKey(const Key('profile-photo-confirm')), findsOneWidget);
      await snap(tester, 'profile_photo_notice', lang);
    });
  }
}
