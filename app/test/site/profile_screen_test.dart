// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

// The player's profile on a site server (lib/site/profile_screen.dart, RFC 0000
// increment 9): the call sign rules against the shared vectors
// (protocol/vectors/call_sign.json), the screen against a fake site server
// (test/support/fake_site.dart): a call sign set, refused as taken or as not
// allowed (the latter without a request), removed; the switches; a photo taken
// or picked, cut out when the phone can, confirmed, uploaded, refused, removed;
// and that the profile's texts exist in every language.

import 'dart:typed_data';

import 'package:atalaia_app/l10n/strings.dart';
import 'package:atalaia_app/l10n/strings_de.dart';
import 'package:atalaia_app/l10n/strings_en.dart';
import 'package:atalaia_app/l10n/strings_pt.dart';
import 'package:atalaia_app/l10n/strings_zh_tw.dart';
import 'package:atalaia_app/site/profile_screen.dart';
import 'package:atalaia_app/site/site_client.dart';
import 'package:atalaia_app/site/site_link.dart';
import 'package:atalaia_app/site/site_screens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/fake_site.dart';
import '../support/fakes.dart';
import '../support/vectors.dart';
import 'site_screens_test.dart' show tapKey;

final link = SiteGameLink(Uri.parse('https://campo.example.pt'), 'campo-norte');

/// A JPEG's first bytes: all the app looks at before it asks the server.
Uint8List jpeg([int n = 2000]) =>
    Uint8List.fromList([0xff, 0xd8, 0xff, 0xe0, ...List.filled(n, 7)]);
Uint8List png([int n = 2000]) =>
    Uint8List.fromList([0x89, 0x50, 0x4e, 0x47, ...List.filled(n, 7)]);

Future<FakeSite> open(
  WidgetTester tester, {
  FakePhotos? photos,
  AppLanguage language = AppLanguage.en,
  void Function(FakeSite site)? setUp,
}) async {
  tester.view.physicalSize = const Size(360, 2600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final site = FakeSite();
  setUp?.call(site);
  final h = harness(language: language, siteHttp: site.http, photos: photos);
  final session = h.services.sites.of(link.site);
  await session.login(site.username, site.password);
  await tester.pumpWidget(h.app(home: PlayerProfileScreen(session: session)));
  await tester.pumpAndSettle();
  return site;
}

Future<void> typeCallSign(WidgetTester tester, String text) async {
  await tester.enterText(find.byKey(const Key('profile-call-sign')), text);
  await tapKey(tester, 'profile-save-call-sign');
}

void main() {
  group('call sign rules (call_sign.json)', () {
    final v = loadVectors('call_sign.json');
    for (final text in (v['valid']! as List).cast<String>()) {
      test('valid: ${text.codeUnits}', () {
        expect(callSignProblem(text), isNull);
      });
    }
    for (final text in (v['invalid']! as List).cast<String>()) {
      test('invalid: ${text.codeUnits}', () {
        expect(callSignProblem(text), 'bad_call_sign');
      });
    }
  });

  testWidgets('a new account: no call sign, no photo, the defaults', (
    tester,
  ) async {
    final site = await open(tester);
    expect(site.requests, contains('GET /me/profile'));
    expect(find.byKey(const Key('profile-call-sign-current')), findsOneWidget);
    expect(find.text('No call sign yet.'), findsOneWidget);
    expect(find.byKey(const Key('profile-photo-none')), findsOneWidget);
    expect(find.byKey(const Key('profile-remove-call-sign')), findsNothing);
    expect(find.byKey(const Key('profile-cleared')), findsNothing);
    final board = tester.widget<SwitchListTile>(
      find.byKey(const Key('profile-leaderboard')),
    );
    expect(board.value, isFalse);
  });

  testWidgets('a call sign is saved and shown; another account\'s is refused; '
      'a bad one is refused without asking the server', (tester) async {
    final site = await open(tester);
    await typeCallSign(tester, 'Falcão');
    expect(site.bodies['PATCH /me/profile'], {'call_sign': 'Falcão'});
    expect(find.text('Your call sign: Falcão'), findsOneWidget);
    expect(find.text('Call sign saved.'), findsOneWidget);
    expect(find.byKey(const Key('profile-remove-call-sign')), findsOneWidget);

    await typeCallSign(tester, 'LOBO'); // taken, whatever the case
    expect(
      find.textContaining('Someone on this site server already has'),
      findsOneWidget,
    );
    expect(find.text('Your call sign: Falcão'), findsOneWidget);

    final before = site.requests.length;
    await typeCallSign(tester, 'a');
    expect(find.textContaining('That call sign will not do'), findsOneWidget);
    expect(site.requests.length, before, reason: 'no request for a bad one');
    await typeCallSign(tester, ' Ana');
    expect(site.requests.length, before);
  });

  testWidgets('the call sign is removed after a confirmation', (tester) async {
    final site = await open(tester, setUp: (s) => s.profileCallSign = 'Falcão');
    expect(find.text('Your call sign: Falcão'), findsOneWidget);
    await tapKey(tester, 'profile-remove-call-sign');
    expect(find.text('Remove the call sign?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(site.profileCallSign, 'Falcão');
    await tapKey(tester, 'profile-remove-call-sign');
    await tester.tap(find.widgetWithText(FilledButton, 'Remove'));
    await tester.pumpAndSettle();
    expect(site.profileCallSign, isNull);
    expect(find.text('No call sign yet.'), findsOneWidget);
  });

  testWidgets('the field\'s staff cleared it: the player is told', (
    tester,
  ) async {
    await open(
      tester,
      setUp: (s) => s.profileClearedAt = '2026-12-09T10:00:00+00:00',
    );
    expect(find.byKey(const Key('profile-cleared')), findsOneWidget);
    expect(find.textContaining('removed your call sign on'), findsOneWidget);
  });

  testWidgets('the switches save at once; a leaderboard needs a call sign', (
    tester,
  ) async {
    final site = await open(tester);
    await tapKey(tester, 'profile-kudos-give');
    expect(site.bodies['PATCH /me/profile'], {'kudos_give': false});
    expect(site.profileKudosGive, isFalse);
    expect(find.text('Saved.'), findsOneWidget);

    final before = site.requests.length;
    await tapKey(tester, 'profile-leaderboard');
    expect(site.requests.length, before, reason: 'refused on the phone');
    expect(find.byKey(const Key('profile-error')), findsOneWidget);
    expect(site.profileLeaderboard, isFalse);

    await typeCallSign(tester, 'Falcão');
    await tapKey(tester, 'profile-leaderboard');
    expect(site.profileLeaderboard, isTrue);
  });

  testWidgets('a photo from the gallery: the notice, then the upload', (
    tester,
  ) async {
    final photos = FakePhotos(next: jpeg());
    final site = await open(tester, photos: photos);
    await tapKey(tester, 'profile-photo-gallery');
    expect(photos.asked, [('pick', profilePhotoSide)]);
    expect(find.byKey(const Key('profile-photo-confirm')), findsOneWidget);
    expect(
      find.textContaining('recognisable face is personal data'),
      findsWidgets,
    );
    expect(site.profilePhoto, isNull, reason: 'nothing before the yes');
    await tester.tap(find.byKey(const Key('profile-photo-confirm-yes')));
    await tester.pumpAndSettle();
    expect(site.profilePhoto, jpeg());
    expect(site.profilePhotoType, 'image/jpeg');
    expect(site.requests, contains('PUT /me/profile/photo'));
    expect(find.text('Photo uploaded.'), findsOneWidget);
    expect(find.byKey(const Key('profile-photo-none')), findsNothing);
    expect(find.byKey(const Key('profile-photo-remove')), findsOneWidget);
    expect(site.requests, contains('GET /profiles/u-1/photo'));
  });

  testWidgets('cancelling the camera or the notice uploads nothing', (
    tester,
  ) async {
    final photos = FakePhotos();
    final site = await open(tester, photos: photos);
    await tapKey(tester, 'profile-photo-camera'); // the person cancels
    expect(find.byKey(const Key('profile-photo-confirm')), findsNothing);
    photos.next = jpeg();
    await tapKey(tester, 'profile-photo-camera');
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(site.profilePhoto, isNull);
    expect(site.requests.where((r) => r.startsWith('PUT')), isEmpty);
  });

  testWidgets('the background is cut out where the phone can, and the choice '
      'is the player\'s', (tester) async {
    final photos = FakePhotos(next: jpeg(), canCutout: true, cut: png());
    final site = await open(tester, photos: photos);
    expect(find.byKey(const Key('profile-cutout')), findsOneWidget);
    await tapKey(tester, 'profile-photo-gallery');
    expect(photos.asked, [
      ('pick', profilePhotoSide),
      ('cutout', profileCutoutSide),
    ]);
    await tester.tap(find.byKey(const Key('profile-photo-confirm-yes')));
    await tester.pumpAndSettle();
    expect(site.profilePhotoType, 'image/png');
    expect(site.profilePhoto, png());

    // Switched off: the photo goes as taken.
    photos.asked.clear();
    await tapKey(tester, 'profile-cutout');
    await tapKey(tester, 'profile-photo-gallery');
    expect(photos.asked, [('pick', profilePhotoSide)]);
    await tester.tap(find.byKey(const Key('profile-photo-confirm-yes')));
    await tester.pumpAndSettle();
    expect(site.profilePhotoType, 'image/jpeg');
  });

  testWidgets('no person found, or a cut-out that is too big: the photo as '
      'taken', (tester) async {
    final photos = FakePhotos(next: jpeg(), canCutout: true);
    final site = await open(tester, photos: photos);
    await tapKey(tester, 'profile-photo-gallery'); // cut is null
    await tester.tap(find.byKey(const Key('profile-photo-confirm-yes')));
    await tester.pumpAndSettle();
    expect(site.profilePhotoType, 'image/jpeg');
    photos.cut = png(profilePhotoMaxBytes);
    await tapKey(tester, 'profile-photo-gallery');
    await tester.tap(find.byKey(const Key('profile-photo-confirm-yes')));
    await tester.pumpAndSettle();
    expect(site.profilePhotoType, 'image/jpeg');
  });

  testWidgets('no cut-out switch where the phone cannot', (tester) async {
    await open(tester, photos: FakePhotos());
    expect(find.byKey(const Key('profile-cutout')), findsNothing);
  });

  testWidgets('a photo too big for the server is refused on the phone; one '
      'the server refuses is said so', (tester) async {
    final photos = FakePhotos(next: jpeg(profilePhotoMaxBytes));
    final site = await open(tester, photos: photos);
    await tapKey(tester, 'profile-photo-gallery');
    expect(find.byKey(const Key('profile-photo-confirm')), findsNothing);
    expect(find.textContaining('could not be used'), findsOneWidget);

    photos.next = jpeg(3); // the server finds it damaged (422)
    await tapKey(tester, 'profile-photo-gallery');
    await tester.tap(find.byKey(const Key('profile-photo-confirm-yes')));
    await tester.pumpAndSettle();
    expect(find.textContaining('refused the photo'), findsOneWidget);
    expect(site.profilePhoto, isNull);
  });

  testWidgets('the photo is removed after a confirmation', (tester) async {
    final site = await open(
      tester,
      photos: FakePhotos(),
      setUp: (s) => s.profilePhoto = png(),
    );
    expect(find.byKey(const Key('profile-photo-none')), findsNothing);
    await tapKey(tester, 'profile-photo-remove');
    await tester.tap(find.widgetWithText(FilledButton, 'Remove'));
    await tester.pumpAndSettle();
    expect(site.profilePhoto, isNull);
    expect(find.byKey(const Key('profile-photo-none')), findsOneWidget);
  });

  testWidgets('a server that does not answer is said so', (tester) async {
    tester.view.physicalSize = const Size(360, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final site = FakeSite();
    final h = harness(siteHttp: site.http);
    final session = h.services.sites.of(link.site);
    await session.login(site.username, site.password);
    site.offline = true;
    await tester.pumpWidget(h.app(home: PlayerProfileScreen(session: session)));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('profile-error')), findsOneWidget);
  });

  testWidgets('the field page opens it', (tester) async {
    final site = FakeSite();
    final h = harness(siteHttp: site.http);
    await h.services.sites.of(link.site).login(site.username, site.password);
    await tester.pumpWidget(h.app(home: SiteScreen(link: link)));
    await tester.pumpAndSettle();
    await tapKey(tester, 'site-profile');
    expect(find.byType(PlayerProfileScreen), findsOneWidget);
  });

  group('texts', () {
    final all = {
      'pt': ptStrings,
      'en': enStrings,
      'de': deStrings,
      'zh-tw': zhTwStrings,
    };
    test('every profile text is in all four languages', () {
      final keys = enStrings.keys.where((k) => k.startsWith('profile.'));
      expect(keys.length, greaterThan(40));
      for (final entry in all.entries) {
        for (final k in keys) {
          expect(entry.value.containsKey(k), isTrue, reason: '${entry.key} $k');
        }
      }
    });

    test('every refusal the server gives for the profile has words', () {
      for (final code in [
        'call_sign_taken',
        'bad_call_sign',
        'call_sign_required',
        'photo_refused',
      ]) {
        expect(enStrings.containsKey('profile.e.$code'), isTrue, reason: code);
      }
    });

    test('the call sign is "indicativo" in Portuguese, never the replica\'s '
        'alcunha', () {
      expect(ptStrings['profile.cs_title'], 'Indicativo');
      expect(ptStrings['profile.cs_rules'], isNot(contains('alcunha')));
    });
  });

  test('the site client sends a file as it is', () {
    final raw = RawBody(Uint8List.fromList([1, 2, 3]), 'image/png');
    expect(raw.contentType, 'image/png');
    expect(raw.bytes, [1, 2, 3]);
  });
}
