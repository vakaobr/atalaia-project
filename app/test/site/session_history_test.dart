// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

// The link from the after-action view to the account's history (increment 6):
// shown only when the site server already has the game.

import 'package:atalaia_app/session/session_model.dart';
import 'package:atalaia_app/site/session_history.dart';
import 'package:atalaia_app/site/site_api.dart';
import 'package:flutter_test/flutter_test.dart';

final start = DateTime.utc(2026, 12, 10, 15);

HistoryGame game(String id, String name, DateTime? at) => HistoryGame({
  'game': id,
  'name': name,
  'state': 'ended',
  'started_at': at?.toIso8601String(),
});

GameSession session({String name = 'Domingo', bool manual = false}) =>
    GameSession(
      id: '11111111-1111-4111-8111-111111111111',
      startedAtMs: start.millisecondsSinceEpoch,
      gameName: name,
      manual: manual,
      fieldId: manual ? null : 'f1',
    );

void main() {
  test('the same game name within ten minutes matches', () {
    final g = matchHistoryGame(session(), [
      game('a', 'domingo', start.add(const Duration(minutes: 9))),
    ]);
    expect(g?.id, 'a');
  });

  test('another name, or eleven minutes apart, does not', () {
    expect(
      matchHistoryGame(session(), [
        game('a', 'Sábado', start),
        game('b', 'Domingo', start.add(const Duration(minutes: 11))),
        game('c', 'Domingo', null),
      ]),
      isNull,
    );
  });

  test('the nearest start wins', () {
    final g = matchHistoryGame(session(), [
      game('far', 'Domingo', start.add(const Duration(minutes: 8))),
      game('near', 'Domingo', start.subtract(const Duration(minutes: 1))),
    ]);
    expect(g?.id, 'near');
  });

  test('a session by hand, or with no name, has no link', () {
    final games = [game('a', 'Domingo', start)];
    expect(matchHistoryGame(session(manual: true), games), isNull);
    expect(matchHistoryGame(session(name: ' '), games), isNull);
  });
}
