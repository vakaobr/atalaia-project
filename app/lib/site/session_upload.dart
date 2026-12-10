// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

/// Uploading a game session to the player's account on a site server (draft
/// RFC "player profile, game session and after-action", increment 10;
/// decisions PRF-16, PRF-21, UPL-*). It lives here, not in lib/session/,
/// because it reaches a site server; the session folder never does (PRF-13).
///
/// **Two uploads, two actions.** The session (summary, the player's own
/// entries and the recorded events as the phone saw them) goes with the
/// "upload to my account" button, or by itself when the player turned the
/// automatic upload on (off by default). The player's own **track** goes only
/// with its own button, once the session is on the account: [enqueueSession]
/// and [autoEnqueue] have no way to send a track, and [buildSessionBody]
/// carries none. A track never leaves the phone by any other path (PRF-16).
///
/// **Offline.** An upload is a queue item kept in the app's storage (`
/// session_upload_queue`): it is tried at once and, when the site does not
/// answer, again later with a back-off of 1, 2, 4 ... minutes up to an hour,
/// never more than once a minute by itself ([nextDelay]); the player can try
/// now. A sign-in that ended holds the item until the player signs in. A
/// refusal that will not change (422, 413, 409) is shown as it is and the item
/// goes. What was uploaded is kept in `session_uploads` (the server's id,
/// when, whether the site found its own copy of the game, whether the track
/// is there), so the view says so, and the phone's copy is never changed by
/// the upload.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../session/session_model.dart';
import '../session/session_store.dart';
import '../storage/app_store.dart';
import 'site_client.dart';

/// The site server's limits (server/atalaia_server/services/personal_sessions.py).
const uploadEntryDataLimit = 2048;
const uploadTitleLimit = 60;
const uploadTrackBodyLimit = 2 * 1024 * 1024;
const uploadTrackBudget = 1900000; // under the limit, with the JSON around
final _entryType = RegExp(r'^[A-Za-z0-9_.:-]{1,64}$');
const _maxMs = 4102444800000;

/// An ISO 8601 time in UTC ("2026-12-10T15:00:00.000Z").
String uploadTime(int ms) =>
    DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true).toIso8601String();

/// The body of `POST /me/sessions` for [s]: no track, no replica or loadout
/// (the arsenal is not part of the upload), and no id of the phone's field
/// identity: the site works out the game from what it already has (the
/// account's own player ids and the game's events). What the server would
/// refuse is left out here rather than failing the whole upload: an entry
/// with an odd type or time is skipped, a value out of range is dropped.
/// Shared vectors: `protocol/vectors/session_upload.json`.
Map<String, Object?> buildSessionBody(GameSession s) {
  final name = s.gameName.trim();
  final entries = <Map<String, Object?>>[];
  for (final e in s.entries) {
    if (!_entryType.hasMatch(e.type) || e.atMs < 0 || e.atMs > _maxMs) continue;
    final j = <String, Object?>{
      'kind': e.kind.name,
      'type': e.type,
      'at': e.atMs,
    };
    final g = e.gameMs;
    if (g != null && g >= 0 && g <= 2000000000) j['game_ms'] = g;
    final t = e.team;
    if (t != null && t.runes.length <= 32) j['team'] = t;
    final n = e.node;
    if (n != null && n >= 0 && n <= 65535) j['node'] = n;
    if (e.data.isNotEmpty &&
        utf8.encode(jsonEncode(e.data)).length <= uploadEntryDataLimit) {
      j['data'] = e.data;
    }
    if (e.note != null) j['note'] = e.note;
    entries.add(j);
  }
  final id = s.gameId;
  return {
    'local_id': s.id,
    'started_at': uploadTime(s.startedAtMs),
    if (s.endedAtMs != null) 'ended_at': uploadTime(s.endedAtMs!),
    if (name.isNotEmpty)
      'title': name.runes.length > uploadTitleLimit
          ? String.fromCharCodes(name.runes.take(uploadTitleLimit))
          : name,
    if (!s.manual && id != null && id >= 0 && id <= 65535) 'game_radio_id': id,
    'summary': {
      'game_name': name,
      'manual': s.manual,
      'mode_id': ?s.modeId,
      'team': ?s.team,
      'totals': ?s.totals,
      'recorded': s.count(EntryKind.recorded),
      'self': s.count(EntryKind.self),
    },
    'entries': entries,
  };
}

double _round7(double v) => (v * 1e7).roundToDouble() / 1e7;

/// The body of `PUT /me/sessions/{id}/track`, or null when the track has no
/// point the site could keep. Only GPS fixes and beacon points; never a heart
/// rate. A track that would not fit the site's 2 MiB limit is thinned (every
/// other point) until it does.
Map<String, Object?>? buildTrackBody(GameSession s) {
  var points = <Map<String, Object?>>[];
  for (final p in s.trackPoints) {
    if (p.tMs < 0 || p.tMs > _maxMs) continue;
    final gps = p.isGps;
    final beacon = p.beaconId;
    final beaconOk = beacon != null && beacon.isNotEmpty && beacon.length <= 32;
    if (!gps && !beaconOk) continue;
    final j = <String, Object?>{'t': p.tMs};
    if (gps) {
      j['lat'] = _round7(p.lat!);
      j['lon'] = _round7(p.lon!);
    }
    final acc = p.accuracyM;
    if (acc != null && acc.isFinite && acc >= 0 && acc <= 100000) {
      j['acc'] = acc;
    }
    final alt = p.altitudeM;
    if (alt != null && alt.isFinite && alt >= -1000 && alt <= 100000) {
      j['alt'] = alt;
    }
    final level = p.level;
    if (level != null && level >= -50 && level <= 200) j['level'] = level;
    if (beaconOk) j['beacon'] = beacon;
    final room = p.room;
    if (room != null && room.isNotEmpty && room.runes.length <= 64) {
      j['room'] = room;
    }
    points.add(j);
  }
  if (points.isEmpty) return null;
  if (points.length > 20000) points = points.sublist(0, 20000);
  while (points.length > 1 &&
      utf8.encode(jsonEncode({'points': points})).length > uploadTrackBudget) {
    points = [for (var i = 0; i < points.length; i += 2) points[i]];
  }
  return {'points': points};
}

/// The delay before the next try of an item that failed [attempts] times:
/// 1, 2, 4 ... minutes, at most an hour. Never under a minute.
Duration nextDelay(int attempts) => Duration(
  seconds: math.min(3600, 60 * math.pow(2, math.max(0, attempts - 1)).toInt()),
);

/// What the view says about a session's upload.
enum UploadPhase {
  /// Not on the account and nothing queued.
  none,

  /// Queued, waiting for the site to answer or for a sign-in.
  waiting,

  /// On the account.
  uploaded,

  /// The site refused it for good (the code is in [UploadState.error]).
  failed,
}

/// The upload state of one session, as the view reads it.
final class UploadState {
  const UploadState({
    this.session = UploadPhase.none,
    this.track = UploadPhase.none,
    this.matched = false,
    this.uploadedAtMs,
    this.trackUploadedAtMs,
    this.expiresAt,
    this.needsLogin = false,
    this.error,
    this.trackError,
    this.site,
  });

  final UploadPhase session;
  final UploadPhase track;

  /// Whether the site found its own copy of the game.
  final bool matched;
  final int? uploadedAtMs;
  final int? trackUploadedAtMs;

  /// When the site's copy goes at the latest (its retention), ISO 8601.
  final String? expiresAt;

  /// A queued item waits for the player to sign in again.
  final bool needsLogin;
  final String? error;
  final String? trackError;
  final String? site;

  bool get uploaded => session == UploadPhase.uploaded;
}

/// The site and the game kudos for an uploaded session go through.
final class KudosTarget {
  const KudosTarget(this.session, this.gameId);
  final SiteSession session;
  final String gameId;
}

/// What [SessionUploads.enqueueSession] did.
enum EnqueueResult { queued, alreadyUploaded, noAccount, noSession }

/// The queue of uploads and what has been uploaded.
class SessionUploads extends ChangeNotifier {
  SessionUploads(
    this.store,
    this.sessions,
    this.sites, {
    DateTime Function()? now,
    this.retryTimer = true,
  }) : _now = now ?? DateTime.now;

  static const _queueList = 'session_upload_queue';
  static const _statusList = 'session_uploads';

  final AppStore store;
  final SessionStore sessions;
  final SiteSessions sites;
  final DateTime Function() _now;

  /// Whether to wake by itself for the next retry (tests turn it off and call
  /// [flush]).
  final bool retryTimer;

  final _queue = <Map<String, Object?>>[];
  final _status = <String, Map<String, Object?>>{};
  var _loaded = false;
  Future<void>? _running;
  Timer? _timer;
  var _disposed = false;

  Future<void> load() async {
    if (_loaded) return;
    _loaded = true;
    _queue
      ..clear()
      ..addAll(await store.loadList(_queueList));
    _status.clear();
    for (final j in await store.loadList(_statusList)) {
      final id = j['id'];
      if (id is String) _status[id] = j;
    }
    notifyListeners();
    if (_queue.isNotEmpty) unawaited(flush());
  }

  Future<void> _saveQueue() => store.saveList(_queueList, [..._queue]);
  Future<void> _saveStatus() =>
      store.saveList(_statusList, [..._status.values]);

  Map<String, Object?>? _item(String id, String kind) {
    for (final q in _queue) {
      if (q['id'] == id && q['kind'] == kind) return q;
    }
    return null;
  }

  /// What the view says about [id].
  UploadState stateOf(String id) {
    final st = _status[id];
    final qs = _item(id, 'session');
    final qt = _item(id, 'track');
    UploadPhase phase(Map<String, Object?>? queued, bool done, Object? err) =>
        queued != null
        ? UploadPhase.waiting
        : done
        ? UploadPhase.uploaded
        : err != null
        ? UploadPhase.failed
        : UploadPhase.none;
    final waitingLogin = [qs, qt].any((q) => q != null && q['login'] == true);
    return UploadState(
      session: phase(qs, st?['server_id'] is String, st?['error']),
      track: phase(qt, st?['track_at'] is int, st?['track_error']),
      matched: st?['matched'] == true,
      uploadedAtMs: st?['uploaded_at'] is int
          ? st!['uploaded_at']! as int
          : null,
      trackUploadedAtMs: st?['track_at'] is int
          ? st!['track_at']! as int
          : null,
      expiresAt: st?['expires_at'] is String
          ? st!['expires_at']! as String
          : null,
      needsLogin: waitingLogin,
      error: st?['error'] is String ? st!['error']! as String : null,
      trackError: st?['track_error'] is String
          ? st!['track_error']! as String
          : null,
      site: st?['site'] is String ? st!['site']! as String : null,
    );
  }

  /// The site an upload goes to: the one this session already went to, else
  /// the first this phone is signed in to.
  Future<String?> _siteFor(String id) async {
    final kept = _status[id]?['site'];
    final signedIn = await sites.accounts.loggedIn();
    if (kept is String) return kept;
    return signedIn.isEmpty ? null : signedIn.first;
  }

  /// "Upload to my account": queues the session (never its track) and tries
  /// at once.
  Future<EnqueueResult> enqueueSession(String id) async {
    await load();
    if (_item(id, 'session') != null) {
      await flush(force: true);
      return EnqueueResult.queued;
    }
    final site = await _siteFor(id);
    if (site == null) return EnqueueResult.noAccount;
    if (await sessions.open(id) == null) return EnqueueResult.noSession;
    _status[id] = {...?_status[id], 'id': id, 'site': site}..remove('error');
    _queue.add({'id': id, 'kind': 'session', 'site': site, 'attempts': 0});
    await _saveQueue();
    await _saveStatus();
    notifyListeners();
    await flush(force: true);
    return EnqueueResult.queued;
  }

  /// Called when a game ends: queues the session when the player turned the
  /// automatic upload on. **Never the track.**
  Future<void> autoEnqueue(GameSession s) async {
    if (!s.ended) return;
    if (!(await store.loadSettings()).autoUploadSessions) return;
    final st = _status[s.id];
    if (st?['server_id'] is String) return;
    try {
      await enqueueSession(s.id);
    } on Object {
      // nothing to do: the session stays on the phone and the button is there
    }
  }

  /// "Upload my track": only for a session already on the account, and only
  /// by the player's own tap.
  Future<EnqueueResult> enqueueTrack(String id) async {
    await load();
    final st = _status[id];
    if (st?['server_id'] is! String) return EnqueueResult.noSession;
    if (_item(id, 'track') != null) {
      await flush(force: true);
      return EnqueueResult.queued;
    }
    final session = await sessions.open(id);
    if (session == null || buildTrackBody(session) == null) {
      return EnqueueResult.noSession;
    }
    _status[id] = {...st!}..remove('track_error');
    _queue.add({'id': id, 'kind': 'track', 'site': st['site'], 'attempts': 0});
    await _saveQueue();
    await _saveStatus();
    notifyListeners();
    await flush(force: true);
    return EnqueueResult.queued;
  }

  /// Tries the items that are due ([force]: all of them, the player asked).
  /// One run at a time.
  Future<void> flush({bool force = false}) {
    final running = _running;
    // A run in progress may skip what "try now" asks for: go again after it.
    if (running != null) {
      return force ? running.then((_) => flush(force: true)) : running;
    }
    final run = _flush(force).whenComplete(() {
      _running = null;
      _plan();
    });
    return _running = run;
  }

  Future<void> _flush(bool force) async {
    await load();
    for (final item in [..._queue]) {
      if (_disposed) return;
      final due = item['next_ms'] is int ? item['next_ms']! as int : 0;
      if (!force && due > _now().millisecondsSinceEpoch) continue;
      // The track needs its session on the account first; they go in order.
      if (item['kind'] == 'track' &&
          _item('${item['id']}', 'session') != null) {
        continue;
      }
      await _try(item);
    }
  }

  Future<void> _try(Map<String, Object?> item) async {
    final id = '${item['id']}';
    final kind = '${item['kind']}';
    final session = await sessions.open(id);
    if (session == null) {
      await _drop(item); // deleted on the phone meanwhile
      return;
    }
    final String path;
    final String method;
    final Map<String, Object?>? body;
    if (kind == 'session') {
      method = 'POST';
      path = '/me/sessions';
      body = buildSessionBody(session);
    } else {
      final serverId = _status[id]?['server_id'];
      body = buildTrackBody(session);
      if (serverId is! String || body == null) {
        await _fail(item, 'no_track');
        return;
      }
      method = 'PUT';
      path = '/me/sessions/$serverId/track';
    }
    SiteResponse r;
    try {
      r = await sites
          .of(Uri.parse('${item['site']}'))
          .callRaw(method, path, body: body);
    } on SiteException catch (e) {
      if (e.loginRequired) {
        item['login'] = true; // held until the player signs in
        await _saveQueue();
        notifyListeners();
      } else {
        await _later(item);
      }
      return;
    }
    item.remove('login');
    if (r.ok) {
      final st = _status.putIfAbsent(id, () => {'id': id});
      if (kind == 'session') {
        st
          ..['server_id'] = '${r.json['id']}'
          ..['uploaded_at'] = _now().millisecondsSinceEpoch
          ..['matched'] = r.json['matched'] == true
          ..['expires_at'] = r.json['expires_at']
          ..remove('error');
        if (r.json['matched'] != true) st.remove('game_id');
      } else {
        st
          ..['track_at'] = _now().millisecondsSinceEpoch
          ..remove('track_error');
      }
      await _drop(item);
      return;
    }
    if (r.status == 404 && kind == 'track') {
      // The site no longer has the session (deleted from the account): the
      // track waits for the player to upload the session again.
      _status[id]?.remove('server_id');
      await _fail(item, 'session_not_found');
    } else if (r.status == 401 || r.status == 403) {
      item['login'] = true;
      await _saveQueue();
      notifyListeners();
    } else if (r.status == 429 || r.status >= 500 || r.status == 0) {
      await _later(item);
    } else {
      await _fail(item, r.detail);
    }
  }

  Future<void> _later(Map<String, Object?> item) async {
    final n = (item['attempts'] is int ? item['attempts']! as int : 0) + 1;
    item['attempts'] = n;
    item['next_ms'] = _now().add(nextDelay(n)).millisecondsSinceEpoch;
    await _saveQueue();
    notifyListeners();
  }

  Future<void> _fail(Map<String, Object?> item, String code) async {
    final st = _status.putIfAbsent('${item['id']}', () => {'id': item['id']});
    st[item['kind'] == 'track' ? 'track_error' : 'error'] = code;
    await _drop(item);
  }

  Future<void> _drop(Map<String, Object?> item) async {
    _queue.remove(item);
    await _saveQueue();
    await _saveStatus();
    notifyListeners();
  }

  /// Wakes for the next retry (a one-shot timer, only while something waits).
  void _plan() {
    _timer?.cancel();
    _timer = null;
    if (!retryTimer || _disposed) return;
    final waiting = [
      for (final q in _queue)
        if (q['login'] != true) q,
    ];
    if (waiting.isEmpty) return;
    final due = waiting
        .map((q) => q['next_ms'] is int ? q['next_ms']! as int : 0)
        .reduce(math.min);
    final wait = Duration(
      milliseconds: math.max(60000, due - _now().millisecondsSinceEpoch),
    );
    _timer = Timer(wait, () => unawaited(flush()));
  }

  /// The player signed in again: held items go on.
  Future<void> resume() async {
    await load();
    for (final q in _queue) {
      q.remove('login');
      q['next_ms'] = 0;
    }
    await _saveQueue();
    await flush(force: true);
  }

  /// The site and the site's own game of an uploaded session, for kudos
  /// (increment 12): the game's id comes with the session on the account
  /// (`GET /me/sessions/{id}` -> `game`), asked once and kept. Null while the
  /// session is not on the account or the site has not matched it to its
  /// copy of the game (the controller syncs when it has internet). Throws
  /// [SiteException] when the site does not answer.
  Future<KudosTarget?> kudosTarget(String id) async {
    await load();
    final st = _status[id];
    final serverId = st?['server_id'];
    final site = st?['site'];
    if (st == null || serverId is! String || site is! String) return null;
    final session = sites.of(Uri.parse(site));
    var game = st['game_id'];
    if (game is! String) {
      final j = await session.call('GET', '/me/sessions/$serverId');
      final g = j['game'];
      game = g is Map && g['id'] is String ? g['id'] as String : null;
      if (game is String) {
        st
          ..['game_id'] = game
          ..['matched'] = true;
        await _saveStatus();
        notifyListeners();
      }
    }
    return game is String ? KudosTarget(session, game) : null;
  }

  /// "Remove from my account": deletes the site's copy of the session and
  /// its track (`DELETE /me/sessions/{id}`). Throws [SiteException] when the
  /// site does not answer (nothing changes then).
  Future<void> removeFromAccount(String id) async {
    await load();
    final st = _status[id];
    final serverId = st?['server_id'];
    if (serverId is String) {
      final r = await sites
          .of(Uri.parse('${st!['site']}'))
          .callRaw('DELETE', '/me/sessions/$serverId');
      if (!r.ok && r.status != 404) throw SiteException(r.status, r.detail);
    }
    _queue.removeWhere((q) => q['id'] == id);
    _status.remove(id);
    await _saveQueue();
    await _saveStatus();
    notifyListeners();
  }

  /// "Remove my uploaded track": only the track.
  Future<void> removeTrack(String id) async {
    await load();
    final st = _status[id];
    final serverId = st?['server_id'];
    if (serverId is String) {
      final r = await sites
          .of(Uri.parse('${st!['site']}'))
          .callRaw('DELETE', '/me/sessions/$serverId/track');
      if (!r.ok && r.status != 404) throw SiteException(r.status, r.detail);
    }
    _queue.removeWhere((q) => q['id'] == id && q['kind'] == 'track');
    st?.remove('track_at');
    await _saveQueue();
    await _saveStatus();
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    super.dispose();
  }
}
