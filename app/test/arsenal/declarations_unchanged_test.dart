// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

// The arsenal changes nothing a controller or a site server sees (decisions
// PRF-2, PRF-6): the check-in's body, the declaration's (`PUT
// /checkin/me/replicas`) and the site registration's are byte for byte the
// same for a replica with a nickname, notes, a photo, weights and loadouts
// as for the same replica without them.

import 'dart:convert';

import 'package:atalaia_app/checkin/checkin_client.dart';
import 'package:atalaia_app/checkin/my_replicas.dart';
import 'package:atalaia_app/site/site_api.dart';
import 'package:atalaia_app/storage/app_store.dart';
import 'package:flutter_test/flutter_test.dart';

const id1 = '6f1d2a3b-4c5d-4e6f-8a9b-0c1d2e3f4a5b';
const id2 = 'a0b1c2d3-e4f5-4a6b-8c7d-9e0f1a2b3c4d';
const decl1 = 'b1c2d3e4-f5a6-4b7c-8d9e-0f1a2b3c4d5e';
const decl2 = 'c2d3e4f5-a6b7-4c8d-9e0f-1a2b3c4d5e6f';

/// A field controller that keeps every request's body as the bytes the app
/// would send (IoFieldHttp writes `utf8.encode(jsonEncode(body))`).
class RecordingHttp implements FieldHttp {
  final sent = <String, List<int>>{};

  @override
  Future<FieldResponse> send(
    String method,
    String path, {
    Object? body,
    String? token,
  }) async {
    sent['$method $path'] = utf8.encode(jsonEncode(body));
    if (path == '/checkin') {
      return const FieldResponse(200, {
        'game_id': 7,
        'player_id': 'p-abc',
        'token': 't',
        'exp': 1,
        'status': 'confirmed',
      });
    }
    return const FieldResponse(200, {'declarations': <Object?>[]});
  }
}

List<MyReplica> plain() => [
  MyReplica(
    id: id1,
    type: 'aeg',
    replicaClass: 'rifle',
    makeModel: 'Tokyo Marui M4',
    replicaIds: {'field-1': 'd4e5f6a7-b8c9-4d0e-8f1a-2b3c4d5e6f70'},
  ),
  MyReplica(id: id2, type: 'sniper', replicaClass: 'sniper'),
];

List<MyReplica> withArsenal() => [
  for (final r in plain())
    r.copyWith(
      nickname: () => 'Velha amiga',
      notes: () => 'Hop-up a meio; bateria 11,1 V.',
      photoBlob: () => MyReplica.photoBlobName(r.id),
      bbWeightG: () => 0.28,
      weightKg: () => 3.2,
      loadouts: [
        Loadout(
          id: 'f0e1d2c3-b4a5-4968-8776-655443322110',
          name: 'CQB',
          context: 'cqb',
          bbWeightG: 0.25,
          magazines: 4,
          notes: 'Só semi',
          extraKg: 2.5,
        ),
        Loadout(
          id: 'e1d2c3b4-a596-4877-8665-544332211009',
          name: 'Floresta',
          context: 'outdoor',
          bbWeightG: 0.32,
          magazines: 6,
          extraKg: 6,
        ),
      ],
      updatedAt: '2026-12-10T10:00:00Z',
    ),
];

FieldCheckin checkin() => FieldCheckin(
  fieldId: 'field-1',
  gameId: 7,
  gameName: 'Domingo',
  playerId: 'p-abc',
  token: 'tok',
  exp: 1,
  status: 'confirmed',
  role: 'player',
  declarations: {id1: decl1, id2: decl2},
);

/// The bytes of the check-in, the declaration and the registration made
/// from [replicas], as the app sends them.
Future<Map<String, List<int>>> payloads(List<MyReplica> replicas) async {
  final store = CheckinStore(MemoryAppStore(AppSettings()));
  for (final r in replicas) {
    expect(await store.saveReplica(r), isTrue);
  }
  // Through the store's own file, as the screens read them.
  await store.load();
  final c = checkin();
  final decls = store.declarationsFor(c, [id1, id2]);
  final http = RecordingHttp();
  final client = CheckinClient(http);
  await client.checkIn(
    gameId: 7,
    playerId: 'p-abc',
    secret: 's',
    displayName: 'Falcão',
    noticeVersion: 3,
    replicas: decls,
  );
  await client.putReplicas(c.token, decls);
  final form = RegistrationForm(
    displayName: 'Falcão',
    replicas: [for (final r in store.replicas) r.toRegistration()],
  );
  return {
    ...http.sent,
    'registration': utf8.encode(jsonEncode(form.toRequest())),
  };
}

void main() {
  test('the arsenal fields are really there in the enriched replicas', () {
    final r = withArsenal().first;
    expect(r.nickname, 'Velha amiga');
    expect(r.loadouts, hasLength(2));
    expect(
      r.toJson().keys,
      containsAll(['nickname', 'loadouts', 'photo_blob']),
    );
  });

  test('check-in, declaration and registration payloads are byte-identical '
      'with and without the arsenal fields', () async {
    final before = await payloads(plain());
    final after = await payloads(withArsenal());
    expect(before.keys.toSet(), {
      'POST /checkin',
      'PUT /checkin/me/replicas',
      'registration',
    });
    for (final k in before.keys) {
      expect(after[k], before[k], reason: k);
    }
    // And none of them names an arsenal field or value.
    for (final bytes in after.values) {
      final text = utf8.decode(bytes);
      for (final word in [
        'nickname',
        'notes',
        'photo',
        'bb_weight_g',
        'weight_kg',
        'loadout',
        'updated_at',
        'Velha amiga',
        'Floresta',
      ]) {
        expect(text, isNot(contains(word)));
      }
    }
  });

  test('the declaration carries exactly type, class and make and model', () {
    final store = CheckinStore(MemoryAppStore(AppSettings()));
    store.replicas.addAll(withArsenal());
    final d = store.declarationsFor(checkin(), [id1]).single;
    expect(d.toRequest(), {
      'declaration_id': decl1,
      'replica_id': 'd4e5f6a7-b8c9-4d0e-8f1a-2b3c4d5e6f70',
      'type': 'aeg',
      'class': 'rifle',
      'make_model': 'Tokyo Marui M4',
    });
    expect(withArsenal().first.toRegistration().toRequest(), {
      'type': 'aeg',
      'class': 'rifle',
      'make_model': 'Tokyo Marui M4',
    });
  });
}
