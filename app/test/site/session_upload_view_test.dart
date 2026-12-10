// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

// The "My account" block of the after-action view (lib/site/session_upload_view.dart,
// RFC 0000 increment 10): the upload button, what it says while the site does
// not answer, the track's own button (disabled until the game is on the
// account, asking first), removing, the switch of the automatic upload in
// "My games" (off by default), and the texts in every language.

import 'package:atalaia_app/l10n/strings.dart';
import 'package:atalaia_app/l10n/strings_de.dart';
import 'package:atalaia_app/l10n/strings_en.dart';
import 'package:atalaia_app/l10n/strings_pt.dart';
import 'package:atalaia_app/l10n/strings_zh_tw.dart';
import 'package:atalaia_app/session/after_action_screen.dart';
import 'package:atalaia_app/session/session_model.dart';
import 'package:atalaia_app/session/sessions_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/fake_site.dart';
import 'session_upload_test.dart' show finished, id, origin;
import 'site_screens_test.dart' show tapKey;

const s = Strings(AppLanguage.en);

Future<(Harness, FakeSite)> open(
  WidgetTester tester, {
  GameSession? session,
  bool signedIn = true,
  AppLanguage language = AppLanguage.en,
}) async {
  tester.view.physicalSize = const Size(400, 3400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final site = FakeSite();
  final h = harness(language: language, siteHttp: site.http);
  if (signedIn) {
    await h.services.sites.of(origin).login(site.username, site.password);
  }
  final kept = session ?? finished();
  await h.services.sessions.save(kept);
  await tester.pumpWidget(h.app(home: AfterActionScreen(kept)));
  await tester.pumpAndSettle();
  return (h, site);
}

Finder key(String k) => find.byKey(Key(k));

bool enabled(WidgetTester tester, String k) {
  final b = tester.widget<ButtonStyleButton>(key(k));
  return b.onPressed != null;
}

void main() {
  testWidgets('upload to my account, then the track on its own', (
    tester,
  ) async {
    final (_, site) = await open(tester);
    expect(find.text(s.t('upload.title')), findsOneWidget);
    expect(key('aar-upload'), findsOneWidget);
    expect(enabled(tester, 'aar-upload-track'), isFalse); // the game first
    expect(find.text(s.t('upload.track_after')), findsOneWidget);
    await tapKey(tester, 'aar-upload');
    await tester.pumpAndSettle();
    expect(find.textContaining('On your account since'), findsOneWidget);
    expect(find.text(s.t('upload.not_matched')), findsOneWidget);
    expect(key('aar-upload-remove'), findsOneWidget);
    expect(site.requests.where((r) => r.startsWith('PUT')), isEmpty);
    expect(enabled(tester, 'aar-upload-track'), isTrue);
    // the track asks first, and leaves only on the yes
    await tapKey(tester, 'aar-upload-track');
    await tester.pumpAndSettle();
    expect(find.text(s.t('upload.track_confirm_title')), findsOneWidget);
    await tester.tap(find.text(s.t('common.cancel')));
    await tester.pumpAndSettle();
    expect(site.uploadedTracks, isEmpty);
    await tapKey(tester, 'aar-upload-track');
    await tester.pumpAndSettle();
    await tapKey(tester, 'aar-track-upload-yes');
    await tester.pumpAndSettle();
    expect(site.uploadedTracks, hasLength(1));
    expect(find.textContaining('Track on your account since'), findsOneWidget);
    await tapKey(tester, 'aar-track-remove');
    await tester.pumpAndSettle();
    expect(site.uploadedTracks, isEmpty);
    expect(key('aar-upload-track'), findsOneWidget);
  });

  testWidgets('a match with the site\'s own copy of the game is said', (
    tester,
  ) async {
    final site = FakeSite()..sessionMatched = true;
    tester.view.physicalSize = const Size(400, 3400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = harness(language: AppLanguage.en, siteHttp: site.http);
    await h.services.sites.of(origin).login(site.username, site.password);
    final kept = finished();
    await h.services.sessions.save(kept);
    await tester.pumpWidget(h.app(home: AfterActionScreen(kept)));
    await tester.pumpAndSettle();
    await tapKey(tester, 'aar-upload');
    await tester.pumpAndSettle();
    expect(find.text(s.t('upload.matched')), findsOneWidget);
  });

  testWidgets('offline it says it is waiting and goes when tried again', (
    tester,
  ) async {
    final (h, site) = await open(tester);
    site.offline = true;
    await tapKey(tester, 'aar-upload');
    await tester.pumpAndSettle();
    expect(find.text(s.t('upload.waiting')), findsOneWidget);
    expect(key('aar-upload'), findsNothing);
    expect(site.uploadedSessions, isEmpty);
    site.offline = false;
    await tapKey(tester, 'aar-upload-retry');
    await tester.pumpAndSettle();
    expect(find.textContaining('On your account since'), findsOneWidget);
    expect(site.uploadedSessions, hasLength(1));
    expect(h.services.uploads.stateOf(id).uploaded, isTrue);
  });

  testWidgets('a refusal is shown in words and the button stays', (
    tester,
  ) async {
    final (_, site) = await open(tester);
    site.refusals['POST /me/sessions'] = (422, 'session_too_old');
    await tapKey(tester, 'aar-upload');
    await tester.pumpAndSettle();
    expect(
      find.textContaining('the field keeps games for less time'),
      findsOneWidget,
    );
    expect(key('aar-upload'), findsOneWidget);
  });

  testWidgets('with no account it says to sign in and sends nothing', (
    tester,
  ) async {
    final (_, site) = await open(tester, signedIn: false);
    await tapKey(tester, 'aar-upload');
    await tester.pump();
    expect(find.text(s.t('upload.need_account')), findsOneWidget);
    expect(site.uploadedSessions, isEmpty);
  });

  testWidgets('remove from my account asks, deletes the site\'s copy only', (
    tester,
  ) async {
    final (h, site) = await open(tester);
    await tapKey(tester, 'aar-upload');
    await tester.pumpAndSettle();
    await tapKey(tester, 'aar-upload-remove');
    await tester.pumpAndSettle();
    await tapKey(tester, 'aar-upload-remove-yes');
    await tester.pumpAndSettle();
    expect(site.uploadedSessions, isEmpty);
    expect(key('aar-upload'), findsOneWidget);
    expect(await h.services.sessions.open(id), isNotNull);
  });

  testWidgets('removing while offline says nothing was removed', (
    tester,
  ) async {
    final (_, site) = await open(tester);
    await tapKey(tester, 'aar-upload');
    await tester.pumpAndSettle();
    site.offline = true;
    await tapKey(tester, 'aar-upload-remove');
    await tester.pumpAndSettle();
    await tapKey(tester, 'aar-upload-remove-yes');
    await tester.pump();
    expect(find.text(s.t('upload.remove_failed')), findsOneWidget);
    expect(key('aar-upload-remove'), findsOneWidget);
  });

  testWidgets('a session with no track has no track button; an unfinished '
      'one has no block', (tester) async {
    await open(tester, session: finished(track: false));
    expect(key('aar-upload'), findsOneWidget);
    expect(key('aar-upload-track'), findsNothing);
    final open1 = GameSession(
      id: '22222222-2222-4222-8222-222222222222',
      startedAtMs: 1,
      gameName: 'x',
    );
    await open(tester, session: open1);
    expect(key('aar-upload'), findsNothing);
  });

  testWidgets('the switch of the automatic upload is off by default and is '
      'kept', (tester) async {
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = harness(language: AppLanguage.en);
    await tester.pumpWidget(h.app(home: const SessionsScreen()));
    await tester.pumpAndSettle();
    expect(
      tester.widget<SwitchListTile>(key('sessions-auto-upload')).value,
      isFalse,
    );
    expect(find.text(s.t('sessions.auto_upload_hint')), findsOneWidget);
    await tapKey(tester, 'sessions-auto-upload');
    await tester.pumpAndSettle();
    expect((await h.store.loadSettings()).autoUploadSessions, isTrue);
    await tapKey(tester, 'sessions-auto-upload');
    await tester.pumpAndSettle();
    expect((await h.store.loadSettings()).autoUploadSessions, isFalse);
  });

  testWidgets('"My games" says which games are on the account', (tester) async {
    final (h, _) = await open(tester);
    await h.services.uploads.enqueueSession(id);
    await tester.pumpWidget(h.app(home: const SessionsScreen()));
    await tester.pumpAndSettle();
    expect(find.textContaining(s.t('sessions.uploaded')), findsOneWidget);
  });

  group('the texts', () {
    final tables = {
      'en': enStrings,
      'pt': ptStrings,
      'de': deStrings,
      'zh-tw': zhTwStrings,
    };
    final keys = enStrings.keys
        .where((k) => k.startsWith('upload.') || k.startsWith('sessions.auto'))
        .toList();

    test('every text is in the four languages with its placeholders', () {
      expect(keys.length, greaterThan(30));
      for (final e in tables.entries) {
        for (final k in keys) {
          expect(e.value[k], isNotNull, reason: '${e.key} $k');
          expect(e.value[k], isNotEmpty);
          final want = RegExp(r'\{[a-z]+\}')
              .allMatches(enStrings[k]!)
              .map((m) => m[0])
              .toSet();
          final have = RegExp(r'\{[a-z]+\}')
              .allMatches(e.value[k]!)
              .map((m) => m[0])
              .toSet();
          expect(have, want, reason: '${e.key} $k');
        }
      }
    });

    test('pt-PT is impersonal: no "tu", no gendered address', () {
      for (final k in keys) {
        final t = ptStrings[k]!.toLowerCase();
        expect(
          RegExp(r'\b(tu|teu|tua|teus|tuas|ti|contigo)\b').hasMatch(t),
          isFalse,
          reason: k,
        );
      }
    });
  });
}
