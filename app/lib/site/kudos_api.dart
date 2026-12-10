// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

/// Kudos, the inbox and the event leaderboards on a site server (RFC 0000
/// increment 12, decisions PRF-24, PRF-27, PRF-28, KUD-*; api/kudos.py,
/// api/notifications.py, api/leaderboards.py).
///
/// The phone holds no rule: who may get kudos, the 7-day window, the
/// once-per-person-and-game limit, who is on a board and the ranks are the
/// server's. Everything here is read from recorded games the site counted;
/// nothing a player noted down on the phone is sent or counted (PRF-1).
library;

import 'site_client.dart';

DateTime? _time(Object? v) => v is String ? DateTime.tryParse(v) : null;
String? _str(Object? v) => v is String ? v : null;
int _int(Object? v) => v is int ? v : (v is num ? v.toInt() : 0);

Iterable<Map<String, Object?>> _maps(Object? v) => [
  if (v is List)
    for (final e in v)
      if (e is Map) e.cast<String, Object?>(),
];

/// A player of the game who can get kudos (`GET /games/{id}/kudos-candidates`).
final class KudosCandidate {
  KudosCandidate(Map<String, Object?> j)
    : userId = '${j['user_id']}',
      callSign = '${j['call_sign']}',
      given = j['given'] == true;
  final String userId;
  final String callSign;
  final bool given;

  KudosCandidate asGiven() =>
      KudosCandidate({'user_id': userId, 'call_sign': callSign, 'given': true});
}

final class KudosCandidates {
  KudosCandidates(Map<String, Object?> j)
    : gameId = '${j['game']}',
      open = j['open'] != false,
      windowEndsAt = _time(j['window_ends_at']),
      canGive = j['can_give'] != false,
      candidates = [for (final c in _maps(j['candidates'])) KudosCandidate(c)];
  final String gameId;
  final bool open;
  final DateTime? windowEndsAt;
  final bool canGive;
  final List<KudosCandidate> candidates;
}

final class KudosGameRef {
  KudosGameRef(Map<String, Object?> j)
    : id = '${j['id']}',
      name = _str(j['name']);
  final String id;
  final String? name;
}

final class KudosItem {
  KudosItem(Map<String, Object?> j, {required this.received})
    : id = '${j['id']}',
      callSign = _str(received ? j['from_call_sign'] : j['to_call_sign']),
      game = j['game'] is Map
          ? KudosGameRef((j['game']! as Map).cast<String, Object?>())
          : null,
      createdAt = _time(j['created_at']),
      seen = j['seen'] == true;
  final String id;
  final bool received;

  /// The other player's call sign now (null: they have none any more).
  final String? callSign;
  final KudosGameRef? game;
  final DateTime? createdAt;
  final bool seen;
}

final class MyKudos {
  MyKudos(Map<String, Object?> j)
    : received = [
        for (final e in _maps(j['received'])) KudosItem(e, received: true),
      ],
      given = [
        for (final e in _maps(j['given'])) KudosItem(e, received: false),
      ];
  final List<KudosItem> received;
  final List<KudosItem> given;
}

class KudosApi {
  KudosApi(this.session);
  final SiteSession session;

  Future<KudosCandidates> candidates(String gameId) async => KudosCandidates(
    await session.call(
      'GET',
      '/games/${Uri.encodeComponent(gameId)}/kudos-candidates',
    ),
  );

  /// Gives kudos: no body, no text. Throws [SiteException] with the server's
  /// code (`kudos_given`, `kudos_window_closed`, `not_in_game`, ...).
  Future<void> give(String gameId, String userId) async {
    await session.call(
      'POST',
      '/games/${Uri.encodeComponent(gameId)}/kudos/${Uri.encodeComponent(userId)}',
    );
  }

  Future<MyKudos> mine() async =>
      MyKudos(await session.call('GET', '/me/kudos'));
}

/// The kinds the inbox knows; another one is shown as [InboxKind.other].
enum InboxKind {
  kudosReceived('kudos_received'),
  achievementEarned('achievement_earned'),
  leaderboardPublished('leaderboard_published'),
  other('other');

  const InboxKind(this.wire);
  final String wire;
  static InboxKind of(Object? v) =>
      values.where((k) => k.wire == v).firstOrNull ?? other;
}

final class InboxItem {
  InboxItem(Map<String, Object?> j)
    : id = '${j['id']}',
      kind = InboxKind.of(j['kind']),
      createdAt = _time(j['created_at']),
      readAt = _time(j['read_at']),
      text = j['text'] is Map
          ? (j['text']! as Map).cast<String, Object?>()
          : {};
  final String id;
  final InboxKind kind;
  final DateTime? createdAt;
  final DateTime? readAt;

  /// Names for display (a call sign, an achievement's or a board's title).
  final Map<String, Object?> text;

  bool get unread => readAt == null;

  /// The name the sentence needs, or null.
  String? get name => switch (kind) {
    InboxKind.kudosReceived => _str(text['call_sign']),
    InboxKind.achievementEarned => _str(text['achievement']),
    InboxKind.leaderboardPublished => _str(text['board']),
    InboxKind.other => null,
  };
}

final class Inbox {
  Inbox(Map<String, Object?> j)
    : unread = _int(j['unread']),
      items = [for (final e in _maps(j['notifications'])) InboxItem(e)];
  final int unread;
  final List<InboxItem> items;
}

class InboxApi {
  InboxApi(this.session);
  final SiteSession session;

  Future<Inbox> list(String lang, {int limit = 50}) async => Inbox(
    await session.call(
      'GET',
      '/me/notifications?lang=${Uri.encodeQueryComponent(lang)}&limit=$limit',
    ),
  );

  /// Marks [ids] read (none: all); the new unread count.
  Future<int> markRead([List<String> ids = const []]) async => _int(
    (await session.call(
      'POST',
      '/me/notifications/read',
      body: {if (ids.isNotEmpty) 'ids': ids},
    ))['unread'],
  );
}

/// The metrics a board may count, in the order the screens list them: the
/// stats counters (`stats.<name>`) and the kudos received.
String boardMetricKey(String name) =>
    name == 'kudos_received' ? 'board.metric.kudos_received' : 'stats.$name';

final class BoardSummary {
  BoardSummary(Map<String, Object?> j)
    : id = '${j['id']}',
      title = '${j['title']}',
      metrics = [for (final m in (j['metrics'] as List? ?? const [])) '$m'],
      startsAt = _time(j['starts_at']),
      endsAt = _time(j['ends_at']),
      public = j['public'] == true,
      frozen = j['frozen'] == true;
  final String id;
  final String title;
  final List<String> metrics;
  final DateTime? startsAt;
  final DateTime? endsAt;
  final bool public;
  final bool frozen;
}

Map<String, int> _numbers(Object? v) => {
  if (v is Map)
    for (final e in v.entries) '${e.key}': _int(e.value),
};

final class BoardRow {
  BoardRow(Map<String, Object?> j)
    : rank = _int(j['rank']),
      callSign = '${j['call_sign']}',
      you = j['you'] == true,
      values = _numbers(j['values']);
  final int rank;
  final String callSign;
  final bool you;
  final Map<String, int> values;
}

final class Board {
  Board(Map<String, Object?> j)
    : summary = BoardSummary(j),
      hiddenCount = _int(j['hidden_count']),
      rows = [for (final r in _maps(j['rows'])) BoardRow(r)];
  final BoardSummary summary;
  final int hiddenCount;
  final List<BoardRow> rows;
}

class LeaderboardApi {
  LeaderboardApi(this.session);
  final SiteSession session;

  Future<List<BoardSummary>> boards(String fieldId) async => [
    for (final b in _maps(
      (await session.call(
        'GET',
        '/fields/${Uri.encodeComponent(fieldId)}/leaderboards',
      ))['boards'],
    ))
      BoardSummary(b),
  ];

  Future<Board> board(String id) async => Board(
    await session.call('GET', '/leaderboards/${Uri.encodeComponent(id)}'),
  );
}
