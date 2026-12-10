// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

// The arsenal's records (decisions PRF-6, PRF-7): "my replicas" from an
// older app read and write exactly as before; the new fields round-trip;
// values out of range are left out rather than breaking the record; at most
// 50 replicas and 8 loadouts each; removing a replica removes its photo.

import 'dart:convert';
import 'dart:typed_data';

import 'package:atalaia_app/arsenal/replica_photo.dart';
import 'package:atalaia_app/checkin/my_replicas.dart';
import 'package:atalaia_app/storage/app_store.dart';
import 'package:flutter_test/flutter_test.dart';

const id = '6f1d2a3b-4c5d-4e6f-8a9b-0c1d2e3f4a5b';

/// A record as the app wrote it before the arsenal.
const oldJson = {
  'id': id,
  'type': 'aeg',
  'class': 'rifle',
  'make_model': 'Tokyo Marui M4',
  'replica_ids': {'field-1': 'd4e5f6a7-b8c9-4d0e-8f1a-2b3c4d5e6f70'},
};

void main() {
  test('an older record reads, and writes back byte for byte', () {
    final r = MyReplica.fromJson(oldJson)!;
    expect(r.nickname, isNull);
    expect(r.notes, isNull);
    expect(r.photoBlob, isNull);
    expect(r.bbWeightG, isNull);
    expect(r.weightKg, isNull);
    expect(r.loadouts, isEmpty);
    expect(r.updatedAt, isNull);
    expect(jsonEncode(r.toJson()), jsonEncode(oldJson));
  });

  test('a record without make and model still writes its null', () {
    final r = MyReplica(id: id, type: 'gbb', replicaClass: 'cqb');
    expect(r.toJson(), {
      'id': id,
      'type': 'gbb',
      'class': 'cqb',
      'make_model': null,
      'replica_ids': <String, String>{},
    });
  });

  test('the arsenal fields round-trip', () {
    final r = MyReplica.fromJson(oldJson)!.copyWith(
      nickname: () => 'Velha amiga',
      notes: () => 'Hop-up a meio.',
      photoBlob: () => MyReplica.photoBlobName(id),
      bbWeightG: () => 0.28,
      weightKg: () => 3.2,
      loadouts: [
        Loadout(
          id: 'l1',
          name: 'CQB',
          context: 'cqb',
          bbWeightG: 0.25,
          magazines: 4,
          notes: 'Só semi',
          extraKg: 2.5,
        ),
        Loadout(id: 'l2', name: 'Floresta', context: 'outdoor'),
      ],
      updatedAt: '2026-12-10T10:00:00Z',
    );
    final back = MyReplica.fromJson(
      (jsonDecode(jsonEncode(r.toJson())) as Map).cast<String, Object?>(),
    )!;
    expect(jsonEncode(back.toJson()), jsonEncode(r.toJson()));
    expect(back.nickname, 'Velha amiga');
    expect(back.photoBlob, 'replica-$id');
    expect(back.bbWeightG, 0.28);
    expect(back.weightKg, 3.2);
    expect(back.loadouts.map((l) => l.name), ['CQB', 'Floresta']);
    expect(back.loadouts.first.magazines, 4);
    expect(back.loadouts.first.extraKg, 2.5);
    expect(back.loadouts.last.bbWeightG, isNull);
    // The type, class, make and model and the registry ids stay.
    expect(back.type, 'aeg');
    expect(back.replicaIds, oldJson['replica_ids']);
  });

  test('copyWith can clear a field', () {
    final r = MyReplica(
      id: id,
      type: 'aeg',
      replicaClass: 'rifle',
      nickname: 'x',
      weightKg: 3,
    );
    final c = r.copyWith(nickname: () => null);
    expect(c.nickname, isNull);
    expect(c.weightKg, 3);
  });

  test('values out of range are left out, not the record', () {
    final r = MyReplica.fromJson({
      ...oldJson,
      'nickname': 'x' * 33,
      'notes': '   ',
      'photo_blob': '../../etc/passwd',
      'bb_weight_g': 0.6,
      'weight_kg': -1,
      'updated_at': 5,
      'loadouts': [
        {'id': 'a', 'name': 'ok', 'context': 'space', 'magazines': 99},
        {'id': 'b', 'name': ''},
        {'name': 'no id'},
        'junk',
        {
          'id': 'c',
          'name': 'Cheio',
          'bb_weight_g': 0.123,
          'extra_kg': 61,
          'notes': 'n' * 501,
        },
      ],
    })!;
    expect(r.nickname, isNull);
    expect(r.notes, isNull);
    expect(r.photoBlob, isNull); // only its own blob name
    expect(r.bbWeightG, isNull);
    expect(r.weightKg, isNull);
    expect(r.updatedAt, isNull);
    expect(r.loadouts.map((l) => l.id), ['a', 'c']);
    expect(r.loadouts.first.context, 'other');
    expect(r.loadouts.first.magazines, isNull);
    expect(r.loadouts.last.bbWeightG, 0.12); // rounded to two decimals
    expect(r.loadouts.last.extraKg, isNull);
    expect(r.loadouts.last.notes, isNull);
  });

  test('at most 8 loadouts are read', () {
    final r = MyReplica.fromJson({
      ...oldJson,
      'loadouts': [
        for (var i = 0; i < 12; i++) {'id': 'l$i', 'name': 'L$i'},
      ],
    })!;
    expect(r.loadouts, hasLength(maxLoadouts));
    expect(maxLoadouts, 8);
  });

  test('BB weights and kilograms are checked', () {
    expect(bbWeightOrNull(0.12), 0.12);
    expect(bbWeightOrNull(0.5), 0.5);
    expect(bbWeightOrNull(0.11), isNull);
    expect(bbWeightOrNull(0.51), isNull);
    expect(bbWeightOrNull(double.nan), isNull);
    expect(bbWeightOrNull('0.2'), isNull);
    expect(kgOrNull(0, 20), isNull);
    expect(kgOrNull(20, 20), 20);
    expect(kgOrNull(20.01, 20), isNull);
    expect(textOrNull('  M4  ', 32), 'M4');
    expect(textOrNull('', 32), isNull);
  });

  group('the store', () {
    late MemoryAppStore app;
    late CheckinStore store;

    setUp(() {
      app = MemoryAppStore(AppSettings());
      store = CheckinStore(app);
    });

    test('keeps at most 50 replicas; an edit always saves', () async {
      for (var i = 0; i < maxMyReplicas; i++) {
        expect(
          await store.saveReplica(
            MyReplica(id: 'r$i', type: 'aeg', replicaClass: 'rifle'),
          ),
          isTrue,
        );
      }
      expect(store.canAddReplica, isFalse);
      expect(
        await store.saveReplica(
          MyReplica(id: 'one-more', type: 'aeg', replicaClass: 'rifle'),
        ),
        isFalse,
      );
      expect(store.replicas, hasLength(50));
      final edited = store.replicas[3].copyWith(nickname: () => 'Nova');
      expect(await store.saveReplica(edited), isTrue);
      expect(store.replicas[3].nickname, 'Nova'); // in its place
      final again = CheckinStore(app);
      await again.load();
      expect(again.replicas, hasLength(50));
      expect(again.replicas[3].nickname, 'Nova');
    });

    test('removing a replica removes its photo', () async {
      final jpeg = Uint8List.fromList([0xff, 0xd8, 0xff, 0xe0, 1, 2, 3]);
      final r = MyReplica(id: id, type: 'aeg', replicaClass: 'rifle');
      await store.saveReplica(r);
      final kept = await keepReplicaPhoto(app, r, jpeg, now: 'now');
      expect(kept!.photoBlob, 'replica-$id');
      expect(kept.updatedAt, 'now');
      await store.saveReplica(kept);
      expect(await app.loadBlob('replica-$id'), jpeg);
      await store.removeReplica(id);
      expect(store.replicas, isEmpty);
      expect(await app.loadBlob('replica-$id'), isNull);
    });

    test('only a JPEG within the size limit is kept as a photo', () async {
      final r = MyReplica(id: id, type: 'aeg', replicaClass: 'rifle');
      final png = Uint8List.fromList([0x89, 0x50, 0x4e, 0x47, 0, 0]);
      expect(await keepReplicaPhoto(app, r, png, now: 'now'), isNull);
      expect(await keepReplicaPhoto(app, r, null, now: 'now'), isNull);
      final huge = Uint8List(replicaPhotoMaxBytes + 1)
        ..setAll(0, [0xff, 0xd8, 0xff]);
      expect(await keepReplicaPhoto(app, r, huge, now: 'now'), isNull);
      expect(await app.loadBlob('replica-$id'), isNull);
      final dropped = await dropReplicaPhoto(
        app,
        r.copyWith(photoBlob: () => 'replica-$id'),
        now: 'later',
      );
      expect(dropped.photoBlob, isNull);
      expect(dropped.updatedAt, 'later');
    });
  });
}
