// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

// Online registration's screens (lib/site/, decision S16-13) in every
// language on a 360x780 phone: the login at a site, the field's games, the
// registration form with replicas, the kept ticket; the player's chrono
// records with the consent per field, and the club pages (APPS-*).

@Tags(['golden'])
library;

import 'package:atalaia_app/checkin/my_replicas.dart';
import 'package:atalaia_app/l10n/strings.dart';
import 'package:atalaia_app/site/account_screen.dart';
import 'package:atalaia_app/site/chrono_screens.dart';
import 'package:atalaia_app/site/club_screens.dart';
import 'package:atalaia_app/site/hub_share.dart';
import 'package:atalaia_app/site/privacy_notice.dart';
import 'package:atalaia_app/site/privacy_screens.dart';
import 'package:atalaia_app/site/site_api.dart';
import 'package:atalaia_app/site/site_link.dart';
import 'package:atalaia_app/site/site_screens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/fake_site.dart';
import '../support/fakes.dart';

Future<void> phone(WidgetTester tester) async {
  tester.view.physicalSize = const Size(360, 780);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<void> snap(WidgetTester tester, String name, AppLanguage lang) =>
    expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('images/site/${name}_${lang.code}.png'),
    );

final link = SiteGameLink(Uri.parse('https://campo.example.pt'), 'campo-norte');

void main() {
  for (final lang in AppLanguage.values) {
    Future<Harness> start(
      WidgetTester tester,
      FakeSite site, {
      bool loggedIn = true,
    }) async {
      await phone(tester);
      final h = harness(language: lang, siteHttp: site.http);
      if (loggedIn) {
        await h.services.sites
            .of(link.site)
            .login(site.username, site.password);
      } else {
        await h.services.sites.accounts.confirm('${link.site}');
      }
      await h.store.saveList('my_replicas', [
        MyReplica(
          id: 'm1',
          type: 'aeg',
          replicaClass: 'rifle',
          makeModel: 'Tokyo Marui M4',
        ).toJson(),
        MyReplica(id: 'm2', type: 'sniper', replicaClass: 'sniper').toJson(),
      ]);
      return h;
    }

    testWidgets('login (${lang.code})', (tester) async {
      final site = FakeSite();
      final h = await start(tester, site, loggedIn: false);
      await tester.pumpWidget(h.app(home: SiteScreen(link: link)));
      await tester.pumpAndSettle();
      await snap(tester, 'login', lang);
    });

    testWidgets('the field\'s games (${lang.code})', (tester) async {
      final site = FakeSite();
      final h = await start(tester, site);
      await tester.pumpWidget(h.app(home: SiteScreen(link: link)));
      await tester.pumpAndSettle();
      await snap(tester, 'games', lang);
    });

    testWidgets('the account\'s login methods (${lang.code})', (tester) async {
      final site = FakeSite();
      site.identities.add({
        'provider': 'google',
        'label': 'Google',
        'linked_at': '2026-10-01T10:00:00+00:00',
        'last_login_at': '2026-10-20T18:30:00+00:00',
      });
      site.passkeys.add({
        'id': 'k-one',
        'name': 'Pixel',
        'backed_up': true,
        'created_at': '2026-10-02T10:00:00+00:00',
        'last_used_at': null,
      });
      final h = await start(tester, site);
      final session = h.services.sites.of(link.site);
      await tester.pumpWidget(
        harness(
          language: lang,
          siteHttp: site.http,
          authBrowser: FakeAuthBrowser(),
          passkeys: FakePasskeys(),
        ).app(home: SiteAccountScreen(session: session)),
      );
      await tester.pumpAndSettle();
      await snap(tester, 'account', lang);
    });

    testWidgets('the field shows the notice again (${lang.code})', (
      tester,
    ) async {
      final site = FakeSite()
        ..noticeStatus = 'outdated'
        ..noticeShownVersion = '2026-05';
      final h = await start(tester, site);
      await tester.pumpWidget(h.app(home: SiteScreen(link: link)));
      await tester.pumpAndSettle();
      await snap(tester, 'notice_banner', lang);
    });

    testWidgets('the privacy notice shown again (${lang.code})', (
      tester,
    ) async {
      final site = FakeSite()..noticeStatus = 'outdated';
      final h = await start(tester, site);
      final session = h.services.sites.of(link.site);
      await tester.pumpWidget(
        h.app(
          home: PrivacyNoticeScreen(
            session: session,
            again: NoticeState({
              'status': 'outdated',
              'version': '2026-05',
              'current_version': '2026-11',
              'notice_published': true,
            }),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await snap(tester, 'privacy', lang);
    });

    testWidgets('the chrono link between fields (${lang.code})', (
      tester,
    ) async {
      final site = FakeSite()
        ..hosted = true
        ..hubLinked = true
        ..hubSharing = true;
      final h = await start(tester, site);
      final session = h.services.sites.of(link.site);
      await tester.pumpWidget(h.app(home: HubShareScreen(session: session)));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('hub-make')));
      await tester.pumpAndSettle();
      await snap(tester, 'hub_share', lang);
    });

    testWidgets('my chrono records and the consent per field (${lang.code})', (
      tester,
    ) async {
      final site = FakeSite();
      site.consentRecords.add({
        'purpose': 'chrono_sharing',
        'field_id': '0192f3a0-0000-7000-8000-00000000f2e2',
        'withdrawn_at': null,
      });
      final h = await start(tester, site);
      final session = h.services.sites.of(link.site);
      await tester.pumpWidget(h.app(home: MyChronoScreen(session: session)));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -300));
      await tester.pumpAndSettle();
      await snap(tester, 'my_chrono', lang);
    });

    testWidgets('one field\'s chrono records (${lang.code})', (tester) async {
      final site = FakeSite();
      final h = await start(tester, site);
      await tester.pumpWidget(
        h.app(
          home: MyChronoFieldScreen(MyChronoField(site.chronoFields.first)),
        ),
      );
      await tester.pumpAndSettle();
      await snap(tester, 'my_chrono_field', lang);
    });

    testWidgets('the clubs (${lang.code})', (tester) async {
      final site = FakeSite();
      final h = await start(tester, site);
      final session = h.services.sites.of(link.site);
      await tester.pumpWidget(h.app(home: ClubsScreen(session: session)));
      await tester.pumpAndSettle();
      await snap(tester, 'clubs', lang);
    });

    testWidgets('a club, as its admin (${lang.code})', (tester) async {
      final site = FakeSite();
      final h = await start(tester, site);
      final session = h.services.sites.of(link.site);
      await tester.pumpWidget(
        h.app(
          home: ClubScreen(session: session, clubId: 'club-a'),
        ),
      );
      await tester.pumpAndSettle();
      await snap(tester, 'club', lang);
    });

    testWidgets('registering (${lang.code})', (tester) async {
      final site = FakeSite();
      final h = await start(tester, site);
      await tester.pumpWidget(h.app(home: SiteScreen(link: link)));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const Key('site-game-0192f3a0-0000-7000-8000-000000000001')),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('reg-federation')), '12345');
      await tester.tap(find.byKey(const Key('reg-replica-m1')));
      await tester.pumpAndSettle();
      await snap(tester, 'register', lang);
    });

    testWidgets('the ticket (${lang.code})', (tester) async {
      await phone(tester);
      final h = harness(language: lang);
      await tester.pumpWidget(
        h.app(
          home: TicketScreen(
            ticket: KeptTicket(
              site: 'https://campo.example.pt',
              registrationId: '0192f3a0-0000-7000-8000-0000000a0001',
              playerId: 'p-abcdefghijkl',
              ticket: 'x' * 43,
              ticketText:
                  'atalaia:ticket:oWJyaVAZJvOgAAB3AIAAAAAACgABYnBpbnAtYWJjZGVmZ2hpamts',
              gameTitle: 'Domingo de manhã',
              fieldName: 'Campo Norte',
              startsAt: DateTime.utc(2026, 11, 8, 9),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await snap(tester, 'ticket', lang);
    });
  }
}
