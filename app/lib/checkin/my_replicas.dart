// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

/// What the app keeps for field check-in (ADR-P3-13), in its private
/// storage: the player's own replicas ("my replicas", prepared before
/// arriving and sent with a check-in), and the check-ins it has made (one
/// per field and game: the player token, the role and team the controller
/// gave). Nothing here leaves the phone except what a check-in sends.
library;

import 'package:flutter/foundation.dart';

import '../chrono/reading.dart' show newUuid;
import '../chrono/replica.dart' show Replica;
import '../site/site_api.dart' show RegReplica;
import '../storage/app_store.dart';
import 'checkin_client.dart';

/// The contexts a loadout is for (decision PRF-7).
const loadoutContexts = ['cqb', 'outdoor', 'milsim', 'other'];

/// The arsenal's limits (decisions PRF-6, PRF-7; ARS-*).
const maxMyReplicas = 50;
const maxLoadouts = 8;
const maxNicknameLength = 32;
const maxLoadoutNameLength = 32;
const maxNotesLength = 500;
const minBbWeightG = 0.12;
const maxBbWeightG = 0.50;
const maxReplicaWeightKg = 20.0;
const maxExtraKg = 60.0;
const maxMagazines = 50;

/// [v] as a BB weight in grams (0.12-0.50, two decimals), else null.
double? bbWeightOrNull(Object? v) {
  if (v is! num || !v.isFinite) return null;
  final g = (v.toDouble() * 100).roundToDouble() / 100;
  return g >= minBbWeightG && g <= maxBbWeightG ? g : null;
}

/// [v] in kilograms, more than 0 and at most [max] (two decimals), else null.
double? kgOrNull(Object? v, double max) {
  if (v is! num || !v.isFinite) return null;
  final kg = (v.toDouble() * 100).roundToDouble() / 100;
  return kg > 0 && kg <= max ? kg : null;
}

/// [v] trimmed, when it has 1 to [max] characters, else null.
String? textOrNull(Object? v, int max) {
  if (v is! String) return null;
  final t = v.trim();
  return t.isEmpty || t.runes.length > max ? null : t;
}

/// A named preset of one replica (decision PRF-7): the context it is for,
/// the BB weight, the magazines and the gear carried with it. Kept on the
/// phone only, with the replica; never sent to a controller or a site
/// server.
final class Loadout {
  Loadout({
    required this.id,
    required this.name,
    this.context = 'other',
    this.bbWeightG,
    this.magazines,
    this.notes,
    this.extraKg,
  });

  /// A lowercase UUID, to tell two loadouts of one replica apart.
  final String id;
  final String name;

  /// One of [loadoutContexts].
  final String context;
  final double? bbWeightG;
  final int? magazines;
  final String? notes;

  /// Gear carried with it, in kilograms.
  final double? extraKg;

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'context': context,
    'bb_weight_g': ?bbWeightG,
    'magazines': ?magazines,
    'notes': ?notes,
    'extra_kg': ?extraKg,
  };

  /// A loadout from its JSON; values out of range are left out, and one
  /// without an id or a name is null.
  static Loadout? fromJson(Object? json) {
    if (json is! Map) return null;
    final id = json['id'];
    final name = textOrNull(json['name'], maxLoadoutNameLength);
    if (id is! String || id.isEmpty || name == null) return null;
    final c = json['context'];
    final m = json['magazines'];
    return Loadout(
      id: id,
      name: name,
      context: loadoutContexts.contains(c) ? c! as String : 'other',
      bbWeightG: bbWeightOrNull(json['bb_weight_g']),
      magazines: m is int && m >= 0 && m <= maxMagazines ? m : null,
      notes: textOrNull(json['notes'], maxNotesLength),
      extraKg: kgOrNull(json['extra_kg'], maxExtraKg),
    );
  }
}

/// One of the player's replicas as they describe it; [replicaIds] holds the
/// registry id each field gave it once a marshal registered it there.
///
/// Type, class and make and model are what a declaration and a site
/// registration carry. The rest is the arsenal (decisions PRF-6, PRF-7):
/// a nickname, notes, a photo in the app's `blobs/`, the usual BB weight, the
/// replica's own weight and its loadouts. It stays on the phone: nothing of
/// it goes into a declaration, a registration or anything a controller or a
/// site server sees (PRF-2; the tests compare the payloads byte for byte).
/// A record without them (an older app's) reads and writes as before.
final class MyReplica {
  MyReplica({
    required this.id,
    required this.type,
    required this.replicaClass,
    this.makeModel,
    Map<String, String>? replicaIds,
    this.nickname,
    this.notes,
    this.photoBlob,
    this.bbWeightG,
    this.weightKg,
    List<Loadout>? loadouts,
    this.updatedAt,
  }) : replicaIds = replicaIds ?? {},
       loadouts = List.unmodifiable(loadouts ?? const <Loadout>[]);

  final String id;
  final String type;
  final String replicaClass;
  final String? makeModel;
  final Map<String, String> replicaIds;

  /// 1-32 characters.
  final String? nickname;

  /// Up to 500 characters.
  final String? notes;

  /// The photo's name in the app's `blobs/` ([photoBlobName]).
  final String? photoBlob;

  /// The BB weight usually shot, in grams (0.12-0.50).
  final double? bbWeightG;

  /// The replica's own weight, in kilograms.
  final double? weightKg;

  /// At most [maxLoadouts].
  final List<Loadout> loadouts;

  /// When the player last changed it (`YYYY-MM-DDTHH:MM:SSZ`); null for a
  /// record from before the arsenal.
  final String? updatedAt;

  /// What a site server's registration form carries of it (type, class,
  /// make and model): nothing of the arsenal (PRF-6).
  RegReplica toRegistration() =>
      RegReplica(type: type, replicaClass: replicaClass, makeModel: makeModel);

  /// The name of [id]'s photo in the app's `blobs/`.
  static String photoBlobName(String id) => 'replica-$id';

  /// This replica with the arsenal's fields changed; the type, class, make
  /// and model and the registry ids stay.
  MyReplica copyWith({
    String? Function()? nickname,
    String? Function()? notes,
    String? Function()? photoBlob,
    double? Function()? bbWeightG,
    double? Function()? weightKg,
    List<Loadout>? loadouts,
    String? updatedAt,
  }) => MyReplica(
    id: id,
    type: type,
    replicaClass: replicaClass,
    makeModel: makeModel,
    replicaIds: replicaIds,
    nickname: nickname == null ? this.nickname : nickname(),
    notes: notes == null ? this.notes : notes(),
    photoBlob: photoBlob == null ? this.photoBlob : photoBlob(),
    bbWeightG: bbWeightG == null ? this.bbWeightG : bbWeightG(),
    weightKg: weightKg == null ? this.weightKg : weightKg(),
    loadouts: loadouts ?? this.loadouts,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'type': type,
    'class': replicaClass,
    'make_model': makeModel,
    'replica_ids': replicaIds,
    // The arsenal's fields only when set: a replica without them is stored
    // exactly as before.
    'nickname': ?nickname,
    'notes': ?notes,
    'photo_blob': ?photoBlob,
    'bb_weight_g': ?bbWeightG,
    'weight_kg': ?weightKg,
    if (loadouts.isNotEmpty) 'loadouts': [for (final l in loadouts) l.toJson()],
    'updated_at': ?updatedAt,
  };

  static MyReplica? fromJson(Map<String, Object?> j) {
    final id = j['id'];
    final type = j['type'];
    final c = j['class'];
    if (id is! String || type is! String || c is! String) return null;
    final photo = j['photo_blob'];
    final updated = j['updated_at'];
    return MyReplica(
      id: id,
      type: type,
      replicaClass: c,
      makeModel: j['make_model'] as String?,
      replicaIds: {
        for (final e in ((j['replica_ids'] as Map?) ?? const {}).entries)
          '${e.key}': '${e.value}',
      },
      nickname: textOrNull(j['nickname'], maxNicknameLength),
      notes: textOrNull(j['notes'], maxNotesLength),
      photoBlob: photo is String && photo == photoBlobName(id) ? photo : null,
      bbWeightG: bbWeightOrNull(j['bb_weight_g']),
      weightKg: kgOrNull(j['weight_kg'], maxReplicaWeightKg),
      loadouts: [
        for (final l in ((j['loadouts'] as List?) ?? const []).take(
          maxLoadouts,
        ))
          ?Loadout.fromJson(l),
      ],
      updatedAt: updated is String ? updated : null,
    );
  }
}

/// A check-in the app made: the field, the game, the player token.
final class FieldCheckin {
  FieldCheckin({
    required this.fieldId,
    required this.gameId,
    required this.gameName,
    required this.playerId,
    required this.token,
    required this.exp,
    required this.status,
    required this.role,
    this.team,
    this.squad = 0,
    Map<String, String>? declarations,
  }) : declarations = declarations ?? {};

  final String fieldId;
  final int gameId;
  final String gameName;
  final String playerId;
  String token;
  int exp;
  String status;
  String role;
  String? team;
  int squad;

  /// My replica id -> its declaration id in this game.
  final Map<String, String> declarations;

  bool get staff => role == 'marshal' || role == 'gm';

  void update(CheckinTicket t) {
    token = t.token;
    exp = t.exp;
    status = t.status;
    role = t.role;
    team = t.team;
    squad = t.squad;
  }

  Map<String, Object?> toJson() => {
    'field_id': fieldId,
    'game_id': gameId,
    'game_name': gameName,
    'player_id': playerId,
    'token': token,
    'exp': exp,
    'status': status,
    'role': role,
    'team': team,
    'squad': squad,
    'declarations': declarations,
  };

  static FieldCheckin? fromJson(Map<String, Object?> j) {
    try {
      return FieldCheckin(
        fieldId: j['field_id']! as String,
        gameId: j['game_id']! as int,
        gameName: (j['game_name'] as String?) ?? '',
        playerId: j['player_id']! as String,
        token: j['token']! as String,
        exp: j['exp']! as int,
        status: j['status']! as String,
        role: (j['role'] as String?) ?? 'player',
        team: j['team'] as String?,
        squad: (j['squad'] as int?) ?? 0,
        declarations: {
          for (final e in ((j['declarations'] as Map?) ?? const {}).entries)
            '${e.key}': '${e.value}',
        },
      );
    } on Object {
      return null;
    }
  }
}

class CheckinStore extends ChangeNotifier {
  CheckinStore(this.store);
  final AppStore store;

  final replicas = <MyReplica>[];
  final checkins = <FieldCheckin>[];

  Future<void> load() async {
    replicas
      ..clear()
      ..addAll([
        for (final j in await store.loadList('my_replicas'))
          ?MyReplica.fromJson(j),
      ]);
    checkins
      ..clear()
      ..addAll([
        for (final j in await store.loadList('checkins'))
          ?FieldCheckin.fromJson(j),
      ]);
    notifyListeners();
  }

  /// Whether another replica fits ([maxMyReplicas] at most).
  bool get canAddReplica => replicas.length < maxMyReplicas;

  /// Saves [r], in its place when it is there already; false (and nothing
  /// saved) for a new one when [maxMyReplicas] are kept.
  Future<bool> saveReplica(MyReplica r) async {
    final at = replicas.indexWhere((x) => x.id == r.id);
    if (at >= 0) {
      replicas[at] = r;
    } else {
      if (!canAddReplica) return false;
      replicas.add(r);
    }
    await _saveReplicas();
    return true;
  }

  /// Removes the replica with [id] and its photo.
  Future<void> removeReplica(String id) async {
    final gone = replicas.where((x) => x.id == id).toList();
    replicas.removeWhere((x) => x.id == id);
    await _saveReplicas();
    for (final r in gone) {
      if (r.photoBlob != null) await store.deleteBlob(r.photoBlob!);
    }
  }

  Future<void> _saveReplicas() async {
    await store.saveList('my_replicas', [for (final r in replicas) r.toJson()]);
    notifyListeners();
  }

  /// The latest check-in, at [fieldId] if given.
  FieldCheckin? latest([String? fieldId]) {
    for (final c in checkins.reversed) {
      if (fieldId == null || c.fieldId == fieldId) return c;
    }
    return null;
  }

  Future<void> saveCheckin(FieldCheckin c) async {
    checkins.removeWhere((x) => x.fieldId == c.fieldId && x.gameId == c.gameId);
    checkins.add(c);
    while (checkins.length > 20) {
      checkins.removeAt(0); // older games' tokens are of no use
    }
    await store.saveList('checkins', [for (final x in checkins) x.toJson()]);
    notifyListeners();
  }

  Future<void> removeCheckin(FieldCheckin c) async {
    checkins.remove(c);
    await store.saveList('checkins', [for (final x in checkins) x.toJson()]);
    notifyListeners();
  }

  /// The registry id the field gave each declared replica, kept with "my
  /// replicas" (so a label printed once stays good for the next game).
  Future<void> learnReplicaIds(
    FieldCheckin c,
    List<Declaration> declared,
  ) async {
    var changed = false;
    for (final e in c.declarations.entries) {
      final mine = replicas.where((r) => r.id == e.key).firstOrNull;
      final d = declared.where((d) => d.declarationId == e.value).firstOrNull;
      final rid = d?.replicaId;
      if (mine == null || rid == null || mine.replicaIds[c.fieldId] == rid) {
        continue;
      }
      mine.replicaIds[c.fieldId] = rid;
      changed = true;
    }
    if (changed) await _saveReplicas();
  }

  /// The id whose QR label (`Replica.labelFor`) is [r]'s at [c]'s field: the
  /// one the field gave it, else the id of its declaration for this game
  /// (which a marshal's phone registers it under); null before it was
  /// declared.
  String? labelIdFor(FieldCheckin c, MyReplica r) {
    final known = r.replicaIds[c.fieldId];
    if (known != null && Replica.isId(known)) return known;
    final did = c.declarations[r.id];
    return did != null && Replica.isId(did) ? did : null;
  }

  /// The declarations for [c]'s game from the replicas [picked] (my replica
  /// ids), keeping each one's declaration id across edits.
  List<Declaration> declarationsFor(FieldCheckin c, List<String> picked) {
    final out = <Declaration>[];
    for (final id in picked) {
      final r = replicas.where((x) => x.id == id).firstOrNull;
      if (r == null) continue;
      final did = c.declarations.putIfAbsent(id, newUuid);
      out.add(
        Declaration(
          declarationId: did,
          replicaId: r.replicaIds[c.fieldId],
          type: r.type,
          replicaClass: r.replicaClass,
          makeModel: r.makeModel,
        ),
      );
    }
    return out;
  }
}
