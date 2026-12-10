// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

/// Keeps one game session as it goes (draft RFC increment 2; PRF-1, PRF-10,
/// PRF-13): starts it by itself when the player's stream shows a running
/// game, or by hand when there is no field; saves the game's own events that
/// concern the player as they arrive (recorded) and the player's own taps
/// (self-reported), and ends with the game or by hand.
///
/// This class READS a [FieldFeed] and writes to a [SessionStore]. It has no
/// client of any kind: it cannot send a request to a controller or a site
/// server, nor produce a game event (PRF-13; test/session/
/// deploy_sends_nothing_test.dart keeps it so).
library;

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../chrono/reading.dart' show newUuid;
import '../player/field_feed.dart';
import '../player/player_screens.dart' show isPlayerFeedEvent;
import 'session_model.dart';
import 'session_store.dart';

/// Game-wide events kept with the player's own: the GM's messages.
const _gameWideEvents = {'gm.message'};

/// Whether [e] concerns the player [playerId] on [team]: it names them (as
/// `player`, `owner` or `holder`), or it is their team's.
bool concernsPlayer(FeedEvent e, {String? playerId, String? team}) {
  if (!isPlayerFeedEvent(e.type)) return false;
  if (_gameWideEvents.contains(e.type)) return true;
  if (playerId != null) {
    for (final k in const ['player', 'owner', 'holder']) {
      if (e.data[k] == playerId) return true;
    }
  }
  return team != null && e.team == team;
}

class SessionRecorder extends ChangeNotifier {
  SessionRecorder(
    this.store, {
    DateTime Function()? now,
    String Function()? newId,
    this.onEnded,
  }) : _now = now ?? DateTime.now,
       _newId = newId ?? newUuid;

  final SessionStore store;
  final DateTime Function() _now;
  final String Function() _newId;

  /// Called once the ended session is saved (the app queues it for upload
  /// when the player turned that on; this folder reaches no site itself).
  final void Function(GameSession session)? onEnded;

  FieldFeed? _feed;
  String? _fieldId;
  GameSession? session;
  final _seen = <String>{};
  var _starting = false;

  /// The games whose session ended (a game is recorded once).
  final _finished = <int>{};
  var _disposed = false;
  var _turn = Future<void>.value();
  var _dirty = false;

  /// Whether a session is running: started and not ended.
  bool get active => session != null && !session!.ended;

  DateTime get _t => _now();

  /// Follows [feed]: the session starts when it shows a running game with
  /// a player's check-in, and ends with the game. [fieldId] names the field
  /// (the pinned field's id, or the address of a plain link).
  void attach(FieldFeed feed, {required String fieldId}) {
    _feed = feed;
    _fieldId = fieldId;
    feed.addListener(onFeed);
  }

  bool get _asPlayer {
    final role = _feed?.me?['role'];
    return _feed?.me != null &&
        role != 'spectator' &&
        role != 'marshal' &&
        role != 'gm';
  }

  /// The feed changed (public for the tests, which may attach no listener).
  void onFeed() {
    if (_disposed || _feed == null) return;
    final feed = _feed!;
    final game = feed.game;
    final gameId = game?['id'];
    final s = session;
    // Another game began: the old session ends with it.
    if (s != null &&
        !s.manual &&
        !s.ended &&
        gameId is int &&
        s.gameId != gameId) {
      _end();
    }
    if (session == null || session!.ended) {
      if (!_starting &&
          _asPlayer &&
          feed.gameState == 'running' &&
          gameId is int &&
          !_finished.contains(gameId)) {
        unawaited(_startFor(feed, gameId));
      }
      return;
    }
    if (session!.manual) return;
    _collect(feed);
    if (feed.gameState == 'ended' && session!.gameId == gameId) {
      session!.totals = Map.of(feed.totals);
      _end();
    }
  }

  Future<void> _startFor(FieldFeed feed, int gameId) async {
    _starting = true;
    try {
      final fieldId = _fieldId ?? 'field';
      var kept = await store.forGame(fieldId, gameId);
      if (_disposed) return;
      // A game that ended is over: its session is not opened again.
      if (kept != null && kept.ended) {
        _finished.add(gameId);
        return;
      }
      kept ??= GameSession(
        id: _newId(),
        startedAtMs: _t.millisecondsSinceEpoch,
        fieldId: fieldId,
        gameId: gameId,
      );
      session = kept;
      _seen
        ..clear()
        ..addAll(kept.recorded.map((e) => e.key));
      kept.gameName = '${feed.game?['name'] ?? kept.gameName}';
      final mode = feed.game?['mode'];
      if (mode is String) kept.modeId = mode;
      _collect(feed);
      _save();
      notifyListeners();
    } finally {
      _starting = false;
    }
  }

  /// Saves the events of [feed] that concern the player and are not kept
  /// yet (the feed's list is newest first; a reconnect repeats it).
  void _collect(FieldFeed feed) {
    final s = session!;
    final team = feed.me?['team'];
    if (team is String) s.team = team;
    final game = feed.game?['name'];
    if (game is String && game.isNotEmpty) s.gameName = game;
    final pid = feed.me?['player_id'];
    var changed = false;
    for (final e in feed.events.reversed) {
      if (!concernsPlayer(
        e,
        playerId: pid is String ? pid : null,
        team: s.team,
      )) {
        continue;
      }
      final entry = SessionEntry(
        kind: EntryKind.recorded,
        type: e.type,
        atMs: _t.millisecondsSinceEpoch,
        gameMs: e.tMs,
        team: e.team,
        node: e.node == 0 ? null : e.node,
        data: e.data,
      );
      if (!_seen.add(entry.key)) continue;
      if (s.count(EntryKind.recorded) >= maxRecordedEntries) break;
      s.entries.add(entry);
      changed = true;
    }
    if (changed) {
      _save();
      notifyListeners();
    }
  }

  /// A session by hand, with no field (a game with no Atalaia boxes): only
  /// the self-reported part and the player's own clock exist. [name] is the
  /// game's name as the player gives it.
  Future<void> startManual({String name = ''}) async {
    if (active) return;
    final n = name.trim();
    session = GameSession(
      id: _newId(),
      startedAtMs: _t.millisecondsSinceEpoch,
      gameName: n.runes.length > maxSessionNameLength
          ? String.fromCharCodes(n.runes.take(maxSessionNameLength))
          : n,
      manual: true,
    );
    _seen.clear();
    _save();
    notifyListeners();
  }

  /// Carries on with a session started by hand and not ended (the player
  /// left its screen and came back from the sessions list).
  void resume(GameSession kept) {
    if (active || !kept.manual || kept.ended) return;
    session = kept;
    _seen.clear();
    notifyListeners();
  }

  /// The player chose a replica and loadout from the arsenal (or none).
  void setKit(SessionKit? kit) {
    final s = session;
    if (s == null) return;
    s.kit = kit;
    _save();
    notifyListeners();
  }

  /// The player's own entry: [type] is one of [selfReportTypes]; [note] the
  /// text of a note. It carries the phone's time and the game's time. Saved
  /// on the phone and nowhere else (PRF-13). False when there is no running
  /// session, or the session holds too many.
  bool addSelf(String type, {String? note}) {
    final s = session;
    if (s == null || s.ended || !selfReportTypes.contains(type)) return false;
    if (s.count(EntryKind.self) >= maxSelfEntries) return false;
    var text = note?.trim();
    if (type == 'note') {
      if (text == null || text.isEmpty) return false;
      if (text.runes.length > maxNoteLength) {
        text = String.fromCharCodes(text.runes.take(maxNoteLength));
      }
    } else {
      text = null;
    }
    s.entries.add(
      SessionEntry(
        kind: EntryKind.self,
        type: type,
        atMs: _t.millisecondsSinceEpoch,
        gameMs: _feed?.gameTimeMs,
        team: s.team,
        note: text,
      ),
    );
    _save();
    notifyListeners();
    return true;
  }

  /// The newest self-reported entry, if it is still within [undoWindow].
  SessionEntry? get undoable {
    final s = session;
    if (s == null || s.ended) return null;
    for (final e in s.entries.reversed) {
      if (!e.isSelf) continue;
      final age = _t.millisecondsSinceEpoch - e.atMs;
      return age <= undoWindow.inMilliseconds ? e : null;
    }
    return null;
  }

  /// Removes the newest self-reported entry within [undoWindow].
  bool undoLast() {
    final e = undoable;
    if (e == null) return false;
    session!.entries.remove(e);
    _save();
    notifyListeners();
    return true;
  }

  // --- the player's own track (RFC section 4, PRF-15) -------------------------
  //
  // The points come from lib/position/track_recorder.dart; they are kept in
  // the session file, between the session's start and end, and go nowhere
  // else (this class has no client, PRF-13).

  /// How often a growing track is written out: the file holds everything, so
  /// not on every point. A pause, the end and [flush] always write.
  static const trackSaveEvery = Duration(seconds: 30);
  int _trackSavedAtMs = 0;

  /// The track switch was turned on (and stays noted when it is turned off:
  /// the session was recorded with a track): the session says so (also with no point
  /// yet, so the after-action can tell "nothing inside the boundary" from
  /// "not recorded"). False with no running session.
  bool startTrack() {
    final s = session;
    if (s == null || s.ended) return false;
    s.trackOn = true;
    _save();
    notifyListeners();
    return true;
  }

  /// Keeps [p] when the session is running and the point lies between its
  /// start and now (never after the end, never before the start).
  bool addTrackPoint(TrackPoint p) {
    final s = session;
    if (s == null || s.ended || !s.trackOn) return false;
    if (p.tMs < s.startedAtMs || p.tMs > _t.millisecondsSinceEpoch + 60000) {
      return false;
    }
    if (!s.addTrackPoint(p)) return false;
    final now = _t.millisecondsSinceEpoch;
    if (now - _trackSavedAtMs >= trackSaveEvery.inMilliseconds) {
      _trackSavedAtMs = now;
      _save();
    } else {
      _dirty = true; // written with the next save, the end or flush
    }
    notifyListeners();
    return true;
  }

  /// Keeps [plan], the field plan the player was shown, in the running
  /// session: when it starts and again when the plan changes (RFC section 9).
  /// False when there is no running session or nothing changed. The plan is
  /// read from what the player's token may already read; it is saved with
  /// the session on the phone and goes nowhere else.
  bool setPlan(PlanSnapshot? plan) {
    final s = session;
    if (s == null || s.ended || plan == null || plan.isEmpty) return false;
    final kept = s.plan;
    if (kept != null && kept.samePlan(plan)) return false;
    s.plan = plan;
    _save();
    notifyListeners();
    return true;
  }

  /// Deletes the track from the session on the phone (the player's choice).
  void deleteTrack() {
    final s = session;
    if (s == null) return;
    s.clearTrack();
    _save();
    notifyListeners();
  }

  /// Ends the session by hand.
  void end() {
    if (active) _end();
  }

  void _end() {
    final s = session!;
    final g = s.gameId;
    if (g != null) _finished.add(g);
    s.endedAtMs = _t.millisecondsSinceEpoch;
    _save();
    final done = onEnded;
    if (done != null) _turn = _turn.then((_) => done(s));
    notifyListeners();
  }

  /// Saves the session now and then, one write at a time.
  void _save() {
    _dirty = true;
    _turn = _turn.then((_) async {
      if (!_dirty || session == null) return;
      _dirty = false;
      await store.save(session!);
    });
  }

  /// Waits until what changed so far is saved (tests, and leaving the view).
  Future<void> flush() {
    if (_dirty) _save();
    return _turn;
  }

  @override
  void dispose() {
    _disposed = true;
    _feed?.removeListener(onFeed);
    super.dispose();
  }
}
