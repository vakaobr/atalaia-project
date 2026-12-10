// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

// Kudos, the inbox and the leaderboards on a site server (lib/site/
// kudos_screen.dart, inbox_screen.dart, inbox_controller.dart,
// leaderboard_screens.dart; RFC 0000 increment 12) against a fake site server
// (test/support/fake_site.dart): the kudos screen from the after-action
// view's "My account" block, its states and refusals; the inbox, its badge,
// the polling every interval and the local notification fired once and never
// for an item already announced or while the inbox is open; the boards with
// the "you" row, the hidden count and the opt-in hint; and that nothing here
// asks for a photo or sends anything the player noted down. No clock is read:
// every date is a string the fake server sends, and the polling interval is
// injected.

import 'package:atalaia_app/l10n/strings.dart';
import 'package:atalaia_app/session/after_action_screen.dart';
import 'package:atalaia_app/site/inbox_controller.dart';
import 'package:atalaia_app/site/inbox_screen.dart';
import 'package:atalaia_app/site/kudos_api.dart';
import 'package:atalaia_app/site/leaderboard_screens.dart';
import 'package:atalaia_app/site/site_client.dart' show SiteSession;
import 'package:atalaia_app/site/site_screens.dart' show SiteScreen;
import 'package:atalaia_app/site/site_link.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/fake_site.dart';
import 'session_upload_test.dart' show finished, origin;
import 'site_screens_test.dart' show tapKey;

const s = Strings(AppLanguage.en);
const ana = {'user_id': 'u-ana', 'call_sign': 'Ana'};
const rui = {'user_id': 'u-rui', 'call_sign': 'Rui'};

Finder key(String k) => find.byKey(Key(k));

void kudosSetUp(FakeSite site) {
  site.sessionMatched = true;
  site.kudosCandidates.addAll([ana, rui]);
}

Future<(Harness, FakeSite)> afterAction(
  WidgetTester tester, {
  void Function(FakeSite site)? setUp,
  bool upload = true,
  AppLanguage language = AppLanguage.en,
}) async {
  tester.view.physicalSize = const Size(400, 3400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final site = FakeSite();
  (setUp ?? kudosSetUp)(site);
  final h = harness(language: language, siteHttp: site.http);
  await h.services.sites.of(origin).login(site.username, site.password);
  final kept = finished();
  await h.services.sessions.save(kept);
  await tester.pumpWidget(h.app(home: AfterActionScreen(kept)));
  await tester.pumpAndSettle();
  if (upload) {
    await tapKey(tester, 'aar-upload');
    await tester.pumpAndSettle();
  }
  return (h, site);
}

Future<(Harness, FakeSite)> screen(
  WidgetTester tester,
  Widget Function(SiteSession) build, {
  void Function(FakeSite site)? setUp,
  AppLanguage language = AppLanguage.en,
  bool polling = false,
  Duration interval = const Duration(minutes: 15),
}) async {
  tester.view.physicalSize = const Size(360, 2000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final site = FakeSite();
  setUp?.call(site);
  final h = harness(
    language: language,
    siteHttp: site.http,
    inboxPolling: polling,
    inboxInterval: interval,
  );
  final session = h.services.sites.of(origin);
  await session.login(site.username, site.password);
  await tester.pumpWidget(h.app(home: build(session)));
  await tester.pumpAndSettle();
  return (h, site);
}

Map<String, Object?> note(
  String nid,
  String kind, {
  Map<String, Object?> text = const {},
  bool read = false,
}) => {
  'id': nid,
  'kind': kind,
  'created_at': '2026-12-10T12:00:00+00:00',
  'read_at': read ? '2026-12-10T12:01:00+00:00' : null,
  'text': text,
};

Map<String, Object?> board({
  String bid = 'b1',
  bool frozen = false,
  List<String> metrics = const ['games_played', 'wins'],
}) => {
  'id': bid,
  'title': 'Open day',
  'metrics': metrics,
  'starts_at': '2026-12-06T12:00:00+00:00',
  'ends_at': '2026-12-07T12:00:00+00:00',
  'public': false,
  'frozen': frozen,
  'published': true,
};

void main() {
  group('kudos from the after-action view', () {
    testWidgets('the button waits for the upload, then lists the players', (
      tester,
    ) async {
      final (_, site) = await afterAction(tester, upload: false);
      expect(key('aar-kudos'), findsNothing);
      await tapKey(tester, 'aar-upload');
      await tester.pumpAndSettle();
      await tapKey(tester, 'aar-kudos');
      await tester.pumpAndSettle();
      expect(key('kudos-u-ana'), findsOneWidget);
      expect(key('kudos-u-rui'), findsOneWidget);
      expect(find.textContaining('You can give kudos until'), findsOneWidget);
      expect(
        site.requests,
        contains('GET /games/${site.kudosGameId}/kudos-candidates'),
      );
    });

    testWidgets('a thumbs-up goes once, the player shows as given', (
      tester,
    ) async {
      final (_, site) = await afterAction(tester);
      await tapKey(tester, 'aar-kudos');
      await tester.pumpAndSettle();
      await tester.tap(key('kudos-give-u-ana'));
      await tester.pumpAndSettle();
      expect(site.kudosGivenTo, {'u-ana'});
      expect(key('kudos-given-u-ana'), findsOneWidget);
      expect(key('kudos-give-u-ana'), findsNothing);
      expect(find.text('Kudos sent to Ana.'), findsOneWidget);
      // no body, no text: the post carries nothing
      expect(
        site.bodies['POST /games/${site.kudosGameId}/kudos/u-ana'],
        isNull,
      );
    });

    testWidgets('a refusal from the site is shown in words', (tester) async {
      final (_, site) = await afterAction(tester);
      await tapKey(tester, 'aar-kudos');
      await tester.pumpAndSettle();
      site.refusals['POST /games/${site.kudosGameId}/kudos/u-rui'] = (
        409,
        'kudos_given',
      );
      await tester.tap(key('kudos-give-u-rui'));
      await tester.pumpAndSettle();
      expect(find.text(s.t('kudos.e.kudos_given')), findsOneWidget);
    });

    testWidgets('a closed window gives no buttons', (tester) async {
      final (_, _) = await afterAction(
        tester,
        setUp: (site) {
          kudosSetUp(site);
          site.kudosOpen = false;
        },
      );
      await tapKey(tester, 'aar-kudos');
      await tester.pumpAndSettle();
      expect(find.text(s.t('kudos.closed')), findsOneWidget);
      expect(
        tester.widget<IconButton>(key('kudos-give-u-ana')).onPressed,
        isNull,
      );
    });

    testWidgets('giving turned off in the profile is said', (tester) async {
      final (_, _) = await afterAction(
        tester,
        setUp: (site) {
          kudosSetUp(site);
          site.kudosCanGive = false;
        },
      );
      await tapKey(tester, 'aar-kudos');
      await tester.pumpAndSettle();
      expect(
        tester.widget<IconButton>(key('kudos-give-u-ana')).onPressed,
        isNull,
      );
    });

    testWidgets('a game the site has not matched yet says so', (tester) async {
      final (_, _) = await afterAction(
        tester,
        setUp: (site) => site.sessionMatched = false,
      );
      await tapKey(tester, 'aar-kudos');
      await tester.pumpAndSettle();
      expect(find.text(s.t('kudos.no_game')), findsOneWidget);
      expect(key('kudos-retry'), findsOneWidget);
    });

    testWidgets('no one to thank, and an error the site gave', (tester) async {
      final (_, site) = await afterAction(
        tester,
        setUp: (site) => site.sessionMatched = true,
      );
      site.refusals['GET /games/${site.kudosGameId}/kudos-candidates'] = (
        404,
        'kudos_disabled',
      );
      await tapKey(tester, 'aar-kudos');
      await tester.pumpAndSettle();
      expect(find.text(s.t('kudos.e.kudos_disabled')), findsOneWidget);
      await tester.tap(key('kudos-retry'));
      await tester.pumpAndSettle();
      expect(key('kudos-none'), findsOneWidget);
    });
  });

  group('the inbox', () {
    testWidgets(
      'lists what the site kept in the app\'s language and marks read',
      (tester) async {
        final (_, site) = await screen(
          tester,
          (x) => InboxScreen(session: x),
          setUp: (site) {
            site.inbox.addAll([
              note('n1', 'kudos_received', text: {'call_sign': 'Ana'}),
              note(
                'n2',
                'achievement_earned',
                text: {'achievement': 'First game'},
              ),
              note(
                'n3',
                'kudos_received',
                text: {'call_sign': null},
                read: true,
              ),
            ]);
            site.kudosReceived.add({
              'id': 'k1',
              'from_call_sign': 'Ana',
              'game': {'id': 'g', 'name': 'Domingo de manhã'},
              'created_at': '2026-12-10T12:00:00+00:00',
              'seen': false,
            });
          },
        );
        expect(site.inboxLang, 'en');
        expect(find.text('Ana gave you kudos.'), findsOneWidget);
        expect(find.text('Achievement earned: First game'), findsOneWidget);
        expect(find.text('A player gave you kudos.'), findsOneWidget);
        expect(find.text('2 unread'), findsOneWidget);
        expect(key('inbox-kudos-k1'), findsOneWidget);
        await tester.tap(key('inbox-n1'));
        await tester.pumpAndSettle();
        expect(find.text('1 unread'), findsOneWidget);
        await tester.tap(key('inbox-mark-all'));
        await tester.pumpAndSettle();
        expect(site.inboxUnread, 0);
        expect(key('inbox-mark-all'), findsNothing);
      },
    );

    testWidgets('an empty inbox, and the permission asked once', (
      tester,
    ) async {
      final (h, _) = await screen(tester, (x) => InboxScreen(session: x));
      expect(key('inbox-none'), findsOneWidget);
      expect(h.notifications.permissionAsked, 1);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        h.app(home: InboxScreen(session: h.services.sites.of(origin))),
      );
      await tester.pumpAndSettle();
      expect(h.notifications.permissionAsked, 1); // remembered
    });

    testWidgets('notifications turned off are said, the list still shows', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 2000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final site = FakeSite()..inbox.add(note('n1', 'kudos_received'));
      final h = harness(language: AppLanguage.en, siteHttp: site.http);
      h.notifications.allowed = false;
      final session = h.services.sites.of(origin);
      await session.login(site.username, site.password);
      await tester.pumpWidget(h.app(home: InboxScreen(session: session)));
      await tester.pumpAndSettle();
      expect(key('inbox-perm-off'), findsOneWidget);
      expect(key('inbox-n1'), findsOneWidget);
    });

    testWidgets('an offline site shows the error and no list', (tester) async {
      final (_, site) = await screen(tester, (x) => InboxScreen(session: x));
      site.offline = true;
      await tester.tap(key('inbox-refresh'));
      await tester.pumpAndSettle();
      expect(key('inbox-error'), findsOneWidget);
    });

    testWidgets('the site page has the entry with the badge', (tester) async {
      tester.view.physicalSize = const Size(400, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final site = FakeSite()
        ..inbox.add(note('n1', 'kudos_received', text: {'call_sign': 'Ana'}));
      final h = harness(
        language: AppLanguage.en,
        siteHttp: site.http,
        inboxPolling: true,
      );
      await h.services.sites.of(origin).login(site.username, site.password);
      await tester.pumpWidget(
        h.app(home: SiteScreen(link: SiteGameLink(origin, site.slug))),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(key('site-inbox'));
      await tester.pumpAndSettle();
      expect(key('site-inbox-badge'), findsOneWidget);
      expect(find.textContaining('1 unread'), findsWidgets);
      await tapKey(tester, 'site-leaderboards');
      await tester.pumpAndSettle();
      expect(key('boards-none'), findsOneWidget);
    });
  });

  group('polling and local notifications', () {
    testWidgets('looks again every interval and announces an item once', (
      tester,
    ) async {
      final (h, site) = await screen(
        tester,
        (_) => const SizedBox(),
        polling: true,
        interval: const Duration(minutes: 15),
      );
      final shown = h.notifications.shown;
      await tester.pump(const Duration(minutes: 15));
      expect(shown, isEmpty);
      site.inbox.add(note('n1', 'kudos_received', text: {'call_sign': 'Ana'}));
      await tester.pump(const Duration(minutes: 15));
      await tester.pumpAndSettle();
      expect(shown.map((n) => n.text), ['Ana gave you kudos.']);
      expect(shown.single.title, 'Atalaia');
      expect(h.services.inbox.unread, 1);
      // the same unread item again: not announced twice
      await tester.pump(const Duration(minutes: 15));
      await tester.pumpAndSettle();
      expect(shown, hasLength(1));
      // a new one is
      site.inbox.add(
        note('n2', 'achievement_earned', text: {'achievement': 'First game'}),
      );
      await tester.pump(const Duration(minutes: 15));
      await tester.pumpAndSettle();
      expect(shown, hasLength(2));
      expect(h.services.inbox.unread, 2);
      h.services.inbox.stop();
    });

    testWidgets('what was announced before a restart is not announced again', (
      tester,
    ) async {
      final (h, site) = await screen(
        tester,
        (_) => const SizedBox(),
        setUp: (site) => site.inbox.add(note('n1', 'kudos_received')),
      );
      h.services.inbox.start(() => const Strings(AppLanguage.en));
      await tester.pumpAndSettle();
      await h.services.inbox.poll();
      expect(h.notifications.shown, hasLength(1)); // once, not once per look
      h.services.inbox.stop();
      final again = InboxController(h.store, h.services.sites, h.notifications);
      again.start(() => const Strings(AppLanguage.en));
      await tester.pumpAndSettle();
      expect(h.notifications.shown, hasLength(1));
      expect(site.inboxUnread, 1);
      again.dispose();
    });

    testWidgets('nothing is announced while the inbox screen is open', (
      tester,
    ) async {
      final (h, site) = await screen(tester, (x) => InboxScreen(session: x));
      h.services.inbox.start(() => const Strings(AppLanguage.en));
      site.inbox.add(note('n1', 'kudos_received', text: {'call_sign': 'Ana'}));
      await tester.pumpAndSettle();
      await h.services.inbox.poll();
      expect(h.notifications.shown, isEmpty);
      // and it is not announced after the screen closes either: it was shown
      await tester.pumpWidget(const SizedBox());
      await h.services.inbox.poll();
      expect(h.notifications.shown, isEmpty);
      h.services.inbox.stop();
    });

    testWidgets('many new items make one notification', (tester) async {
      final (h, _) = await screen(
        tester,
        (_) => const SizedBox(),
        setUp: (site) {
          for (var i = 0; i < 5; i++) {
            site.inbox.add(note('n$i', 'kudos_received'));
          }
        },
      );
      h.services.inbox.start(() => const Strings(AppLanguage.en));
      await tester.pumpAndSettle();
      h.services.inbox.stop();
      expect(h.notifications.shown.map((n) => n.text), [
        '5 new in your inbox.',
      ]);
    });

    testWidgets('notifications refused: the badge still counts', (
      tester,
    ) async {
      final (h, _) = await screen(
        tester,
        (_) => const SizedBox(),
        setUp: (site) => site.inbox.add(note('n1', 'kudos_received')),
      );
      h.notifications.allowed = false;
      h.services.inbox.start(() => const Strings(AppLanguage.en));
      await tester.pumpAndSettle();
      h.services.inbox.stop();
      expect(h.notifications.shown, isEmpty);
      expect(h.services.inbox.unread, 1);
    });

    testWidgets('a site that does not answer is skipped quietly', (
      tester,
    ) async {
      final (h, site) = await screen(tester, (_) => const SizedBox());
      site.offline = true;
      await h.services.inbox.poll();
      expect(h.notifications.shown, isEmpty);
    });

    testWidgets('the sentence of every kind and language', (tester) async {
      final kinds = [
        InboxItem(note('a', 'kudos_received', text: {'call_sign': 'Ana'})),
        InboxItem(note('b', 'leaderboard_published', text: {'board': 'X'})),
        InboxItem(note('c', 'something_new')),
      ];
      for (final lang in AppLanguage.values) {
        for (final k in kinds) {
          expect(inboxSentence(Strings(lang), k), isNotEmpty);
        }
      }
    });
  });

  group('leaderboards', () {
    void rows(FakeSite site) {
      site.profileCallSign = 'Falcão';
      site.profileLeaderboard = true;
      site.boards.add(board());
      site.boardRows['b1'] = [
        {
          'rank': 1,
          'call_sign': 'Ana',
          'you': false,
          'values': {'games_played': 5, 'wins': 4},
        },
        {
          'rank': 2,
          'call_sign': 'Falcão',
          'you': true,
          'values': {'games_played': 4, 'wins': 2},
        },
      ];
      site.boardHidden = 3;
    }

    testWidgets('the boards of a field, a board with the you row', (
      tester,
    ) async {
      final (_, site) = await screen(
        tester,
        (x) => LeaderboardsScreen(session: x, fieldId: 'f1'),
        setUp: rows,
      );
      expect(key('boards-not-opted'), findsNothing);
      expect(find.text('Open day'), findsOneWidget);
      await tester.tap(key('board-b1'));
      await tester.pumpAndSettle();
      expect(find.text('Ana'), findsOneWidget);
      expect(find.text('Falcão · You'), findsOneWidget);
      expect(find.text('Games played: 5'), findsOneWidget);
      expect(find.text('3 players chose not to appear.'), findsOneWidget);
      expect(key('board-state'), findsOneWidget);
      expect(find.text(s.t('board.live')), findsOneWidget);
      // call signs only: no photo is asked for
      expect(site.requests.where((r) => r.contains('photo')), isEmpty);
    });

    testWidgets('a frozen board says it is final', (tester) async {
      await screen(
        tester,
        (x) => LeaderboardScreen(
          session: x,
          board: BoardSummary(board(frozen: true)),
        ),
        setUp: (site) {
          rows(site);
          site.boards
            ..clear()
            ..add(board(frozen: true));
        },
      );
      expect(find.text(s.t('board.frozen')), findsOneWidget);
    });

    testWidgets('a player who is not opted in is told where to turn it on', (
      tester,
    ) async {
      await screen(
        tester,
        (x) => LeaderboardsScreen(session: x, fieldId: 'f1'),
        setUp: (site) => site.boards.add(board()),
      );
      expect(key('boards-not-opted'), findsOneWidget);
      await tester.tap(key('boards-open-profile'));
      await tester.pumpAndSettle();
      expect(key('profile-leaderboard'), findsOneWidget);
    });

    testWidgets('a board that is gone and an empty one', (tester) async {
      await screen(
        tester,
        (x) => LeaderboardScreen(session: x, board: BoardSummary(board())),
      );
      expect(find.text(s.t('board.e.not_found')), findsOneWidget);
      await screen(
        tester,
        (x) => LeaderboardScreen(session: x, board: BoardSummary(board())),
        setUp: (site) => site.boards.add(board()),
      );
      expect(key('board-empty'), findsOneWidget);
    });
  });

  test('the data classes read what the server sends', () {
    final c = KudosCandidates({
      'game': 'g',
      'open': false,
      'window_ends_at': null,
      'can_give': false,
      'candidates': [
        {'user_id': 'u', 'call_sign': 'X', 'given': true},
      ],
    });
    expect(c.open, isFalse);
    expect(c.candidates.single.given, isTrue);
    expect(boardMetricKey('kudos_received'), 'board.metric.kudos_received');
    expect(boardMetricKey('wins'), 'stats.wins');
  });
}
