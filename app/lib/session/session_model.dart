// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

/// The player's personal game session (draft RFC "player profile, game
/// session and after-action", increment 2; decisions PRF-1, PRF-10, PRF-13,
/// PRF-14, PRF-26; DEP-*): what a player's phone keeps about one game.
///
/// Two kinds of entry, never mixed (PRF-1): [EntryKind.recorded], what the
/// game's own boxes and controller said (the events of the stream, kept as
/// they came), and [EntryKind.self], what the player tapped ("I was hit").
/// A self-reported entry is the player's alone: it is never sent to the
/// controller, never counts in the game and never reaches a ranking.
///
/// Everything here is plain data kept on the phone (session_store.dart); no
/// code of this folder talks to a controller or a site server.
library;

/// Which of the two kinds an entry is (decision PRF-1).
enum EntryKind { recorded, self }

/// What a player may note about themselves, in the order the deploy screen
/// offers them (the RFC's list: hit, respawn, medic, a kill claimed, a note).
const selfReportTypes = ['hit', 'respawned', 'healed', 'kill', 'note'];

/// The undo window of the last self-reported entry (RFC section 3).
const undoWindow = Duration(seconds: 10);

/// Limits: a session file stays small however long a game runs.
const maxRecordedEntries = 2000;
const maxSelfEntries = 1000;
const maxNoteLength = 200;
const maxSessionNameLength = 60;

/// A session's track stays small: one point every 5 to 10 s is about 28
/// hours at this limit.
const maxTrackPoints = 20000;

/// One point of the player's own track (RFC section 4, PRF-15): where the
/// phone was and when. Outdoors it carries the GPS fix, indoors (a field
/// with beacons) the beacon heard strongest and, when the controller said
/// it, the room. Kept in the session file, on the phone, and nowhere else.
final class TrackPoint {
  const TrackPoint({
    required this.tMs,
    this.lat,
    this.lon,
    this.accuracyM,
    this.altitudeM,
    this.level,
    this.beaconId,
    this.room,
    this.hr,
  });

  /// The phone's clock, milliseconds since the epoch.
  final int tMs;
  final double? lat;
  final double? lon;
  final double? accuracyM;
  final double? altitudeM;

  /// The floor, when the player gave it or the beacon's own level.
  final int? level;

  /// The beacon heard strongest (`major:minor`) and the room it is in.
  final String? beaconId;
  final String? room;

  /// Heart rate in beats per minute. Only from a player's ticked health
  /// disclosure (RFC section 8, on hold): nothing fills it today and the
  /// share card never shows it.
  final int? hr;

  /// Whether the point has a place on the ground (a GPS point).
  bool get hasFix => lat != null && lon != null;

  /// Whether this is a GPS fix with coordinates GPX can carry.
  bool get isGps =>
      lat != null &&
      lon != null &&
      lat!.isFinite &&
      lon!.isFinite &&
      lat! >= -90 &&
      lat! <= 90 &&
      lon! >= -180 &&
      lon! <= 180;

  Map<String, Object?> toJson() => {
    't': tMs,
    'lat': ?lat,
    'lon': ?lon,
    'acc': ?accuracyM,
    'alt': ?altitudeM,
    'level': ?level,
    'beacon': ?beaconId,
    'room': ?room,
    'hr': ?hr,
  };

  static TrackPoint? fromJson(Object? json) {
    if (json is! Map) return null;
    final t = json['t'];
    if (t is! int) return null;
    double? d(String k) => json[k] is num ? (json[k]! as num).toDouble() : null;
    final lat = d('lat'), lon = d('lon');
    final beacon = json['beacon'];
    if ((lat == null || lon == null) && beacon is! String) return null;
    return TrackPoint(
      tMs: t,
      lat: lat != null && lon != null ? lat : null,
      lon: lat != null && lon != null ? lon : null,
      accuracyM: d('acc'),
      altitudeM: d('alt'),
      level: json['level'] is int ? json['level']! as int : null,
      beaconId: beacon is String ? beacon : null,
      room: json['room'] is String ? json['room']! as String : null,
      hr: json['hr'] is int ? json['hr']! as int : null,
    );
  }
}

/// One line of a session's timeline.
final class SessionEntry {
  const SessionEntry({
    required this.kind,
    required this.type,
    required this.atMs,
    this.gameMs,
    this.team,
    this.node,
    this.data = const {},
    this.note,
  });

  final EntryKind kind;

  /// For a recorded entry the event type (`medic.heal`); for a self-reported
  /// one one of [selfReportTypes].
  final String type;

  /// The phone's clock when it was saved, milliseconds since the epoch.
  final int atMs;

  /// The game's time in milliseconds: the event's own `t` for a recorded
  /// entry, the stream's clock for a self-reported one (null with no game).
  final int? gameMs;
  final String? team;
  final int? node;

  /// A recorded event's data, as the controller sent it.
  final Map<String, Object?> data;

  /// The text of a note.
  final String? note;

  bool get isSelf => kind == EntryKind.self;

  Map<String, Object?> toJson() => {
    'kind': kind.name,
    'type': type,
    'at': atMs,
    'game_ms': ?gameMs,
    'team': ?team,
    'node': ?node,
    if (data.isNotEmpty) 'data': data,
    'note': ?note,
  };

  static SessionEntry? fromJson(Object? json) {
    if (json is! Map) return null;
    final kind = EntryKind.values.asNameMap()[json['kind']];
    final type = json['type'];
    final at = json['at'];
    if (kind == null || type is! String || type.isEmpty || at is! int) {
      return null;
    }
    if (kind == EntryKind.self && !selfReportTypes.contains(type)) return null;
    final note = json['note'];
    final team = json['team'];
    return SessionEntry(
      kind: kind,
      type: type,
      atMs: at,
      gameMs: json['game_ms'] is int ? json['game_ms']! as int : null,
      team: team is String ? team : null,
      node: json['node'] is int ? json['node']! as int : null,
      data: json['data'] is Map
          ? (json['data']! as Map).cast<String, Object?>()
          : const {},
      note: note is String && note.isNotEmpty
          ? (note.runes.length > maxNoteLength
                ? String.fromCharCodes(note.runes.take(maxNoteLength))
                : note)
          : null,
    );
  }

  /// What makes a recorded event the same one again when a reconnect's
  /// snapshot repeats it: its game time, type and node (RFC section 3).
  String get key => '${gameMs ?? atMs}|$type|${node ?? 0}';
}

/// The replica and loadout the player chose for a session (from the
/// arsenal): the ids, and their names as they were then, so the session
/// still reads when the replica is deleted later.
final class SessionKit {
  const SessionKit({
    required this.replicaId,
    required this.replicaName,
    this.loadoutId,
    this.loadoutName,
  });

  final String replicaId;
  final String replicaName;
  final String? loadoutId;
  final String? loadoutName;

  Map<String, Object?> toJson() => {
    'replica_id': replicaId,
    'replica_name': replicaName,
    'loadout_id': ?loadoutId,
    'loadout_name': ?loadoutName,
  };

  static SessionKit? fromJson(Object? json) {
    if (json is! Map) return null;
    final id = json['replica_id'];
    final name = json['replica_name'];
    if (id is! String || name is! String) return null;
    return SessionKit(
      replicaId: id,
      replicaName: name,
      loadoutId: json['loadout_id'] is String
          ? json['loadout_id']! as String
          : null,
      loadoutName: json['loadout_name'] is String
          ? json['loadout_name']! as String
          : null,
    );
  }
}

/// One game as this phone's player lived it.
final class GameSession {
  GameSession({
    required this.id,
    required this.startedAtMs,
    this.fieldId,
    this.gameId,
    this.gameName = '',
    this.modeId,
    this.team,
    this.manual = false,
    this.endedAtMs,
    this.kit,
    this.totals,
    this.trackOn = false,
    List<SessionEntry>? entries,
    List<TrackPoint>? track,
  }) : entries = entries ?? [],
       _track = track ?? [];

  /// A lowercase UUID.
  final String id;

  /// The field (its id, or the address of a plain scoreboard link) and the
  /// controller's game id; both null for a session started by hand.
  final String? fieldId;
  final int? gameId;
  String gameName;
  String? modeId;

  /// The player's team as the stream last said.
  String? team;

  /// Started by hand (no field), so with no recorded entries.
  final bool manual;
  final int startedAtMs;
  int? endedAtMs;
  SessionKit? kit;

  /// The teams' points when the game ended, as the stream gave them.
  Map<String, int>? totals;
  final List<SessionEntry> entries;

  /// Whether the player switched the track on in this session (RFC section
  /// 4: asked per session, off by default). A session whose file has no such
  /// key was recorded before tracks existed: false.
  bool trackOn;
  final List<TrackPoint> _track;

  /// The track's points, oldest first: what a later GPX or CSV export reads.
  List<TrackPoint> get trackPoints => List.unmodifiable(_track);

  /// Whether there is a track to show or export.
  bool get hasTrack => _track.isNotEmpty;

  /// Adds a point (the track recorder checks the time and the boundary).
  /// False when the session holds too many.
  bool addTrackPoint(TrackPoint p) {
    if (_track.length >= maxTrackPoints) return false;
    _track.add(p);
    return true;
  }

  /// Deletes the track from the session (the player's choice at any time).
  void clearTrack() {
    _track.clear();
    trackOn = false;
  }

  bool get ended => endedAtMs != null;

  Iterable<SessionEntry> get recorded =>
      entries.where((e) => e.kind == EntryKind.recorded);
  Iterable<SessionEntry> get selfReported => entries.where((e) => e.isSelf);

  int count(EntryKind kind, [String? type]) => entries
      .where((e) => e.kind == kind && (type == null || e.type == type))
      .length;

  Map<String, Object?> toJson() => {
    'id': id,
    'field_id': ?fieldId,
    'game_id': ?gameId,
    'game_name': gameName,
    'mode_id': ?modeId,
    'team': ?team,
    'manual': manual,
    'started_at': startedAtMs,
    'ended_at': ?endedAtMs,
    'kit': ?kit?.toJson(),
    'totals': ?totals,
    'entries': [for (final e in entries) e.toJson()],
    if (trackOn || _track.isNotEmpty) 'track_on': trackOn,
    if (_track.isNotEmpty) 'track': [for (final p in _track) p.toJson()],
  };

  static GameSession? fromJson(Object? json) {
    if (json is! Map) return null;
    final id = json['id'];
    final started = json['started_at'];
    if (id is! String || !sessionIdPattern.hasMatch(id) || started is! int) {
      return null;
    }
    final totals = json['totals'];
    return GameSession(
      id: id,
      startedAtMs: started,
      fieldId: json['field_id'] is String ? json['field_id']! as String : null,
      gameId: json['game_id'] is int ? json['game_id']! as int : null,
      gameName: json['game_name'] is String ? json['game_name']! as String : '',
      modeId: json['mode_id'] is String ? json['mode_id']! as String : null,
      team: json['team'] is String ? json['team']! as String : null,
      manual: json['manual'] == true,
      endedAtMs: json['ended_at'] is int ? json['ended_at']! as int : null,
      kit: SessionKit.fromJson(json['kit']),
      totals: totals is Map
          ? {
              for (final e in totals.entries)
                if (e.value is int) '${e.key}': e.value! as int,
            }
          : null,
      trackOn: json['track_on'] == true,
      entries: [
        for (final e in ((json['entries'] as List?) ?? const []))
          ?SessionEntry.fromJson(e),
      ],
      track: [
        for (final p
            in (json['track'] is List ? json['track']! as List : const []))
          ?TrackPoint.fromJson(p),
      ],
    );
  }

  /// The index record (the list the sessions screen shows without opening
  /// every file).
  Map<String, Object?> indexJson() => {
    'id': id,
    'field_id': ?fieldId,
    'game_id': ?gameId,
    'game_name': gameName,
    'mode_id': ?modeId,
    'team': ?team,
    'manual': manual,
    'started_at': startedAtMs,
    'ended_at': ?endedAtMs,
    'recorded': count(EntryKind.recorded),
    'self': count(EntryKind.self),
  };
}

/// A session id: a lowercase UUID (the name of its file).
final sessionIdPattern = RegExp(r'^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$');

/// One row of the sessions list.
final class SessionSummary {
  const SessionSummary({
    required this.id,
    required this.gameName,
    required this.startedAtMs,
    required this.manual,
    this.fieldId,
    this.gameId,
    this.endedAtMs,
    this.recorded = 0,
    this.self = 0,
  });

  final String id;
  final String? fieldId;
  final int? gameId;
  final String gameName;
  final bool manual;
  final int startedAtMs;
  final int? endedAtMs;
  final int recorded;
  final int self;

  bool get ended => endedAtMs != null;

  static SessionSummary? fromJson(Map<String, Object?> j) {
    final id = j['id'];
    final started = j['started_at'];
    if (id is! String || !sessionIdPattern.hasMatch(id) || started is! int) {
      return null;
    }
    return SessionSummary(
      id: id,
      fieldId: j['field_id'] is String ? j['field_id']! as String : null,
      gameId: j['game_id'] is int ? j['game_id']! as int : null,
      gameName: j['game_name'] is String ? j['game_name']! as String : '',
      manual: j['manual'] == true,
      startedAtMs: started,
      endedAtMs: j['ended_at'] is int ? j['ended_at']! as int : null,
      recorded: j['recorded'] is int ? j['recorded']! as int : 0,
      self: j['self'] is int ? j['self']! as int : 0,
    );
  }
}
