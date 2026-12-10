// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

/// Where the personal game sessions are kept: on the phone, in the app's
/// private storage, and nowhere else (RFC "Data model", on the phone: the
/// `sessions` index and one file per session). Nothing here is uploaded:
/// the upload is a later increment and needs the player's own button.
///
/// The index is the list `sessions` (one short record per session); a
/// session's entries are the blob `session-<id>` (JSON), so the list loads
/// fast however long the games were. A session is kept until the player
/// deletes it, or older than the keep time the player chose (default:
/// keep, [AppSettings.sessionKeepDays] 0).
library;

import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../storage/app_store.dart';
import 'session_model.dart';

/// The keep times the player can choose, in days (0: keep).
const sessionKeepChoices = [0, 30, 90, 365];

/// How many sessions the phone keeps at most (the oldest go first).
const maxSessions = 200;

String sessionBlobName(String id) => 'session-$id';

class SessionStore extends ChangeNotifier {
  SessionStore(this.store, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final AppStore store;
  final DateTime Function() _now;

  /// Newest first.
  final summaries = <SessionSummary>[];
  var _turn = Future<void>.value();

  Future<T> _serial<T>(Future<T> Function() job) {
    final done = _turn.then((_) => job());
    _turn = done.then<void>((_) {}, onError: (Object _) {});
    return done;
  }

  /// Reads the index, after dropping the sessions older than the player's
  /// keep time.
  Future<void> load() => _serial(() async {
    final raw = [
      for (final j in await store.loadList('sessions'))
        ?SessionSummary.fromJson(j),
    ];
    summaries
      ..clear()
      ..addAll(raw);
    await _purge();
    _sort();
    notifyListeners();
  });

  void _sort() =>
      summaries.sort((a, b) => b.startedAtMs.compareTo(a.startedAtMs));

  Future<void> _purge() async {
    final days = (await store.loadSettings()).sessionKeepDays;
    final gone = <SessionSummary>[];
    if (days > 0) {
      final cut = _now().millisecondsSinceEpoch - days * 86400000;
      gone.addAll(summaries.where((s) => (s.endedAtMs ?? s.startedAtMs) < cut));
    }
    final rest = summaries.where((s) => !gone.contains(s)).toList()
      ..sort((a, b) => b.startedAtMs.compareTo(a.startedAtMs));
    if (rest.length > maxSessions) gone.addAll(rest.skip(maxSessions));
    if (gone.isEmpty) return;
    for (final s in gone) {
      await store.deleteBlob(sessionBlobName(s.id));
    }
    summaries.removeWhere(gone.contains);
    await _saveIndex();
  }

  Future<void> _saveIndex() =>
      store.saveList('sessions', [for (final s in summaries) _indexOf(s)]);

  static Map<String, Object?> _indexOf(SessionSummary s) => {
    'id': s.id,
    'field_id': ?s.fieldId,
    'game_id': ?s.gameId,
    'game_name': s.gameName,
    'manual': s.manual,
    'started_at': s.startedAtMs,
    'ended_at': ?s.endedAtMs,
    'recorded': s.recorded,
    'self': s.self,
  };

  /// Saves [session] (its file and its index record).
  Future<void> save(GameSession session) => _serial(() async {
    await store.saveBlob(
      sessionBlobName(session.id),
      Uint8List.fromList(utf8.encode(jsonEncode(session.toJson()))),
    );
    final row = SessionSummary.fromJson(session.indexJson())!;
    final at = summaries.indexWhere((s) => s.id == session.id);
    if (at >= 0) {
      summaries[at] = row;
    } else {
      summaries.add(row);
    }
    _sort();
    await _saveIndex();
    notifyListeners();
  });

  /// The session with [id], read from its file, or null.
  Future<GameSession?> open(String id) async {
    if (!sessionIdPattern.hasMatch(id)) return null;
    final bytes = await store.loadBlob(sessionBlobName(id));
    if (bytes == null) return null;
    try {
      return GameSession.fromJson(jsonDecode(utf8.decode(bytes)));
    } on FormatException {
      return null;
    }
  }

  /// The session kept for this game of this field, to carry on with it (one
  /// session per game per phone), or null.
  Future<GameSession?> forGame(String fieldId, int gameId) async {
    for (final s in summaries) {
      if (s.fieldId == fieldId && s.gameId == gameId) return open(s.id);
    }
    return null;
  }

  Future<void> delete(String id) => _serial(() async {
    summaries.removeWhere((s) => s.id == id);
    if (sessionIdPattern.hasMatch(id)) {
      await store.deleteBlob(sessionBlobName(id));
    }
    await _saveIndex();
    notifyListeners();
  });

  /// Every session, file and index.
  Future<void> deleteAll() => _serial(() async {
    for (final s in summaries) {
      await store.deleteBlob(sessionBlobName(s.id));
    }
    summaries.clear();
    await _saveIndex();
    notifyListeners();
  });

  /// The player's keep time ([sessionKeepChoices]); drops what it makes
  /// too old at once.
  Future<void> setKeepDays(int days) async {
    final settings = await store.loadSettings();
    settings.sessionKeepDays = sessionKeepChoices.contains(days) ? days : 0;
    await store.saveSettings(settings);
    await load();
  }

  Future<int> keepDays() async => (await store.loadSettings()).sessionKeepDays;
}
