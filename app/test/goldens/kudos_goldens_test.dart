// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

// Kudos, the inbox and a leaderboard (lib/site/kudos_screen.dart,
// inbox_screen.dart, leaderboard_screens.dart; RFC 0000 increment 12) in every
// language on a 360-wide phone: the players of a game with one already given
// kudos, the inbox with unread and read items and the kudos list, a live board
// with the "you" row and the hidden count, and a frozen one.
//
// No clock is read by the screens (every date is a string the fake site server
// sends, at noon UTC so the phone's zone cannot move the day; the kudos
// window's end is a fixed UTC time), and the harness is not given one: nothing
// here depends on today.

@Tags(['golden'])
library;

import 'package:atalaia_app/l10n/strings.dart';
import 'package:atalaia_app/site/inbox_screen.dart';
import 'package:atalaia_app/site/kudos_api.dart';
import 'package:atalaia_app/site/kudos_screen.dart';
import 'package:atalaia_app/site/leaderboard_screens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/fake_site.dart';

final origin = Uri.parse('https://campo.example.pt');
const sid = '00000000-0000-4000-8000-000000000005';

Future<void> snap(WidgetTester tester, String name, AppLanguage lang) =>
    expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('images/kudos/${name}_${lang.code}.png'),
    );

Map<String, Object?> note(
  String id,
  String kind,
  Map<String, Object?> text, {
  bool read = false,
}) => {
  'id': id,
  'kind': kind,
  'created_at': '2026-12-10T12:00:00+00:00',
  'read_at': read ? '2026-12-10T12:30:00+00:00' : null,
  'text': text,
};

Map<String, Object?> board(bool frozen) => {
  'id': 'b1',
  'title': 'Open day',
  'metrics': ['games_played', 'wins', 'heals_received', 'kudos_received'],
  'starts_at': '2026-12-06T12:00:00+00:00',
  'ends_at': '2026-12-07T12:00:00+00:00',
  'public': !frozen,
  'frozen': frozen,
  'published': true,
};

void main() {
  for (final lang in AppLanguage.values) {
    Future<Harness> open(
      WidgetTester tester,
      FakeSite site,
      Widget Function(Harness h) screen, {
      double height = 1100,
    }) async {
      tester.view.physicalSize = Size(360, height);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final h = harness(language: lang, siteHttp: site.http);
      await h.services.sites.of(origin).login(site.username, site.password);
      await tester.pumpWidget(h.app(home: screen(h)));
      await tester.pumpAndSettle();
      return h;
    }

    testWidgets('kudos for the players of a game (${lang.code})', (
      tester,
    ) async {
      final site = FakeSite()
        ..sessionMatched = true
        ..kudosCandidates.addAll([
          {'user_id': 'u1', 'call_sign': 'Ana'},
          {'user_id': 'u2', 'call_sign': 'Rui'},
          {'user_id': 'u3', 'call_sign': 'Lobo Cinzento'},
        ])
        ..kudosGivenTo.add('u2');
      final h = await uploaded(site, lang);
      tester.view.physicalSize = const Size(360, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        h.app(
          home: KudosScreen(uploads: h.services.uploads, sessionId: sid),
        ),
      );
      await tester.pumpAndSettle();
      await snap(tester, 'kudos', lang);
    });

    testWidgets('the inbox (${lang.code})', (tester) async {
      final site = FakeSite()
        ..inbox.addAll([
          note('n1', 'kudos_received', {'call_sign': 'Ana'}),
          note('n2', 'achievement_earned', {'achievement': 'First game'}),
          note('n3', 'leaderboard_published', {'board': 'Open day'}),
          note('n4', 'kudos_received', {'call_sign': 'Rui'}, read: true),
        ])
        ..kudosReceived.addAll([
          {
            'id': 'k1',
            'from_call_sign': 'Ana',
            'game': {'id': 'g1', 'name': 'Domingo de manhã'},
            'created_at': '2026-12-10T12:00:00+00:00',
            'seen': false,
          },
          {
            'id': 'k2',
            'from_call_sign': 'Rui',
            'game': {'id': 'g1', 'name': 'Domingo de manhã'},
            'created_at': '2026-12-09T12:00:00+00:00',
            'seen': true,
          },
        ]);
      await open(
        tester,
        site,
        (h) => InboxScreen(session: h.services.sites.of(origin)),
        height: 1300,
      );
      await snap(tester, 'inbox', lang);
    });

    for (final frozen in [false, true]) {
      final name = frozen ? 'board_frozen' : 'board';
      testWidgets(
        'a leaderboard, ${frozen ? 'frozen' : 'live'} (${lang.code})',
        (tester) async {
          final site = FakeSite()
            ..boards.add(board(frozen))
            ..boardHidden = 4
            ..boardRows['b1'] = [
              for (final (i, (n, you)) in [
                ('Ana', false),
                ('Falcão', true),
                ('Lobo Cinzento', false),
              ].indexed)
                {
                  'rank': i + 1,
                  'call_sign': n,
                  'you': you,
                  'values': {
                    'games_played': 6 - i,
                    'wins': 5 - 2 * i,
                    'heals_received': 3 - i,
                    'kudos_received': 4 - i,
                  },
                },
            ];
          await open(
            tester,
            site,
            (h) => LeaderboardScreen(
              session: h.services.sites.of(origin),
              board: BoardSummary(board(frozen)),
            ),
            height: 900,
          );
          await snap(tester, name, lang);
        },
      );
    }
  }
}

/// A harness signed in to [site] with an uploaded, matched session in its
/// store (the status record is written as the queue leaves it: no clock).
Future<Harness> uploaded(FakeSite site, AppLanguage lang) async {
  final h = harness(language: lang, siteHttp: site.http);
  await h.services.sites.of(origin).login(site.username, site.password);
  await h.store.saveList('session_uploads', [
    {
      'id': sid,
      'site': '$origin',
      'server_id': 'srv-1',
      'uploaded_at': 0,
      'matched': true,
      'game_id': site.kudosGameId,
    },
  ]);
  return h;
}
