// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

// The session model and where sessions are kept: on the phone only, an index
// and one file per session, kept until the player deletes them or for the
// time the player chose (draft RFC "Data model", on the phone).

import 'dart:convert';

import 'package:atalaia_app/session/session_model.dart';
import 'package:atalaia_app/session/session_store.dart';
import 'package:atalaia_app/storage/app_store.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/session_fixtures.dart';

const id1 = '11111111-1111-4111-8111-111111111111';
const id2 = '22222222-2222-4222-8222-222222222222';

GameSession session(String id, {int? started, int? ended, int? gameId}) =>
    GameSession(
      id: id,
      startedAtMs: started ?? t0.millisecondsSinceEpoch,
      endedAtMs: ended,
      fieldId: 'f1',
      gameId: gameId ?? 7,
      gameName: 'Domingo',
      modeId: 'domination',
      team: 'red',
      kit: const SessionKit(
        replicaId: 'r1',
        replicaName: 'Rex',
        loadoutId: 'l1',
        loadoutName: 'CQB',
      ),
      totals: {'red': 3},
      entries: [
        const SessionEntry(
          kind: EntryKind.recorded,
          type: 'medic.heal',
          atMs: 1,
          gameMs: 1200,
          team: 'red',
          node: 3,
          data: {'player': 'p1', 'heals_left': 2},
        ),
        const SessionEntry(kind: EntryKind.self, type: 'hit', atMs: 2),
        const SessionEntry(
          kind: EntryKind.self,
          type: 'note',
          atMs: 3,
          gameMs: 900,
          note: 'sprained ankle',
        ),
      ],
    );

void main() {
  group('the model', () {
    test('round-trips through JSON, the two kinds kept apart', () {
      final s = session(id1, ended: t0.millisecondsSinceEpoch + 1);
      final back = GameSession.fromJson(jsonDecode(jsonEncode(s.toJson())))!;
      expect(back.id, id1);
      expect(back.fieldId, 'f1');
      expect(back.gameId, 7);
      expect(back.modeId, 'domination');
      expect(back.team, 'red');
      expect(back.ended, isTrue);
      expect(back.totals, {'red': 3});
      expect(back.kit!.loadoutName, 'CQB');
      expect(back.count(EntryKind.recorded), 1);
      expect(back.count(EntryKind.self), 2);
      expect(back.count(EntryKind.self, 'hit'), 1);
      expect(back.entries.last.note, 'sprained ankle');
      expect(back.entries.first.data['heals_left'], 2);
      expect(back.entries.first.kind, EntryKind.recorded);
    });

    test('a damaged file loses only what it cannot read', () {
      final j = Map<String, Object?>.of(session(id1).toJson());
      j['entries'] = List<Object?>.of(j['entries']! as List<Object?>);
      (j['entries']! as List<Object?>)
        ..add({
          'kind': 'self',
          'type': 'medic.heal',
          'at': 5,
        }) // not a self type
        ..add({'kind': 'other', 'type': 'hit', 'at': 5})
        ..add({'kind': 'self', 'type': 'hit'})
        ..add('nope');
      final back = GameSession.fromJson(j)!;
      expect(back.entries.length, 3);
      expect(GameSession.fromJson({'id': 'x', 'started_at': 1}), isNull);
      expect(GameSession.fromJson({'id': id1}), isNull);
      expect(GameSession.fromJson('x'), isNull);
    });

    test('an entry\'s key is its game time, type and node', () {
      const a = SessionEntry(
        kind: EntryKind.recorded,
        type: 'medic.heal',
        atMs: 5,
        gameMs: 1200,
        node: 3,
      );
      const b = SessionEntry(
        kind: EntryKind.recorded,
        type: 'medic.heal',
        atMs: 99,
        gameMs: 1200,
        node: 3,
      );
      expect(a.key, b.key);
      expect(
        a.key,
        isNot(
          const SessionEntry(
            kind: EntryKind.recorded,
            type: 'medic.heal',
            atMs: 5,
            gameMs: 1201,
            node: 3,
          ).key,
        ),
      );
    });
  });

  group('the store', () {
    test(
      'saves an index record and the session file; opens it again',
      () async {
        final backing = MemoryAppStore(AppSettings());
        final store = SessionStore(backing, now: Clock().call);
        await store.save(session(id1));
        expect(store.summaries.single.id, id1);
        expect(store.summaries.single.recorded, 1);
        expect(store.summaries.single.self, 2);
        expect(await backing.loadBlob(sessionBlobName(id1)), isNotNull);
        final fresh = SessionStore(backing, now: Clock().call);
        await fresh.load();
        expect(fresh.summaries.single.gameName, 'Domingo');
        final back = await fresh.open(id1);
        expect(back!.entries.length, 3);
        expect(await fresh.open('../nope'), isNull);
        expect(await fresh.open(id2), isNull);
      },
    );

    test('newest first; one session per game of a field', () async {
      final store = SessionStore(
        MemoryAppStore(AppSettings()),
        now: Clock().call,
      );
      await store.save(session(id1, started: 1000, gameId: 7));
      await store.save(session(id2, started: 2000, gameId: 8));
      expect(store.summaries.map((s) => s.id), [id2, id1]);
      expect((await store.forGame('f1', 7))!.id, id1);
      expect(await store.forGame('f1', 9), isNull);
      expect(await store.forGame('other', 7), isNull);
      // saving again replaces, never duplicates
      await store.save(session(id1, started: 1000, gameId: 7));
      expect(store.summaries.length, 2);
    });

    test('delete removes the file and the index record', () async {
      final backing = MemoryAppStore(AppSettings());
      final store = SessionStore(backing, now: Clock().call);
      await store.save(session(id1));
      await store.save(session(id2, started: 5));
      await store.delete(id1);
      expect(store.summaries.map((s) => s.id), [id2]);
      expect(await backing.loadBlob(sessionBlobName(id1)), isNull);
      expect(await backing.loadList('sessions'), hasLength(1));
      await store.deleteAll();
      expect(store.summaries, isEmpty);
      expect(await backing.loadBlob(sessionBlobName(id2)), isNull);
      expect(await backing.loadList('sessions'), isEmpty);
    });

    group('keep time (the RFC: by the player; default keep)', () {
      Future<(SessionStore, MemoryAppStore, Clock)> two(int days) async {
        final clock = Clock(t0.add(const Duration(days: 100)));
        final backing = MemoryAppStore(AppSettings()..sessionKeepDays = days);
        final writer = SessionStore(backing, now: clock.call);
        final day = const Duration(days: 1).inMilliseconds;
        final base = t0.millisecondsSinceEpoch;
        // ended 99 days ago, and ended 10 days ago
        await writer.save(session(id1, started: base, ended: base + day));
        await writer.save(
          session(id2, started: base + 89 * day, ended: base + 90 * day),
        );
        final fresh = SessionStore(backing, now: clock.call);
        await fresh.load();
        return (fresh, backing, clock);
      }

      test('0 keeps everything', () async {
        final (store, _, _) = await two(0);
        expect(store.summaries.length, 2);
      });

      test('90 days drops the older one, file and index', () async {
        final (store, backing, _) = await two(90);
        expect(store.summaries.map((s) => s.id), [id2]);
        expect(await backing.loadBlob(sessionBlobName(id1)), isNull);
        expect(await backing.loadList('sessions'), hasLength(1));
      });

      test('30 days keeps the one ended 10 days ago', () async {
        final (store, _, _) = await two(30);
        expect(store.summaries.map((s) => s.id), [id2]);
      });

      test('a session not ended counts from its start', () async {
        final clock = Clock(t0.add(const Duration(days: 100)));
        final backing = MemoryAppStore(AppSettings()..sessionKeepDays = 30);
        final writer = SessionStore(backing, now: clock.call);
        await writer.save(session(id1, started: t0.millisecondsSinceEpoch));
        final fresh = SessionStore(backing, now: clock.call);
        await fresh.load();
        expect(fresh.summaries, isEmpty);
      });

      test(
        'the player\'s choice is kept in the settings, and applied at once',
        () async {
          final (store, backing, _) = await two(0);
          await store.setKeepDays(90);
          expect(store.summaries.map((s) => s.id), [id2]);
          expect((await backing.loadSettings()).sessionKeepDays, 90);
          await store.setKeepDays(7); // not a choice: keeps
          expect((await backing.loadSettings()).sessionKeepDays, 0);
          expect(await store.keepDays(), 0);
        },
      );
    });

    test('at most $maxSessions are kept, the oldest go', () async {
      final backing = MemoryAppStore(AppSettings());
      final store = SessionStore(backing, now: Clock().call);
      for (var i = 0; i < maxSessions + 3; i++) {
        final id = '00000000-0000-4000-8000-${i.toString().padLeft(12, '0')}';
        await store.save(session(id, started: 1000 + i));
      }
      final fresh = SessionStore(backing, now: Clock().call);
      await fresh.load();
      expect(fresh.summaries.length, maxSessions);
      expect(fresh.summaries.last.startedAtMs, 1003);
    });
  });

  test('older settings files read with the default keep time', () {
    expect(AppSettings.fromJson({}).sessionKeepDays, 0);
    expect(AppSettings.fromJson({'session_keep_days': 90}).sessionKeepDays, 90);
    expect(AppSettings.fromJson({'session_keep_days': 5}).sessionKeepDays, 0);
    final s = AppSettings()..sessionKeepDays = 365;
    expect(AppSettings.fromJson(s.toJson()).sessionKeepDays, 365);
  });
}
