// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

// The site sync on the phone (lib/controller/controller_sync.dart, PE24
// slice S7) end to end against a small site server in this process, over
// real HTTP on the loopback address: the cases of the Pi's
// controller/tests/test_sync_client.py, test_sync_schedule.py,
// test_sync_branding.py and test_sync_library.py that are not Python's own
// (its thread, its TOML, its CLI). The fake site checks every body with the
// shared format (controller_sync_format.dart, the same rules the real site
// server applies) and merges events and counters by the real rules.

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:atalaia_app/chrono/limit_template.dart';
import 'package:atalaia_app/chrono/reading.dart';
import 'package:atalaia_app/chrono/record_signer.dart';
import 'package:atalaia_app/controller/controller_api.dart';
import 'package:atalaia_app/controller/controller_branding.dart';
import 'package:atalaia_app/controller/controller_checkin.dart';
import 'package:atalaia_app/controller/controller_engine.dart';
import 'package:atalaia_app/controller/controller_images.dart';
import 'package:atalaia_app/controller/controller_positions.dart';
import 'package:atalaia_app/controller/controller_scenarios.dart';
import 'package:atalaia_app/controller/controller_schedule.dart';
import 'package:atalaia_app/controller/controller_store.dart';
import 'package:atalaia_app/controller/controller_sync.dart';
import 'package:atalaia_app/controller/controller_sync_format.dart';
import 'package:atalaia_app/ffi/bindings.dart';
import 'package:atalaia_app/protocol/apd.dart';
import 'package:atalaia_app/protocol/checkin_binding.dart';
import 'package:atalaia_app/protocol/checkin_ticket.dart' as tkt;
import 'package:atalaia_app/radio/rf_codec.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/core_libs.dart';
import '../support/recording_radio.dart';
import '../support/vectors.dart';

final key = 'k' * 43;
const domination = 'org.atalaia.domination';
const t0 = 1800007200.0;
const scheduledId = '5a5a5a5a-1111-4222-8333-444455556666';

Uint8List _unhex(String s) => Uint8List.fromList([
  for (var i = 0; i < s.length; i += 2)
    int.parse(s.substring(i, i + 2), radix: 16),
]);

/// A site server's sync endpoints in memory, with the real merge rules and
/// switches for failures (the Pi's tests' FakeSite).
class FakeSite {
  late HttpServer server;
  final requests = <(String, String, HttpHeaders, Map<String, Object?>?)>[];
  final games = <(int, int), Map<String, Object?>>{};
  final events =
      <
        (int, int),
        Map<(Object?, Object?, Object?, Object?), Map<String, Object?>>
      >{};
  final counters = <(int, int), Map<String, Map<String, int>>>{};
  final marshals = <(Object?, Object?), Map<String, Object?>>{};
  final replicas = <Object?, Map<String, Object?>>{};
  final readings = <Map<String, Object?>>[];
  final checkins = <Map<String, Object?>>[];
  final claimResults = <Map<String, Object?>>[];

  /// S14-10: what the controller said it erased.
  final erasures = <Map<String, Object?>>[];

  /// A site server from before the erasures endpoint (404).
  bool noErasures = false;

  /// Answers to give first: (status, body, headers).
  final fail = <(int, Map<String, Object?>, Map<String, String>)>[];
  String? lose, reject;
  String? redirectTo;
  final refuseReadings = <String>{};

  /// A site server from before PKD-3: it refuses a reading's `limit_j`.
  bool beforePkd3 = false;

  /// A site server from before PWI-*: it refuses a check-ins body's `guests`.
  bool noGuests = false;

  /// GET answers by path (without the query); null: 404 Not Found.
  final gets = <String, Object?>{};

  /// The query of each GET, by path.
  final queries = <String, List<String>>{};
  final images = <String, Uint8List>{};

  String get url => 'http://127.0.0.1:${server.port}';

  Future<void> start() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen(_serve);
  }

  Future<void> close() => server.close(force: true);

  Future<void> _serve(HttpRequest req) async {
    final raw = await req.fold<List<int>>([], (a, b) => a..addAll(b));
    final body = raw.isEmpty
        ? null
        : (jsonDecode(utf8.decode(raw)) as Map).cast<String, Object?>();
    requests.add((req.method, req.uri.path, req.headers, body));
    if (req.method == 'GET') {
      queries.putIfAbsent(req.uri.path, () => []).add(req.uri.query);
    }
    final (status, answer, headers) = _handle(req, body);
    req.response.statusCode = status;
    headers.forEach(req.response.headers.set);
    if (answer is Uint8List) {
      req.response.headers.contentType = ContentType('image', 'png');
      req.response.add(answer);
    } else {
      req.response.headers.contentType = ContentType.json;
      req.response.write(jsonEncode(answer));
    }
    await req.response.close();
  }

  (int, Object?, Map<String, String>) _handle(
    HttpRequest req,
    Map<String, Object?>? body,
  ) {
    final path = req.uri.path;
    if (redirectTo != null) {
      return (307, <String, Object?>{}, {'Location': '$redirectTo$path'});
    }
    if (req.headers.value('authorization') != 'Bearer $key') {
      return (401, {'detail': 'invalid_api_key'}, {});
    }
    if (fail.isNotEmpty) return fail.removeAt(0);
    if (req.method == 'GET') {
      if (path.startsWith('/api/v1/sync/images/')) {
        final img = images[path.split('/').last];
        return img == null
            ? (404, {'detail': 'image_not_found'}, {})
            : (200, img, {});
      }
      if (!gets.containsKey(path) || gets[path] == null) {
        return (404, {'detail': 'Not Found'}, {});
      }
      return (200, gets[path], {});
    }
    final kind = path.split('/').last;
    if (reject == kind) {
      reject = null;
      return (
        400,
        {'detail': 'invalid_body', 'error': 'bad_source', 'path': 'counters.x'},
        {},
      );
    }
    if (noErasures && kind == 'erasures') {
      return (404, {'detail': 'Not Found'}, {});
    }
    if (beforePkd3 && kind == 'chrono') {
      final list = (body!['readings']! as List).cast<Map<String, Object?>>();
      for (var i = 0; i < list.length; i++) {
        if (list[i].containsKey('limit_j')) {
          return (
            400,
            {
              'detail': 'invalid_body',
              'error': 'unknown_field',
              'path': 'readings[$i].limit_j',
            },
            {},
          );
        }
      }
    }
    if (noGuests && kind == 'checkins' && body!.containsKey('guests')) {
      return (
        400,
        {'detail': 'invalid_body', 'error': 'unknown_field', 'path': 'guests'},
        {},
      );
    }
    Map<String, Object?> checked;
    try {
      checked = syncChecks[kind]!(jsonDecode(jsonEncode(body)));
    } on SyncFormatError catch (e) {
      return (
        400,
        {'detail': 'invalid_body', 'error': e.code, 'path': e.path},
        {},
      );
    }
    if (!gameKinds.contains(kind)) return (200, _registry(kind, checked), {});
    final g = checked['game']! as Map;
    final game = (g['game_id']! as int, g['game_seed']! as int);
    if (kind != 'games' && !games.containsKey(game)) {
      return (404, {'detail': 'game_not_found'}, {});
    }
    Map<String, Object?> answer;
    switch (kind) {
      case 'games':
        games[game] = (checked['meta']! as Map).cast<String, Object?>();
        answer = {'game': 'g-${game.$1}', 'created': true};
      case 'events':
        final log = events.putIfAbsent(game, () => {});
        var inserted = 0;
        final list = (checked['events']! as List).cast<Map<String, Object?>>();
        for (final ev in list) {
          final k = (ev['node'], ev['seq'], ev['t'], ev['type']);
          if (!log.containsKey(k)) {
            log[k] = ev;
            inserted++;
          }
        }
        answer = {
          'acked_id': list.last['id'],
          'inserted': inserted,
          'duplicates': list.length - inserted,
        };
      case 'scores':
        counters[game] = mergeCounters(counters[game] ?? {}, {
          for (final e in (checked['counters']! as Map).entries)
            '${e.key}': (e.value as Map).cast<String, int>(),
        });
        answer = {'totals': totals(game), 'updated': 0};
      case 'checkins':
        checkins.add(checked);
        answer = {
          'linked': true,
          'applied': 0,
          'ignored': 0,
          'declarations': 0,
          'guests': (checked['guests'] as List?)?.length ?? 0,
          'guests_ignored': 0,
        };
      default:
        answer = {'nodes': (checked['nodes']! as List).length};
    }
    if (lose == kind) {
      lose = null;
      return (500, {'detail': 'internal'}, {});
    }
    return (200, answer, {});
  }

  Map<String, Object?> _registry(String kind, Map<String, Object?> body) {
    switch (kind) {
      case 'marshals':
        for (final m
            in (body['marshals']! as List).cast<Map<String, Object?>>()) {
          marshals[(m['marshal_id'], m['public_key'])] = m;
        }
        return {'marshals': (body['marshals']! as List).length, 'added': 0};
      case 'replicas':
        for (final r
            in (body['replicas']! as List).cast<Map<String, Object?>>()) {
          replicas[r['replica_id']] = r;
        }
        return {'replicas': (body['replicas']! as List).length};
      case 'erasures':
        final list = (body['erasures']! as List).cast<Map<String, Object?>>();
        erasures.addAll(list);
        return {
          'players': list.length,
          'chrono_readings': 0,
          'chrono_rejects': 0,
          'replicas': 0,
          'identities': 0,
          'claims': 0,
        };
      case 'claims':
        claimResults.addAll(
          (body['results']! as List).cast<Map<String, Object?>>(),
        );
        return {'confirmed': 0, 'refused': 0, 'pending': 0};
    }
    final refused = <Map<String, Object?>>[];
    final list = (body['readings']! as List).cast<Map<String, Object?>>();
    for (var i = 0; i < list.length; i++) {
      final rid =
          (jsonDecode(list[i]['record']! as String) as Map)['reading_id'];
      if (refuseReadings.contains(rid)) {
        refused.add({'index': i, 'reading_id': rid, 'reason': 'signature'});
      } else {
        readings.add(list[i]);
      }
    }
    return {
      'accepted': list.length - refused.length,
      'duplicates': 0,
      'refused': refused,
      'violations': 0,
    };
  }

  Map<String, int> totals((int, int) game) {
    final deltas = [
      for (final e in events[game]?.values ?? const <Map<String, Object?>>[])
        if (e['type'] == 'score.delta')
          (
            ((e['data']! as Map)['team'] ?? e['team'])! as String,
            (e['data']! as Map)['amount']! as int,
          ),
    ];
    return syncTotals(
      (games[game]!['teams']! as List).cast<String>(),
      counters[game] ?? {},
      deltas,
    );
  }

  List<String> paths() => [
    for (final r in requests)
      if (r.$1 == 'POST') r.$2.split('/').last,
  ];

  List<Map<String, Object?>> bodies(String kind) => [
    for (final r in requests)
      if (r.$1 == 'POST' && r.$2.endsWith('/$kind')) r.$4!,
  ];
}

void main() {
  late AtalaiaCore core;
  final limits = File(
    'lib/chrono/limit_templates/portugal.yaml',
  ).readAsStringSync();
  final fixtures =
      (loadVectors('controller_api.json')['fixtures']! as Map)['values']!
          as Map;
  final crestPng = _unhex(fixtures['crest_png_hex']! as String);
  final manifest =
      ((loadVectors('scenario_compile.json')['compile']! as List).first
              as Map)['manifest_text']!
          as String;

  setUpAll(() => core = AtalaiaCore.open(coreLibraryPath()));

  late FakeSite site;
  late double wall;
  late Directory dir;
  late ControllerEngine engine;
  late ControllerCheckin checkin;
  late ControllerSchedule schedule;
  late ControllerApi api;
  final clients = <ControllerSync>[];

  ControllerEngine boot() {
    final e = ControllerEngine(
      store: FileControllerStore(dir),
      core: core,
      transport: RecordingRadio(),
      wallSeconds: () => wall,
    );
    checkin = ControllerCheckin(
      e,
      CheckinConfig(limitsYaml: limits, utcDay: true),
    );
    ControllerPositions(e);
    ControllerScenarios(e);
    ControllerBranding(e);
    schedule = ControllerSchedule(e);
    api = ControllerApi(e, gmToken: 'g', readToken: 'r');
    return e;
  }

  setUp(() async {
    wall = t0;
    dir = Directory.systemTemp.createTempSync('atalaia-sync-');
    site = FakeSite();
    await site.start();
    engine = boot();
  });

  tearDown(() async {
    for (final c in clients) {
      await c.stop();
    }
    clients.clear();
    engine.close();
    await site.close();
    dir.deleteSync(recursive: true);
  });

  ControllerSync client({
    String branding = 'local',
    bool library = false,
    bool pushWalkins = false,
    String? url,
  }) {
    final c = ControllerSync(
      engine,
      SyncConfig(
        url: url ?? site.url,
        apiKey: key,
        timeoutS: 10,
        branding: branding,
        library: library,
        pushWalkins: pushWalkins,
      ),
      schedule: schedule,
      wall: () => wall,
    );
    clients.add(c);
    return c;
  }

  int play({bool end = true, int captures = 3}) {
    final gid =
        engine.createGame({
              'name': 'Domingo',
              'mode_id': domination,
              'teams': ['red', 'blue'],
              'assignments': {'3': 'zone'},
            })['id']!
            as int;
    engine
      ..startGame(gid, force: true)
      ..onPacket(
        RfHeader.v1(
          gameId: gid,
          source: 3,
          seq: 1,
          hopLimit: 2,
          type: RfType.state,
        ),
        const RfState(
          ownerTeam: 1,
          phase: 1,
          gameTimeMs: 0,
          counters: {1: 100},
          epoch: 1,
        ).encode(),
      );
    for (var seq = 1; seq <= captures; seq++) {
      engine.logControllerEvent(gid, 'zone.captured', {'zone': 'alpha'});
    }
    engine.adjustScore(gid, 'red', -30, 'penalty');
    if (end) engine.endGame(gid);
    return gid;
  }

  int seedOf(int gid) => engine.store.game(gid)!['game_seed']! as int;

  group('games', () {
    test(
      'a game in its log\'s order with its cursor; ended, it is final',
      () async {
        final gid = play();
        final c = client();
        expect(await c.runOnce(), isTrue, reason: c.lastError);
        expect(site.paths(), ['games', 'events', 'scores', 'nodes']);
        final sent = site.bodies('events').single;
        final ids = [for (final e in sent['events']! as List) (e as Map)['id']];
        expect(ids, [for (var i = 1; i <= ids.length; i++) i]);
        expect(sent['after_id'], 0);
        final st = c.syncState(gid, seedOf(gid));
        expect(st['acked_id'], ids.last);
        expect(st['final'], isTrue);
        final game = (gid, seedOf(gid));
        expect(site.events[game]!.length, engine.store.eventLog(gid).length);
        expect(site.totals(game), engine.score(gid)['teams']);
        expect(site.games[game]!['state'], 'ended');
        expect(site.games[game]!['node_id'], 0);
        // Never in the metadata: the key, assignments, check-ins.
        expect(site.games[game]!.keys, isNot(contains('assignments')));
      },
    );

    test('a restart sends nothing again', () async {
      play();
      expect(await client().runOnce(), isTrue);
      final n = site.requests.length;
      engine.close();
      engine = boot();
      final again = client();
      expect(await again.runOnce(), isTrue);
      expect((site.paths().length, again.requests), (site.paths().length, 0));
      expect(
        site.requests.where((r) => r.$1 == 'POST').length,
        lessThanOrEqualTo(n),
      );
    });

    test('only the new events of a live game', () async {
      final gid = play(end: false);
      final c = client();
      await c.runOnce();
      final first = c.syncState(gid, seedOf(gid))['acked_id'];
      expect(c.syncState(gid, seedOf(gid))['final'], isFalse);
      engine.logControllerEvent(gid, 'zone.captured', {'zone': 'bravo'});
      site.requests.clear();
      await c.runOnce();
      expect(site.paths(), ['events']);
      final body = site.bodies('events').single;
      expect(body['after_id'], first);
      expect((body['events']! as List).length, 1);
    });

    test('a lost answer: sent again, counted twice nowhere', () async {
      final gid = play();
      site.lose = 'events';
      final c = client();
      expect(await c.runOnce(), isFalse);
      expect(c.syncState(gid, seedOf(gid))['acked_id'], 0);
      expect(await c.runOnce(), isTrue);
      final game = (gid, seedOf(gid));
      expect(site.events[game]!.length, engine.store.eventLog(gid).length);
      expect(site.totals(game), engine.score(gid)['teams']);
      final batches = site.bodies('events');
      expect(batches, hasLength(2));
      expect(
        jsonEncode(batches[0]['events']),
        jsonEncode(batches[1]['events']),
      );
    });

    test('big logs go in batches of 500', () async {
      final gid = play(captures: maxEvents + 20);
      expect(await client().runOnce(), isTrue);
      final batches = site.bodies('events');
      expect(
        [for (final b in batches) (b['events']! as List).length],
        [500, engine.store.eventLog(gid).length - 500],
      );
      expect(batches[1]['after_id'], 500);
    });

    test('a game the site server lost is sent again first', () async {
      final gid = play(end: false);
      final c = client();
      await c.runOnce();
      site.games.clear();
      engine.logControllerEvent(gid, 'zone.captured', {});
      site.requests.clear();
      expect(await c.runOnce(), isTrue);
      expect(site.paths(), ['events', 'games', 'events']);
    });

    test('an event out of form is skipped, never stuck', () async {
      final gid = play(end: false);
      engine.store
        ..insertEvent(gid, {
          'node': 3,
          'seq': 50,
          't': 50,
          'type': 'zone.captured',
          'prio': 'normal',
          'data': {'lat': 38.7},
        })
        ..insertEvent(gid, {
          'node': 3,
          'seq': 51,
          't': 51,
          'type': 'zone.captured',
          'prio': 'normal',
          'data': <String, Object?>{},
        });
      final c = client();
      expect(await c.runOnce(), isTrue);
      expect(c.syncState(gid, seedOf(gid))['skipped'], 1);
      final seqs = [
        for (final b in site.bodies('events'))
          for (final e in b['events']! as List) (e as Map)['seq'],
      ];
      expect(seqs, contains(51));
      expect(seqs, isNot(contains(50)));
      expect(c.status()['pending_events'], 0);
    });

    test('a refused body does not hold up the rest', () async {
      final first = play();
      final second = play();
      site.reject = 'scores';
      final c = client();
      expect(await c.runOnce(), isTrue);
      expect(
        c.syncState(first, seedOf(first))['last_error'],
        contains('bad_source'),
      );
      expect(c.syncState(second, seedOf(second))['final'], isTrue);
    });

    test('a box that said HELLO goes with its capabilities as texts '
        '(PE24-121)', () async {
      final gid = play(end: false);
      engine.store.upsertNode(gid, {
        'node_id': 3,
        'name': 'alpha',
        'role': 'zone',
        'platform': 0,
        'fw_version': '1.2.0',
        'tier': 0,
        'capabilities': [1, 4],
        'score': {'red': 7},
        'device_id': 'aabbccdd',
      });
      expect(await client().runOnce(), isTrue);
      final nodes = site.bodies('nodes').last['nodes']! as List;
      final info = (nodes.single as Map)['info']! as Map;
      expect(info['capabilities'], ['1', '4']);
      expect(info, isNot(contains('device_id')));
      expect(site.bodies('scores').last['counters'], {
        'node-3': {'red': 7},
      });
    });
  });

  group('the link', () {
    test(
      'network errors keep everything for later; the wait doubles',
      () async {
        final gid = play();
        final c = client(url: 'http://127.0.0.1:1');
        expect(await c.runOnce(), isFalse);
        expect(c.lastError, 'unreachable');
        expect(c.syncState(gid, seedOf(gid))['acked_id'], 0);
        expect(c.nextDelay(), 300); // idle: 5 min
        expect(c.status()['pending_events'], engine.store.eventLog(gid).length);
      },
    );

    test('intervals: 30 s while a game runs, doubling up to 5 min', () async {
      play(end: false);
      final c = client();
      expect(c.nextDelay(), 30);
      c.failures = 1;
      expect(c.nextDelay(), 60);
      c.failures = 5;
      expect(c.nextDelay(), 300);
    });

    test('a refused key and Retry-After', () async {
      play();
      site.fail.add((429, {'detail': 'rate_limited'}, {'Retry-After': '900'}));
      final c = client();
      expect(await c.runOnce(), isFalse);
      expect(
        (c.lastError, c.retryAfter, c.nextDelay()),
        ('rate_limited', 900, 900),
      );
      site.fail.add((401, {'detail': 'invalid_api_key'}, {}));
      expect(await c.runOnce(), isFalse);
      expect(c.lastError, 'invalid_api_key');
    });

    test('redirects are not followed: the key goes nowhere else', () async {
      final other = FakeSite();
      await other.start();
      addTearDown(other.close);
      play();
      site.redirectTo = other.url;
      final c = client();
      expect(await c.runOnce(), isFalse);
      expect(c.lastError, 'http_307');
      expect(other.requests, isEmpty);
    });

    test('headers: the key, JSON, the app', () async {
      play();
      await client().runOnce();
      final h = site.requests.first.$3;
      expect(h.value('authorization'), 'Bearer $key');
      expect(h.contentType?.mimeType, 'application/json');
      expect(h.value('user-agent'), startsWith('atalaia-controller/'));
    });

    test('addresses and keys', () {
      expect(syncUrlProblem('https://site.example.org'), isNull);
      expect(syncUrlProblem('http://127.0.0.1:8080'), isNull);
      expect(syncUrlProblem('http://site.example.org'), contains('https://'));
      expect(syncUrlProblem('https://u:p@site.example.org'), isNotNull);
      expect(syncUrlProblem('ftp://x'), isNotNull);
      expect(apiKeyOk(key), isTrue);
      expect(apiKeyOk('k' * 42), isFalse);
      expect(
        keyFingerprint(key),
        sha256.convert(ascii.encode(key)).toString().substring(0, 8),
      );
      final cfg = SyncConfig(url: site.url, apiKey: key, branding: 'site');
      expect(SyncConfig.fromJson(cfg.toJson())!.toJson(), cfg.toJson());
      expect(cfg.problem(), isNull);
      expect(
        SyncConfig(url: site.url, apiKey: 'x').problem(),
        contains('api_key'),
      );
      // One CA certificate only (APP-1): a bundle trusts more than anyone hashed.
      const one =
          '-----BEGIN CERTIFICATE-----\nAAAA\n-----END CERTIFICATE-----\n';
      expect(
        SyncConfig(url: site.url, apiKey: key, caPem: one).problem(),
        isNull,
      );
      expect(
        SyncConfig(url: site.url, apiKey: key, caPem: one + one).problem(),
        contains('ca_pem'),
      );
    });

    test('the game never waits for the network', () async {
      final gid = play(end: false);
      final c = client(url: 'http://127.0.0.1:1')..start();
      engine.logControllerEvent(gid, 'zone.captured', {});
      engine.tick();
      expect(engine.endGame(gid)['state'], 'ended');
      await c.stop();
    });

    test('the controller\'s state shows the sync', () async {
      play();
      final c = client();
      await c.runOnce();
      final st = engine.status()['sync']! as Map;
      expect(st['enabled'], isTrue);
      expect(st['key_fingerprint'], keyFingerprint(key));
      expect(st['controller_id'], c.controllerId);
      expect(st['last_error'], isNull);
      expect(st['pending_events'], 0);
    });
  });

  group('the chrono registry', () {
    const replica = '22222222-2222-4222-8222-222222222222';

    Future<String> reading(MarshalKey k, String pid, double v) async {
      final r = await signReading(
        ChronoReading.measure(
          replicaId: replica,
          playerId: pid,
          type: ReadingType.checkin,
          velocityMps: v,
          bbWeightG: 0.2,
          chronoId: 'chrono-1',
          marshalId: 'm-ana',
          marshalName: 'Ana',
          fieldId: 'field',
          timestamp: DateTime.utc(2027, 1, 15, 10),
        ),
        k,
      );
      final resp = await api.handleAsync(
        'POST',
        Uri.parse('/api/v1/chrono/readings'),
        authorization: 'Bearer g',
        body: jsonEncode({
          'readings': [r.toJson()],
          'replica': {
            'replica_id': replica,
            'owner_player_id': pid,
            'type': 'aeg',
            'class': 'rifle',
            'registered_at': '2027-01-01T10:00:00Z',
          },
        }),
      );
      expect(resp.status, 200, reason: '${resp.body}');
      return r.readingId;
    }

    test('keys, then replicas, then readings, each once; a rotated key keeps '
        'its period', () async {
      final k1 = await MarshalKey.fromSeed(List.filled(32, 7));
      final k2 = await MarshalKey.fromSeed(List.filled(32, 8));
      checkin.addMarshal({
        'marshal_id': 'm-ana',
        'name': 'Ana',
        'public_key': base64.encode(k1.publicKey),
      });
      final first = await reading(k1, 'p-aaaaaaaaaaaa', 90);
      wall += 100;
      checkin.addMarshal({
        'marshal_id': 'm-ana',
        'name': 'Ana',
        'public_key': base64.encode(k2.publicKey),
      });
      site.refuseReadings.add(first);
      await reading(k2, 'p-aaaaaaaaaaaa', 91);
      final c = client();
      expect(await c.runOnce(), isTrue, reason: c.lastError);
      expect(site.paths(), ['marshals', 'replicas', 'chrono']);
      final keys = site.bodies('marshals').single['marshals']! as List;
      expect(keys, hasLength(2));
      final old = keys.cast<Map<String, Object?>>().firstWhere(
        (m) => m['public_key'] == base64.encode(k1.publicKey),
      );
      expect((old['registered_at'], old['replaced_at']), (t0, t0 + 100));
      expect(site.replicas.keys, [replica]);
      expect(site.readings, hasLength(1));
      expect(c.refusedReadings, 1);
      site.requests.clear();
      expect(await c.runOnce(), isTrue);
      expect(site.paths(), isEmpty); // nothing new
      expect(c.status()['pending_readings'], 0);
    });

    test('the class limit goes with a reading judged against it, and a site '
        'server from before it gets the reading without (PKD-3)', () async {
      final k = await MarshalKey.fromSeed(List.filled(32, 7));
      checkin.addMarshal({
        'marshal_id': 'm-ana',
        'name': 'Ana',
        'public_key': base64.encode(k.publicKey),
      });
      await reading(k, 'p-aaaaaaaaaaaa', 90);
      final c = client();
      expect(await c.runOnce(), isTrue, reason: c.lastError);
      expect(site.readings.single['limit_j'], 1.14);
      site.readings.clear();
      site.beforePkd3 = true;
      await reading(k, 'p-aaaaaaaaaaaa', 91);
      expect(await c.runOnce(), isTrue, reason: c.lastError);
      expect(site.readings, hasLength(1)); // not lost
      expect(site.readings.single.containsKey('limit_j'), isFalse);
      expect(c.limitJSupported, isFalse);
      expect(c.registryError, isNull);
    });
  });

  group('erasures and game retention (S14-10, decisions RET-1 to RET-4)', () {
    test('an erasure is sent until acknowledged, then forgotten', () async {
      final c = client(); // a sync is set up: erasures are kept for it
      checkin.erasePlayer('p-aaaaaaaaaaaa', chronoToo: true);
      checkin.erasePlayer('p-bbbbbbbbbbbb');
      checkin.deletePlayerReadings('p-cccccccccccc');
      checkin.erasePlayer(
        'p-bbbbbbbbbbbb',
        chronoToo: true,
      ); // adds to the first
      expect(checkin.erasures(), hasLength(3));
      expect(await c.runOnce(), isTrue, reason: c.lastError);
      expect(site.paths(), ['erasures']);
      final sent = {
        for (final e in site.erasures)
          e['player_id']: (e['chrono'], e['identity']),
      };
      expect(sent, {
        'p-aaaaaaaaaaaa': (true, true),
        'p-bbbbbbbbbbbb': (true, true),
        'p-cccccccccccc': (true, false),
      });
      expect(checkin.erasures(), isEmpty);
      expect(c.status()['erasures'], {
        'supported': true,
        'sent': 3,
        'pending': 0,
      });
      site.requests.clear();
      expect(await c.runOnce(), isTrue);
      expect(site.paths(), isEmpty);
    });

    test('a refusal keeps it; a site server without the endpoint is asked '
        'once', () async {
      final c = client();
      checkin.erasePlayer('p-aaaaaaaaaaaa');
      site.fail.add((503, {'detail': 'unavailable'}, {}));
      expect(await c.runOnce(), isFalse);
      expect(checkin.erasures(), hasLength(1)); // not lost
      site.noErasures = true;
      expect(await c.runOnce(), isTrue, reason: c.lastError);
      expect(c.erasuresSupported, isFalse);
      expect(checkin.erasures(), hasLength(1)); // kept for the retention
      site.requests.clear();
      expect(await c.runOnce(), isTrue);
      expect(site.paths(), isEmpty);
      wall += 366 * 86400; // the chrono retention ends the record
      expect(checkin.purge(force: true)!['erasure_records'], 1);
    });

    test('with no sync nothing is kept', () {
      checkin.erasePlayer('p-aaaaaaaaaaaa', chronoToo: true);
      expect(checkin.erasures(), isEmpty);
    });

    test('an ended game goes after the game retention, and with a sync '
        'only once the site server has all of it', () async {
      final gid = play();
      final seed = seedOf(gid);
      wall += 400 * 86400;
      final c = client();
      // The site server has not confirmed it: kept, whatever its age.
      var out = checkin.purge(force: true)!;
      expect((out['games'], out['games_unsynced_kept']), (0, 1));
      expect(engine.store.game(gid), isNotNull);
      expect(await c.runOnce(), isTrue, reason: c.lastError);
      expect(c.syncState(gid, seed)['final'], isTrue);
      final logged = engine.store.eventLog(gid).length;
      expect(logged, greaterThan(0));
      out = checkin.purge(force: true)!;
      expect((out['games'], out['game_events']), (1, logged));
      expect(engine.store.game(gid), isNull);
      expect(engine.store.eventLog(gid), isEmpty);
      expect(engine.store.scores(gid), isEmpty);
      expect(c.syncState(gid, seed)['final'], isFalse); // its bookkeeping went
    });

    test('a purged game leaves its team results for 365 days, with no player '
        'id (SR-88)', () {
      final gid = play();
      engine.store.saveScores(gid, {'red': 9, 'blue': 4});
      final tie = play();
      engine.store.saveScores(tie, {'red': 3, 'blue': 3});
      expect(checkin.gameResults()['results'], isEmpty);
      wall += 95 * 86400;
      final out = checkin.purge(force: true)!;
      expect((out['games'], out['game_results_expired']), (2, 0));
      expect(engine.store.game(gid), isNull);
      final results = (checkin.gameResults()['results']! as List)
          .cast<Map<String, Object?>>();
      expect(results, hasLength(2));
      final won = results.firstWhere((r) => r['winner'] != null);
      expect(won['team_totals'], {'red': 9, 'blue': 4});
      expect(won['winner'], 'red');
      expect(results.where((r) => r['winner'] == null), hasLength(1)); // a tie
      for (final r in results) {
        expect(r.keys.toSet(), {
          'name',
          'mode_id',
          'teams',
          'team_totals',
          'winner',
          'state',
          'duration_ms',
          'started_at',
          'ended_at',
        });
      }
      wall += 271 * 86400; // 366 days after the games ended
      expect(checkin.purge(force: true)!['game_results_expired'], 2);
      expect(checkin.gameResults()['results'], isEmpty);
    });

    test('a game past a year when it goes leaves no result', () {
      play();
      checkin.setSettings({'game_retention_days': 730});
      wall += 731 * 86400;
      expect(checkin.purge(force: true)!['games'], 1);
      expect(checkin.gameResults()['results'], isEmpty);
    });

    test('the field\'s own days, and no sync: age alone decides', () {
      final gid = play();
      wall += 40 * 86400;
      expect(checkin.purge(force: true)!['games'], 0); // a year by default
      checkin.setSettings({'game_retention_days': 30});
      expect(checkin.purge(force: true)!['games'], 1);
      expect(engine.store.game(gid), isNull);
      final live = play(end: false);
      wall += 4000 * 86400;
      expect(checkin.purge(force: true)!['games'], 0);
      expect(engine.store.game(live), isNotNull); // a game not ended stays
    });
  });

  group('game day', () {
    Map<String, Object?> scheduled({String status = 'published'}) => {
      'sync_version': 1,
      'games': [
        {
          'scheduled_game_id': scheduledId,
          'title': 'Domingo de manhã',
          'starts_at': t0 + 3600,
          'ends_at': t0 + 3600 + 7200,
          'status': status,
          'teams': ['red', 'blue'],
          'federation': 'off',
          'predeclare_replicas': true,
          'registered': 2,
          'mode_id': domination,
        },
      ],
    };

    Map<String, Object?> roster() => {
      'sync_version': 1,
      'scheduled_game_id': scheduledId,
      'status': 'published',
      'federation': 'off',
      'registrations': [
        {
          'registration_id': '7a000000-0000-4000-8000-000000000001',
          'player_id': 'p-aaaaaaaaaaaa',
          'display_name': 'Falcão',
          'team_preference': 'red',
          'ticket_sha256': sha256.convert(List.filled(32, 9)).toString(),
          'replicas': [
            {
              'declaration_id': '7d000000-0000-4000-8000-000000000001',
              'type': 'aeg',
              'class': 'rifle',
            },
          ],
        },
        {
          'registration_id': '7a000000-0000-4000-8000-000000000002',
          'player_id': 'p-bbbbbbbbbbbb',
          'display_name': 'Corvo',
          'replicas': <Object?>[],
        },
      ],
    };

    group('other fields\' chrono records (S14-5)', () {
      const falcao = 'p-aaaaaaaaaaaa';
      late MarshalKey rui;
      late int gid;
      late ControllerSync c;

      Future<Map<String, Object?>> record({
        double v = 100,
        String player = 'p-arenaarena22',
        bool tamper = false,
      }) async {
        final r = await signReading(
          ChronoReading.measure(
            replicaId: newUuid(),
            playerId: player,
            type: ReadingType.spotcheck,
            velocityMps: v,
            bbWeightG: 0.2,
            chronoId: 'chrono-2',
            marshalId: 'm-rui',
            marshalName: 'Rui',
            fieldId: 'arena',
            timestamp: DateTime.utc(2027, 1, 10, 9),
          ),
          rui,
        );
        final json = r.toJson();
        if (tamper) json['velocity_mps'] = 90.0;
        return {
          'field': 'Arena Norte',
          'record': jsonEncode(json),
          'public_key': base64.encode(rui.publicKey),
          '_id': r.readingId,
        };
      }

      Map<String, Object?> answer(
        List<(String, List<Map<String, Object?>>)> p,
      ) => {
        'sync_version': 1,
        'scheduled_game_id': scheduledId,
        'players': [
          for (final (pid, rs) in p)
            {
              'player_id': pid,
              'readings': [
                for (final r in rs)
                  {
                    for (final e in r.entries)
                      if (e.key != '_id') e.key: e.value,
                  },
              ],
            },
        ],
      };

      Future<List<Object?>> shown() async {
        final list = checkin.chronoList(ApiViewer.gm, gid);
        final players = (list['players']! as List).cast<Map<String, Object?>>();
        return [
          for (final s
              in players.firstWhere(
                    (p) => p['player_id'] == falcao,
                  )['shared_readings']!
                  as List)
            (s as Map)['reading_id'],
        ];
      }

      setUp(() async {
        rui = await MarshalKey.fromSeed(List.filled(32, 5));
        site.gets['/api/v1/sync/schedule'] = scheduled();
        site.gets['/api/v1/sync/claims'] = {
          'sync_version': 1,
          'claims': <Object?>[],
        };
        c = client();
        expect(await c.runOnce(), isTrue, reason: c.lastError);
        final made = api.handle(
          'POST',
          Uri.parse('/api/v1/schedule/$scheduledId/game'),
          authorization: 'Bearer g',
          body: '{}',
        );
        gid = (made.body! as Map)['id']! as int;
        site.gets['/api/v1/sync/roster'] = roster();
        expect(await c.runOnce(), isTrue, reason: c.lastError);
      });

      test('shown marked as from another field, never judged, counted or '
          'sent back; only the roster\'s players and what verifies', () async {
        final counts = checkin.chronoList(ApiViewer.gm, gid)['counts'];
        final good = await record(v: 250); // far over any limit
        final bad = await record(tamper: true);
        final stranger = await record(player: 'p-cccccccccccc');
        site.gets['/api/v1/sync/chrono'] = answer([
          (falcao, [good, bad]),
          ('p-cccccccccccc', [stranger]),
        ]);
        site.requests.clear();
        expect(await c.runOnce(), isTrue, reason: c.lastError);
        expect(await shown(), [good['_id']]);
        final list = checkin.chronoList(ApiViewer.gm, gid);
        final view =
            ((list['players']! as List).first as Map)['shared_readings']!
                as List;
        expect(
          (view.single as Map)..removeWhere(
            (k, _) => ![
              'field',
              'from_other_field',
              'type',
              'marshal_name',
            ].contains(k),
          ),
          {
            'field': 'Arena Norte',
            'from_other_field': true,
            'type': 'spotcheck',
            'marshal_name': 'Rui',
          },
        );
        expect(list['counts'], counts);
        expect(checkin.sharedView('p-cccccccccccc'), isEmpty);
        expect(checkin.playerReadings(falcao), isEmpty); // not the field's own
        expect(site.paths().contains('chrono'), isFalse); // never sent back
        expect((c.status()['game_day']! as Map)['shared_chrono'], {
          'supported': true,
          'stored': 1,
        });
        // The check-in's row shows them too.
        final rows =
            (checkin.listCheckins(ApiViewer.gm, gid)['checkins']! as List)
                .cast<Map<String, Object?>>();
        expect(
          (rows.firstWhere((r) => r['player_id'] == falcao)['shared_readings']!
                  as List)
              .length,
          1,
        );
      });

      test('a withdrawn consent takes them away; an older server is skipped; '
          'after the start nothing is pulled', () async {
        final first = await record();
        site.gets['/api/v1/sync/chrono'] = answer([
          (falcao, [first]),
        ]);
        expect(await c.runOnce(), isTrue, reason: c.lastError);
        expect(await shown(), [first['_id']]);
        site.gets['/api/v1/sync/chrono'] = answer([]);
        expect(await c.runOnce(), isTrue, reason: c.lastError);
        expect(await shown(), isEmpty);
        site.gets['/api/v1/sync/chrono'] = answer([
          (falcao, [first]),
        ]);
        engine.startGame(gid, force: true);
        expect(await c.runOnce(), isTrue, reason: c.lastError);
        expect(await shown(), isEmpty); // not pulled after the start
        site.gets.remove('/api/v1/sync/chrono');
        expect(await c.runOnce(), isTrue, reason: c.lastError);
        expect(c.sharedChronoSupported, isTrue); // no pull was tried
      });

      test(
        'an erased account or a withdrawn consent (copies_revoked) takes the '
        'copies away even after the start (PRIV-5)',
        () async {
          final first = await record();
          site.gets['/api/v1/sync/chrono'] = answer([
            (falcao, [first]),
          ]);
          expect(await c.runOnce(), isTrue, reason: c.lastError);
          expect(await shown(), [first['_id']]);
          engine.startGame(gid, force: true);
          expect(await c.runOnce(), isTrue, reason: c.lastError);
          expect(await shown(), [
            first['_id'],
          ]); // kept: nothing changes after the start
          site.gets['/api/v1/sync/schedule'] = {
            ...scheduled(),
            'copies_revoked': [
              {'player_id': falcao, 'reason': 'erasure', 'at': t0.toInt()},
            ],
          };
          expect(await c.runOnce(), isTrue, reason: c.lastError);
          expect(await shown(), isEmpty);
          expect(
            await c.runOnce(),
            isTrue,
            reason: c.lastError,
          ); // every cycle: nothing more
          expect(await shown(), isEmpty);
        },
      );

      test('an older site server has the roster but not the records', () async {
        site.gets.remove('/api/v1/sync/chrono');
        site.gets['/api/v1/sync/roster'] = roster();
        expect(await c.runOnce(), isTrue, reason: c.lastError);
        expect(c.sharedChronoSupported, isFalse);
        expect(c.gameDaySupported, isTrue);
      });

      test('retention and erasure', () async {
        final r = await record();
        site.gets['/api/v1/sync/chrono'] = answer([
          (falcao, [r]),
        ]);
        expect(await c.runOnce(), isTrue, reason: c.lastError);
        expect(checkin.sharedView(falcao), hasLength(1));
        wall += 366 * 86400;
        expect(checkin.purge(force: true)!['shared_readings'], 1);
        expect(checkin.sharedView(falcao), isEmpty);
        wall -= 366 * 86400;
        expect(await c.runOnce(), isTrue, reason: c.lastError);
        expect(checkin.sharedView(falcao), hasLength(1));
        checkin.erasePlayer(falcao);
        expect(checkin.sharedView(falcao), isEmpty);
      });

      test(
        'the shared vectors: what a controller keeps of an answer',
        () async {
          final vectors =
              (loadVectors('sync.json')['shared_chrono_apply']! as List)
                  .cast<Map<String, Object?>>();
          final records = {
            for (final v
                in (loadVectors('chrono_record.json')['valid']! as List))
              ((v as Map)['record'] as Map)['reading_id']: v['record'],
          };
          Future<Map<String, Object?>> apply(Map<String, Object?> v) =>
              checkin.applySharedChrono(
                gid,
                (v['roster']! as List).cast<String>(),
                syncAnswers['shared_chrono']!(
                  jsonDecode(jsonEncode(v['answer'])),
                ),
              );
          for (final v in vectors) {
            checkin.debugSetLocalReadings([
              for (final id in (v['local_reading_ids']! as List))
                (records[id]! as Map).cast<String, Object?>(),
            ]);
            if (v['after'] == 'apply_answer_first') await apply(vectors.first);
            final result = await apply(v);
            final stored = v['stored']! as Map;
            for (final pid in stored.keys) {
              expect(
                [for (final s in checkin.sharedView('$pid')) s['reading_id']]
                  ..sort(),
                ((stored[pid]! as List).cast<String>())..sort(),
                reason: '${v['name']} $pid',
              );
            }
            expect(result['dropped'], v['dropped'], reason: '${v['name']}');
          }
        },
      );
    });

    test('a marshal takes a printed ticket with their own token: in at '
        'once, or pending under the APD rule; who is kept and logged '
        '(TKT-1 to TKT-4)', () async {
      site.gets['/api/v1/sync/schedule'] = scheduled();
      site.gets['/api/v1/sync/claims'] = {
        'sync_version': 1,
        'claims': <Object?>[],
      };
      final c = client();
      expect(await c.runOnce(), isTrue, reason: c.lastError);
      final made = api.handle(
        'POST',
        Uri.parse('/api/v1/schedule/$scheduledId/game'),
        authorization: 'Bearer g',
        body: '{}',
      );
      final gid = (made.body! as Map)['id']! as int;
      final r = roster();
      (r['registrations']! as List).add({
        'registration_id': '7a000000-0000-4000-8000-000000000003',
        'player_id': 'p-cccccccccccc',
        'display_name': 'Gaio',
        'ticket_sha256': sha256.convert(List.filled(32, 7)).toString(),
        'replicas': <Object?>[],
      });
      site.gets['/api/v1/sync/roster'] = r;
      expect(await c.runOnce(), isTrue, reason: c.lastError);
      final logged = <String>[];
      checkin.audit = logged.add;
      ApiResponse call(
        String method,
        String path,
        String? token, [
        Object? b,
      ]) => api.handle(
        method,
        Uri.parse(path),
        authorization: token == null ? null : 'Bearer $token',
        body: b == null ? '' : jsonEncode(b),
      );
      String ticket(String reg, String pid, int seed) => tkt.ticketToText(
        tkt.encodeTicket(
          tkt.CheckinTicket(
            registrationId: reg,
            playerId: pid,
            secret: Uint8List.fromList(List.filled(32, seed)),
          ),
        ),
      );
      final falcao = ticket(
        '7a000000-0000-4000-8000-000000000001',
        'p-aaaaaaaaaaaa',
        9,
      );
      final gaio = ticket(
        '7a000000-0000-4000-8000-000000000003',
        'p-cccccccccccc',
        7,
      );
      expect(
        call('POST', '/api/v1/games/$gid/checkin/open', 'g', {}).status,
        200,
      );
      // A player the GM makes a marshal; their token is renewed for the role.
      final first = call('POST', '/api/v1/checkin', null, {
        'game_id': gid,
        'player_id': 'p-mmmmmmmmmmmm',
        'player_secret': base64Url
            .encode(List.filled(32, 3))
            .replaceAll('=', ''),
        'display_name': 'Marta',
        'notice_version': 2,
      });
      expect(first.status, 201, reason: '${first.body}');
      final plain = (first.body! as Map)['token']! as String;
      expect(
        call('PATCH', '/api/v1/games/$gid/checkins/p-mmmmmmmmmmmm', 'g', {
          'role': 'marshal',
          'status': 'checked_in',
        }).status,
        200,
      );
      // A player's token and the read token are no staff.
      final path = '/api/v1/games/$gid/checkins/ticket';
      expect(call('POST', path, plain, {'ticket': falcao}).status, 403);
      expect(call('POST', path, 'r', {'ticket': falcao}).status, 403);
      final m =
          (call('POST', '/api/v1/checkin/token', plain).body! as Map)['token']!
              as String;
      var a = call('POST', path, m, {'ticket': falcao});
      expect(a.status, 200, reason: '${a.body}');
      var row = a.body! as Map;
      expect(
        (row['status'], row['already'], row['display_name']),
        ('checked_in', false, 'Falcão'),
      );
      expect(row['ticket_scanned_by'], 'p-mmmmmmmmmmmm');
      expect(row['ticket_scanned_at'], wall);
      expect(logged.single, contains('p-aaaaaaaaaaaa by p-mmmmmmmmmmmm'));
      expect(logged.single, isNot(contains('Falcão')));
      // Again: nothing changes, nothing is logged.
      a = call('POST', path, m, {'ticket': falcao});
      expect(((a.body! as Map)['already'], logged.length), (true, 1));
      // A ticket a newer one replaced.
      a = call('POST', path, m, {
        'ticket': ticket(
          '7a000000-0000-4000-8000-000000000001',
          'p-aaaaaaaaaaaa',
          8,
        ),
      });
      expect(a.status, 403);
      expect(
        ((a.body! as Map)['detail']! as String).startsWith('ticket_not_newest'),
        isTrue,
      );
      // The APD rule holds: the ticket is not the card.
      expect(
        call('PUT', '/api/v1/checkin/settings', 'g', {
          'federation': 'optional',
          'apd': {
            'accepted': ['fpa'],
            'checkin': true,
          },
        }).status,
        200,
      );
      a = call('POST', path, m, {'ticket': gaio});
      row = a.body! as Map;
      expect((row['status'], row['already']), ('pending', false));
      final card = call(
        'PATCH',
        '/api/v1/games/$gid/checkins/p-cccccccccccc',
        m,
        {'federation_seen': true},
      );
      expect(
        ((card.body! as Map)['status'], (card.body! as Map)['card_checked_by']),
        ('checked_in', 'p-mmmmmmmmmmmm'),
      );
      // The CSV keeps who took the ticket.
      final csv = call('GET', '/api/v1/games/$gid/checkins.csv', 'g');
      expect(csv.text, contains('ticket_scanned_by,ticket_scanned_at'));
      // A desk's pace, never a flood: 60 a minute per staff id.
      var limited = 0;
      for (var i = 0; i < 61 && limited == 0; i++) {
        if (call('POST', path, m, {'ticket': gaio}).status == 429) limited++;
      }
      expect(limited, 1);
      // The GM token has its own count.
      expect(call('POST', path, 'g', {'ticket': gaio}).status, 200);
    });

    test('a ticket scan asks before confirming a pending app check-in, then '
        'confirms it or discards it for the ticket holder; the card check '
        'still waits; a failing verdict needs the override; a confirmed '
        'player is already (TKT-7, TKS-1 to TKS-5)', () async {
      site.gets['/api/v1/sync/schedule'] = scheduled();
      site.gets['/api/v1/sync/claims'] = {
        'sync_version': 1,
        'claims': <Object?>[],
      };
      final c = client();
      expect(await c.runOnce(), isTrue, reason: c.lastError);
      final made = api.handle(
        'POST',
        Uri.parse('/api/v1/schedule/$scheduledId/game'),
        authorization: 'Bearer g',
        body: '{}',
      );
      final gid = (made.body! as Map)['id']! as int;
      final r = roster();
      (r['registrations']! as List).add({
        'registration_id': '7a000000-0000-4000-8000-000000000003',
        'player_id': 'p-cccccccccccc',
        'display_name': 'Gaio',
        'ticket_sha256': sha256.convert(List.filled(32, 7)).toString(),
        'replicas': <Object?>[],
      });
      (r['registrations']! as List).add({
        'registration_id': '7a000000-0000-4000-8000-000000000004',
        'player_id': 'p-dddddddddddd',
        'display_name': 'Pardal',
        'ticket_sha256': sha256.convert(List.filled(32, 6)).toString(),
        'replicas': <Object?>[],
      });
      site.gets['/api/v1/sync/roster'] = r;
      expect(await c.runOnce(), isTrue, reason: c.lastError);
      final logged = <String>[];
      checkin.audit = logged.add;
      ApiResponse call(
        String method,
        String path,
        String? token, [
        Object? b,
      ]) => api.handle(
        method,
        Uri.parse(path),
        authorization: token == null ? null : 'Bearer $token',
        body: b == null ? '' : jsonEncode(b),
      );
      String b64(int seed) =>
          base64Url.encode(List.filled(32, seed)).replaceAll('=', '');
      String ticket(String reg, String pid, int seed) => tkt.ticketToText(
        tkt.encodeTicket(
          tkt.CheckinTicket(
            registrationId: reg,
            playerId: pid,
            secret: Uint8List.fromList(List.filled(32, seed)),
          ),
        ),
      );
      ApiResponse selfCheckin(String reg, String pid, int seed, int key) =>
          call('POST', '/api/v1/checkin', null, {
            'game_id': gid,
            'player_id': pid,
            'player_secret': b64(key),
            'display_name': 'X',
            'notice_version': 2,
            'registration_id': reg,
            'ticket': b64(seed),
          });
      expect(
        call('POST', '/api/v1/games/$gid/checkin/open', 'g', {}).status,
        200,
      );
      final first = call('POST', '/api/v1/checkin', null, {
        'game_id': gid,
        'player_id': 'p-mmmmmmmmmmmm',
        'player_secret': b64(3),
        'display_name': 'Marta',
        'notice_version': 2,
      });
      final plain = (first.body! as Map)['token']! as String;
      expect(
        call('PATCH', '/api/v1/games/$gid/checkins/p-mmmmmmmmmmmm', 'g', {
          'role': 'marshal',
        }).status,
        200,
      );
      final m =
          (call('POST', '/api/v1/checkin/token', plain).body! as Map)['token']!
              as String;
      expect(
        call('PUT', '/api/v1/checkin/settings', 'g', {
          'confirm': 'staff',
          'federation': 'optional',
        }).status,
        200,
      );
      const falcaoReg = '7a000000-0000-4000-8000-000000000001';
      const gaioReg = '7a000000-0000-4000-8000-000000000003';
      final appAt = wall;
      var a = selfCheckin(falcaoReg, 'p-aaaaaaaaaaaa', 9, 4);
      expect((a.status, (a.body! as Map)['status']), (201, 'pending'));
      final appToken = (a.body! as Map)['token']! as String;
      // The scan alone does not confirm an app check-in: staff decide.
      final path = '/api/v1/games/$gid/checkins/ticket';
      final falcao = ticket(falcaoReg, 'p-aaaaaaaaaaaa', 9);
      wall += 60;
      a = call('POST', path, m, {'ticket': falcao});
      var row = a.body! as Map;
      expect(
        (row['status'], row['already'], row['confirmed'], row['discarded']),
        ('pending', false, false, false),
      );
      expect(row['decision'], {
        'kind': 'app_checkin',
        'name': 'X',
        'at': appAt,
        'roster_name': 'Falcão',
        'app_binding': 'unbound',
      });
      expect(row['ticket_scanned_by'], isNull);
      expect(logged.single, contains('staff to decide (app_checkin)'));
      logged.clear();
      expect(
        call('POST', path, m, {'ticket': falcao, 'app_checkin': 'x'}).status,
        400,
      );
      expect(
        call('POST', path, m, {'ticket': falcao, 'override': 'yes'}).status,
        400,
      );
      // Confirmed: the scan is the staff confirmation, recorded as the scan.
      a = call('POST', path, m, {'ticket': falcao, 'app_checkin': 'confirm'});
      row = a.body! as Map;
      expect(row.containsKey('decision'), isFalse);
      expect(
        (row['status'], row['already'], row['confirmed'], row['checked_in_at']),
        ('checked_in', false, true, wall),
      );
      expect(row['ticket_scanned_by'], 'p-mmmmmmmmmmmm');
      expect(row['apd_override'], isFalse);
      expect(logged.single, contains('by p-mmmmmmmmmmmm, checked_in'));
      expect(logged.single, contains('(confirmed)'));
      // A confirmed player: already, nothing logged.
      row = call('POST', path, m, {'ticket': falcao}).body! as Map;
      expect(
        (row['already'], row['confirmed'], logged.length),
        (true, false, 1),
      );
      // The confirmed app keeps working.
      expect(call('GET', '/api/v1/checkin/me', appToken).status, 200);
      // Discarded: what the app sent goes, its token and identity with it.
      const pardalReg = '7a000000-0000-4000-8000-000000000004';
      a = selfCheckin(pardalReg, 'p-dddddddddddd', 6, 8);
      expect((a.status, (a.body! as Map)['status']), (201, 'pending'));
      final otherToken = (a.body! as Map)['token']! as String;
      final pardal = ticket(pardalReg, 'p-dddddddddddd', 6);
      expect(
        (call('POST', path, m, {'ticket': pardal}).body! as Map)['decision'],
        isNotNull,
      );
      row =
          call('POST', path, m, {
                'ticket': pardal,
                'app_checkin': 'discard',
              }).body!
              as Map;
      expect(
        (row['status'], row['discarded'], row['display_name']),
        ('checked_in', true, 'Pardal'),
      );
      expect(logged.last, contains('(app check-in discarded)'));
      expect(call('GET', '/api/v1/checkin/me', otherToken).status, 401);
      // The ticket holder's own phone checks in with the ticket and binds.
      a = selfCheckin(pardalReg, 'p-dddddddddddd', 6, 11);
      expect((a.status, (a.body! as Map)['status']), (200, 'checked_in'));
      expect(selfCheckin(pardalReg, 'p-dddddddddddd', 6, 8).status, 409);
      // With the APD rule's card check the player stays pending for it.
      expect(
        call('PUT', '/api/v1/checkin/settings', 'g', {
          'apd': {
            'accepted': ['fpa'],
            'checkin': true,
          },
        }).status,
        200,
      );
      a = selfCheckin(gaioReg, 'p-cccccccccccc', 7, 5);
      expect((a.status, (a.body! as Map)['status']), (201, 'pending'));
      final gaio = ticket(gaioReg, 'p-cccccccccccc', 7);
      row = call('POST', path, m, {'ticket': gaio}).body! as Map;
      expect((row['decision']! as Map)['kind'], 'app_checkin');
      row =
          call('POST', path, m, {
                'ticket': gaio,
                'app_checkin': 'confirm',
              }).body!
              as Map;
      expect(
        (row['status'], row['already'], row['confirmed'], row['checked_in_at']),
        ('pending', false, false, null),
      );
      expect(row['ticket_scanned_by'], 'p-mmmmmmmmmmmm');
      row = call('POST', path, 'g', {'ticket': gaio}).body! as Map;
      expect(
        (row['status'], row['already'], row['ticket_scanned_by']),
        ('pending', true, 'p-mmmmmmmmmmmm'),
      );
      final card = call(
        'PATCH',
        '/api/v1/games/$gid/checkins/p-cccccccccccc',
        m,
        {'federation_seen': true},
      );
      expect((card.body! as Map)['status'], 'checked_in');
      row = call('POST', path, m, {'ticket': gaio}).body! as Map;
      expect((row['already'], row['confirmed']), (true, false));
      // A stored verdict other than valid: the scan answers it, changes
      // nothing, and only the marshal's override confirms (TKS-5).
      checkin.debugUpdateCheckin(gid, 'p-cccccccccccc', {
        'status': 'pending',
        'checked_in_at': null,
        'apd_verdict': 'expired',
      });
      row = call('POST', path, m, {'ticket': gaio}).body! as Map;
      expect(
        (row['status'], row['already'], row['confirmed']),
        ('pending', false, false),
      );
      expect(row['decision'], {'kind': 'membership', 'verdict': 'expired'});
      row =
          call('POST', path, m, {'ticket': gaio, 'override': true}).body!
              as Map;
      expect(
        (row['status'], row['confirmed'], row['apd_override']),
        ('checked_in', true, true),
      );
    });

    test('the registering phone proves its key: bound or unbound for '
        'staff, never a refusal; a challenge this controller did not give is '
        '409 (TKB-1 to TKB-8)', () async {
      site.gets['/api/v1/sync/schedule'] = scheduled();
      site.gets['/api/v1/sync/claims'] = {
        'sync_version': 1,
        'claims': <Object?>[],
      };
      final c = client();
      expect(await c.runOnce(), isTrue, reason: c.lastError);
      final made = api.handle(
        'POST',
        Uri.parse('/api/v1/schedule/$scheduledId/game'),
        authorization: 'Bearer g',
        body: '{}',
      );
      final gid = (made.body! as Map)['id']! as int;
      final phone = await BindingKey.fromSeed(List.filled(32, 0x31));
      final r = roster();
      final falcaoEntry = (r['registrations']! as List).first as Map;
      falcaoEntry['binding_key'] = phone.publicKeyText;
      site.gets['/api/v1/sync/roster'] = r;
      expect(await c.runOnce(), isTrue, reason: c.lastError);
      expect(site.queries['/api/v1/sync/roster']!.last, contains('binding=1'));
      final logged = <String>[];
      checkin.audit = logged.add;
      Future<ApiResponse> call(
        String method,
        String path,
        String? token, [
        Object? b,
      ]) => api.handleAsync(
        method,
        Uri.parse(path),
        authorization: token == null ? null : 'Bearer $token',
        body: b == null ? '' : jsonEncode(b),
      );
      String b64(int seed) =>
          base64Url.encode(List.filled(32, seed)).replaceAll('=', '');
      const falcaoReg = '7a000000-0000-4000-8000-000000000001';
      const pid = 'p-aaaaaaaaaaaa';
      Future<String> challenge() async {
        final a = await call('GET', '/api/v1/checkin/challenge', null);
        expect(a.status, 200);
        expect((a.body! as Map)['expires_in'], 300);
        return (a.body! as Map)['challenge']! as String;
      }

      Future<ApiResponse> selfCheckin(int secret, Object? binding) =>
          call('POST', '/api/v1/checkin', null, {
            'game_id': gid,
            'player_id': pid,
            'player_secret': b64(secret),
            'display_name': 'X',
            'notice_version': 2,
            'registration_id': falcaoReg,
            'ticket': b64(9),
            'binding': ?binding,
          });
      Future<Map<String, String>> prove(BindingKey key, int secret) async =>
          key.prove(
            challenge: await challenge(),
            gameId: gid,
            registrationId: falcaoReg,
            playerId: pid,
            playerSecret: List.filled(32, secret),
          );
      expect(
        (await call('POST', '/api/v1/games/$gid/checkin/open', 'g', {})).status,
        200,
      );
      // A copy of the ticket on another phone, with its own key: unbound.
      final thief = await BindingKey.fromSeed(List.filled(32, 0x32));
      var a = await selfCheckin(4, await prove(thief, 4));
      expect((a.status, (a.body! as Map)['app_binding']), (201, 'unbound'));
      expect(logged.single, contains('did not verify'));
      // The phone that holds the identity proves the registering key: bound
      // from then on.
      a = await selfCheckin(4, await prove(phone, 4));
      expect((a.status, (a.body! as Map)['app_binding']), (200, 'bound'));
      final list = await call('GET', '/api/v1/games/$gid/checkins', 'g');
      final rows = ((list.body! as Map)['checkins']! as List)
          .cast<Map<String, Object?>>();
      expect(
        rows.firstWhere((x) => x['player_id'] == pid)['app_binding'],
        'bound',
      );
      // A proof for another phone's secret does not bind; an older app (no
      // proof) is unbound; a challenge from elsewhere is 409; a proof
      // without a registration or of another shape is 400.
      expect((await selfCheckin(4, await prove(phone, 5))).status, 200);
      final other = Challenges(key: List.filled(32, 1)).issue();
      a = await selfCheckin(4, {
        'challenge': other,
        'signature': (await prove(phone, 4))['signature'],
      });
      expect(a.status, 409);
      expect('${(a.body! as Map)['detail']}', startsWith('binding_challenge'));
      expect((await selfCheckin(4, {'challenge': other})).status, 400);
      a = await call('POST', '/api/v1/checkin', null, {
        'game_id': gid,
        'player_id': 'p-zzzzzzzzzzzz',
        'player_secret': b64(12),
        'display_name': 'Y',
        'notice_version': 2,
        'binding': await prove(phone, 12),
      });
      expect(a.status, 400);
    });

    test('a decision shows whether the pending app check-in is bound, and a '
        'discard forgets it (TKB-5)', () async {
      site.gets['/api/v1/sync/schedule'] = scheduled();
      site.gets['/api/v1/sync/claims'] = {
        'sync_version': 1,
        'claims': <Object?>[],
      };
      final c = client();
      expect(await c.runOnce(), isTrue, reason: c.lastError);
      final made = api.handle(
        'POST',
        Uri.parse('/api/v1/schedule/$scheduledId/game'),
        authorization: 'Bearer g',
        body: '{}',
      );
      final gid = (made.body! as Map)['id']! as int;
      final phone = await BindingKey.fromSeed(List.filled(32, 0x31));
      final r = roster();
      ((r['registrations']! as List).first as Map)['binding_key'] =
          phone.publicKeyText;
      site.gets['/api/v1/sync/roster'] = r;
      expect(await c.runOnce(), isTrue, reason: c.lastError);
      Future<ApiResponse> call(
        String method,
        String path,
        String? token, [
        Object? b,
      ]) => api.handleAsync(
        method,
        Uri.parse(path),
        authorization: token == null ? null : 'Bearer $token',
        body: b == null ? '' : jsonEncode(b),
      );
      String b64(int seed) =>
          base64Url.encode(List.filled(32, seed)).replaceAll('=', '');
      const falcaoReg = '7a000000-0000-4000-8000-000000000001';
      expect(
        (await call('POST', '/api/v1/games/$gid/checkin/open', 'g', {})).status,
        200,
      );
      expect(
        (await call('PUT', '/api/v1/checkin/settings', 'g', {
          'confirm': 'staff',
        })).status,
        200,
      );
      final ch =
          ((await call('GET', '/api/v1/checkin/challenge', null)).body!
                  as Map)['challenge']!
              as String;
      var a = await call('POST', '/api/v1/checkin', null, {
        'game_id': gid,
        'player_id': 'p-aaaaaaaaaaaa',
        'player_secret': b64(4),
        'display_name': 'X',
        'notice_version': 2,
        'registration_id': falcaoReg,
        'ticket': b64(9),
        'binding': await phone.prove(
          challenge: ch,
          gameId: gid,
          registrationId: falcaoReg,
          playerId: 'p-aaaaaaaaaaaa',
          playerSecret: List.filled(32, 4),
        ),
      });
      expect(
        ((a.body! as Map)['status'], (a.body! as Map)['app_binding']),
        ('pending', 'bound'),
      );
      final falcao = tkt.ticketToText(
        tkt.encodeTicket(
          tkt.CheckinTicket(
            registrationId: falcaoReg,
            playerId: 'p-aaaaaaaaaaaa',
            secret: Uint8List.fromList(List.filled(32, 9)),
          ),
        ),
      );
      final path = '/api/v1/games/$gid/checkins/ticket';
      a = await call('POST', path, 'g', {'ticket': falcao});
      expect(((a.body! as Map)['decision']! as Map)['app_binding'], 'bound');
      a = await call('POST', path, 'g', {
        'ticket': falcao,
        'app_checkin': 'discard',
      });
      expect(
        ((a.body! as Map)['discarded'], (a.body! as Map)['app_binding']),
        (true, null),
      );
    });

    test('the schedule, a game made from it, its roster until the start, '
        'claims, and the outcomes after the end', () async {
      site.gets['/api/v1/sync/schedule'] = scheduled();
      site.gets['/api/v1/sync/claims'] = {
        'sync_version': 1,
        'claims': <Object?>[],
      };
      final c = client();
      expect(await c.runOnce(), isTrue, reason: c.lastError);
      final view = api.handle(
        'GET',
        Uri.parse('/api/v1/schedule'),
        authorization: 'Bearer r',
      );
      expect(view.status, 200);
      final sgames = (view.body! as Map)['games']! as List;
      expect((sgames.single as Map)['title'], 'Domingo de manhã');
      expect((view.body! as Map)['enabled'], isTrue);
      final made = api.handle(
        'POST',
        Uri.parse('/api/v1/schedule/$scheduledId/game'),
        authorization: 'Bearer g',
        body: '{}',
      );
      expect(made.status, 201, reason: '${made.body}');
      final game = made.body! as Map;
      expect(
        (game['name'], game['mode_id'], game['duration_ms']),
        ('Domingo de manhã', domination, 7200000),
      );
      final gid = game['id']! as int;
      site.gets['/api/v1/sync/roster'] = roster();
      expect(await c.runOnce(), isTrue, reason: c.lastError);
      final list = checkin.listCheckins(ApiViewer.gm, gid);
      final rows = (list['checkins']! as List).cast<Map<String, Object?>>();
      expect(rows.map((r) => r['status']), ['expected', 'expected']);
      expect(site.games[(gid, seedOf(gid))]!['scheduled_game_id'], scheduledId);
      // A player who arrives; the other never does.
      api.handle(
        'POST',
        Uri.parse('/api/v1/games/$gid/checkin/open'),
        authorization: 'Bearer g',
        body: '{}',
      );
      final r = api.handle(
        'POST',
        Uri.parse('/api/v1/checkin'),
        body: jsonEncode({
          'game_id': gid,
          'player_id': 'p-aaaaaaaaaaaa',
          'player_secret': base64Url
              .encode(List.filled(32, 1))
              .replaceAll('=', ''),
          'display_name': 'Falcão',
          'notice_version': 2,
          'registration_id': '7a000000-0000-4000-8000-000000000001',
          'ticket': base64Url.encode(List.filled(32, 9)).replaceAll('=', ''),
        }),
      );
      expect(r.status, 201, reason: '${r.body}');
      engine.startGame(gid, force: true);
      // After the start the roster is never applied again.
      site.gets['/api/v1/sync/roster'] = {
        ...roster(),
        'registrations': <Object?>[],
      };
      // Claims: one this controller knows with the same secret, one with
      // another, one it never saw.
      final secretSha = sha256
          .convert(
            utf8.encode(
              base64Url.encode(List.filled(32, 1)).replaceAll('=', ''),
            ),
          )
          .toString();
      site.gets['/api/v1/sync/claims'] = {
        'sync_version': 1,
        'claims': [
          {
            'claim_id': 'c1000000-0000-4000-8000-000000000001',
            'player_id': 'p-aaaaaaaaaaaa',
            'secret_sha256': checkin
                .fieldPlayer('p-aaaaaaaaaaaa')!
                .secretSha256,
          },
          {
            'claim_id': 'c1000000-0000-4000-8000-000000000002',
            'player_id': 'p-aaaaaaaaaaaa',
            'secret_sha256': 'f' * 64,
          },
          {
            'claim_id': 'c1000000-0000-4000-8000-000000000003',
            'player_id': 'p-cccccccccccc',
            'secret_sha256': secretSha,
          },
        ],
      };
      expect(await c.runOnce(), isTrue, reason: c.lastError);
      expect(checkin.listCheckins(ApiViewer.gm, gid)['checkins'], hasLength(2));
      expect(site.claimResults.map((x) => x['result']), [
        'confirmed',
        'refused',
        'unknown',
      ]);
      engine.endGame(gid);
      site.gets['/api/v1/sync/claims'] = {
        'sync_version': 1,
        'claims': <Object?>[],
      };
      expect(await c.runOnce(), isTrue, reason: c.lastError);
      final out = site.checkins.single;
      expect(out['walkins'], 0);
      final regs = (out['registrations']! as List).cast<Map<String, Object?>>();
      expect(
        {for (final x in regs) x['player_id']: x['outcome']},
        {'p-aaaaaaaaaaaa': 'checked_in', 'p-bbbbbbbbbbbb': 'no_show'},
      );
      // No names, ever.
      expect(jsonEncode(out), isNot(contains('Falcão')));
      site.requests.clear();
      await c.runOnce();
      expect(site.paths(), isNot(contains('checkins'))); // sent once
    });

    // Decisions PWI-*: [sync] push_walkins, as test_sync_schedule.py.
    Future<(ControllerSync, String)> walkinsThenEnd({
      required bool push,
    }) async {
      site.gets['/api/v1/sync/schedule'] = scheduled();
      site.gets['/api/v1/sync/claims'] = {
        'sync_version': 1,
        'claims': <Object?>[],
      };
      site.gets['/api/v1/sync/roster'] = {
        ...roster(),
        'registrations': <Object?>[],
      };
      final c = client(pushWalkins: push);
      expect(await c.runOnce(), isTrue, reason: c.lastError);
      final made = api.handle(
        'POST',
        Uri.parse('/api/v1/schedule/$scheduledId/game'),
        authorization: 'Bearer g',
        body: '{}',
      );
      expect(made.status, 201, reason: '${made.body}');
      final gid = (made.body! as Map)['id']! as int;
      expect(await c.runOnce(), isTrue, reason: c.lastError);
      api.handle(
        'POST',
        Uri.parse('/api/v1/games/$gid/checkin/open'),
        authorization: 'Bearer g',
        body: '{}',
      );
      const decl = 'd1000000-0000-4000-8000-000000000001';
      final r = api.handle(
        'POST',
        Uri.parse('/api/v1/checkin'),
        body: jsonEncode({
          'game_id': gid,
          'player_id': 'p-cccccccccccc',
          'player_secret': base64Url
              .encode(List.filled(32, 3))
              .replaceAll('=', ''),
          'display_name': 'Rita Secreta',
          'notice_version': 2,
          'replicas': [
            {
              'declaration_id': decl,
              'type': 'aeg',
              'class': 'rifle',
              'make_model': 'Tokyo Marui M4',
            },
          ],
        }),
      );
      expect(r.status, 201, reason: '${r.body}');
      engine.startGame(gid, force: true);
      engine.endGame(gid);
      return (c, decl);
    }

    test('walk-ins go as guests with push_walkins', () async {
      final (c, decl) = await walkinsThenEnd(push: true);
      expect(await c.runOnce(), isTrue, reason: c.lastError);
      final out = site.checkins.single;
      expect(out['walkins'], 1);
      expect(out['guests'], [
        {
          'player_id': 'p-cccccccccccc',
          'display_name': 'Rita Secreta',
          'declarations': [
            {
              'declaration_id': decl,
              'type': 'aeg',
              'class': 'rifle',
              'state': 'pending',
              'reading_id': null,
            },
          ],
        },
      ]);
      expect(jsonEncode(out), isNot(contains('Tokyo Marui')));
      expect((c.status()['game_day']! as Map)['walkins'], {
        'push': true,
        'supported': true,
        'guests_sent': 1,
      });
      site.requests.clear();
      await c.runOnce();
      expect(site.paths(), isNot(contains('checkins'))); // sent once
    });

    test('walk-ins are a count without push_walkins', () async {
      final (c, _) = await walkinsThenEnd(push: false);
      expect(await c.runOnce(), isTrue, reason: c.lastError);
      final out = site.checkins.single;
      expect(out['walkins'], 1);
      expect(out.containsKey('guests'), isFalse);
      expect(jsonEncode(out), isNot(contains('Rita Secreta')));
    });

    test('a site server that does not know guests gets the count', () async {
      site.noGuests = true;
      final (c, _) = await walkinsThenEnd(push: true);
      expect(await c.runOnce(), isTrue, reason: c.lastError);
      final out = site.checkins.single;
      expect(out.containsKey('guests'), isFalse);
      expect(out['walkins'], 1);
      expect(
        ((c.status()['game_day']! as Map)['walkins']! as Map)['supported'],
        isFalse,
      );
      site.requests.clear();
      await c.runOnce();
      expect(site.paths(), isNot(contains('checkins')));
    });

    test('a site server without game day is skipped quietly', () async {
      play();
      final c = client();
      expect(await c.runOnce(), isTrue);
      expect(c.status()['game_day'], containsPair('supported', false));
    });

    test('a cancelled scheduled game makes no game', () async {
      site.gets['/api/v1/sync/schedule'] = scheduled(status: 'cancelled');
      site.gets['/api/v1/sync/claims'] = {
        'sync_version': 1,
        'claims': <Object?>[],
      };
      await client().runOnce();
      expect(
        api
            .handle(
              'POST',
              Uri.parse('/api/v1/schedule/$scheduledId/game'),
              authorization: 'Bearer g',
              body: '{}',
            )
            .status,
        409,
      );
    });
  });

  group('the APD rule from the site (protocol/apd.md)', () {
    // The rule rides the check-in `settings` of BR24 (`?settings=1`), so
    // `[sync] branding = "site"` is what asks for it.
    Map<String, Object?> fieldAnswer({Object? apd, bool withApd = true}) => {
      'sync_version': 1,
      'field': {
        'field_name': null,
        'accent': null,
        'logo': null,
        'wallpaper': null,
      },
      'teams': <Object?>[],
      'settings': {
        'federation_label': null,
        'max_replicas': 5,
        'limit_template': {
          'id': 'uk',
          'name': 'UK',
          'status': 'unverified',
          'classes': {
            'rifle': {
              'max_energy_j': 1.3,
              'med_m': 0,
              'fire_mode': 'full_auto',
            },
          },
        },
        if (withApd) 'apd': apd,
      },
    };

    Map<String, Object?> put() => {
      'status': api
          .handle(
            'PUT',
            Uri.parse('/api/v1/checkin/settings'),
            authorization: 'Bearer g',
            body: jsonEncode({'apd': ApdRule.defaults.toJson()}),
            client: 'local',
          )
          .status,
    };

    test('applied with the settings; the console cannot change the rule; '
        'an older site server leaves it; the site\'s default puts the '
        'default back', () async {
      site.gets['/api/v1/sync/field'] = fieldAnswer(
        apd: {
          'accepted': ['apd-a'],
          'checkin': true,
          'expiry': true,
        },
      );
      final c = client(branding: 'site');
      expect(await c.runOnce(), isTrue, reason: c.lastError);
      expect(site.queries['/api/v1/sync/field'], ['settings=1']);
      final rule = checkin.apdRule();
      expect(rule.accepted, ['apd-a']);
      expect((rule.checkin, rule.expiry), (true, true));
      expect(put()['status'], 409);
      // Settings without an apd key (a site server that does not know it).
      site.gets['/api/v1/sync/field'] = fieldAnswer(withApd: false);
      expect(await c.runOnce(), isTrue, reason: c.lastError);
      expect(checkin.apdRule().accepted, ['apd-a']);
      // The site's rule is the default again.
      site.gets['/api/v1/sync/field'] = fieldAnswer(apd: <String, Object?>{});
      expect(await c.runOnce(), isTrue, reason: c.lastError);
      expect(checkin.apdRule(), ApdRule.defaults);
    });

    test('the retention days come with the settings and lock the console '
        '(RET-2)', () async {
      Map<String, Object?> days({int? chrono, int? game}) {
        final a = fieldAnswer(withApd: false);
        final st = a['settings']! as Map<String, Object?>;
        if (chrono != null) st['chrono_retention_days'] = chrono;
        if (game != null) st['game_retention_days'] = game;
        return a;
      }

      site.gets['/api/v1/sync/field'] = days(chrono: 180, game: 120);
      final c = client(branding: 'site');
      expect(await c.runOnce(), isTrue, reason: c.lastError);
      expect(checkin.retentionDays('chrono_retention_days'), 180);
      expect(checkin.retentionDays('game_retention_days'), 120);
      final locked = api.handle(
        'PUT',
        Uri.parse('/api/v1/checkin/settings'),
        authorization: 'Bearer g',
        body: jsonEncode({'game_retention_days': 400}),
        client: 'local',
      );
      expect(locked.status, 409);
      // A site server that does not send them leaves the last ones.
      site.gets['/api/v1/sync/field'] = days();
      expect(await c.runOnce(), isTrue, reason: c.lastError);
      expect(checkin.retentionDays('game_retention_days'), 120);
    });

    test('not pulled with local branding', () async {
      site.gets['/api/v1/sync/field'] = fieldAnswer(apd: {'checkin': true});
      final c = client();
      expect(await c.runOnce(), isTrue, reason: c.lastError);
      expect(site.requests.where((r) => r.$2 == '/api/v1/sync/field'), isEmpty);
      expect(checkin.apdRule(), ApdRule.defaults);
    });

    test('a rule the controller cannot read refuses the answer', () async {
      site.gets['/api/v1/sync/field'] = fieldAnswer(apd: {'checkin': 'yes'});
      final c = client(branding: 'site');
      await c.runOnce();
      expect(checkin.apdRule(), ApdRule.defaults);
    });
  });

  group('branding from the site', () {
    test('the field\'s branding and saved teams, images by SHA-256; the '
        'console may not change them', () async {
      final checked = checkImage(crestPng, 'image/png', ImageLimits.crest);
      final sha = sha256.convert(checked.data).toString();
      site.images[sha] = checked.data;
      Map<String, Object?> ref() => {
        'sha256': sha,
        'content_type': 'image/png',
        'width': checked.width,
        'height': checked.height,
        'bytes': checked.data.length,
      };
      site.gets['/api/v1/sync/field'] = {
        'sync_version': 1,
        'field': {
          'field_name': 'Campo do Sul',
          'accent': '#123456',
          'logo': ref(),
          'wallpaper': null,
        },
        'teams': [
          {
            'team_id': '0e000000-0000-4000-8000-000000000001',
            'name': 'Lobos',
            'colour': 'red',
            'crest': ref(),
            'club': {'slug': 'lobos', 'name': 'Clube Lobos'},
          },
        ],
      };
      final c = client(branding: 'site');
      expect(await c.runOnce(), isTrue, reason: c.lastError);
      final b = engine.branding!;
      expect(b.view()['field_name'], 'Campo do Sul');
      expect(b.view()['accent'], '#123456');
      expect(b.view()['source'], 'site'); // PKE-4: the console says so
      expect((b.view()['logo']! as Map)['id'], sha);
      final presets = b.teamPresets();
      expect(presets.single['name'], 'Lobos');
      expect(presets.single['source'], 'site');
      expect(c.imagesFetched, 1);
      final put = api.handle(
        'PUT',
        Uri.parse('/api/v1/field/branding'),
        authorization: 'Bearer g',
        body: jsonEncode({'accent': '#000000'}),
      );
      expect(put.status, 409);
      // The team gone from the site goes here too.
      (site.gets['/api/v1/sync/field']! as Map)['teams'] = <Object?>[];
      expect(await c.runOnce(), isTrue);
      expect(b.teamPresets(), isEmpty);
    });

    Map<String, Object?> fieldAnswer([Map<String, Object?>? settings]) => {
      'sync_version': 1,
      'field': {'field_name': 'Campo do Sul', 'accent': '#123456'},
      'teams': <Object?>[],
      'settings': ?settings,
    };
    Map<String, Object?> ukSettings() => {
      'federation_label': 'BAA',
      'max_replicas': 3,
      'limit_template': {
        'id': 'uk',
        'name': 'UK',
        'status': 'unverified',
        'classes': {
          'rifle': {'max_energy_j': 1.3, 'med_m': 0, 'fire_mode': 'full_auto'},
          'dmr': {'max_energy_j': 2.5, 'med_m': 30, 'fire_mode': 'semi_only'},
        },
      },
    };

    test('the field\'s check-in settings and limit template come in the same '
        'answer (BR24); they survive a restart', () async {
      expect(checkin.settings()['max_replicas'], 5);
      site.gets['/api/v1/sync/field'] = fieldAnswer(ukSettings());
      final c = client(branding: 'site');
      expect(await c.runOnce(), isTrue, reason: c.lastError);
      expect(site.queries['/api/v1/sync/field'], ['settings=1']);
      final st = checkin.settings();
      expect((st['federation_label'], st['max_replicas']), ('BAA', 3));
      expect(checkin.limits.id, 'uk');
      expect(checkin.limits.classes.keys.toSet(), {'rifle', 'dmr'});
      expect(checkin.limits.classes['dmr']!.maxEnergyJ, 2.5);
      expect(checkin.limits.classes['dmr']!.fireMode, FireMode.semiOnly);
      final status = c.status()['branding']! as Map;
      expect((status['settings'], status['settings_applied']), (true, 3));
      // Nothing changed: nothing is applied again.
      expect(await c.runOnce(), isTrue);
      expect((c.status()['branding']! as Map)['settings_applied'], 3);
      // A site without a federation label leaves the controller's own; a new
      // template replaces the old.
      site.gets['/api/v1/sync/field'] = fieldAnswer({
        ...ukSettings(),
        'federation_label': null,
        'max_replicas': 4,
        'limit_template': {
          'id': 'x',
          'name': 'X',
          'classes': {
            'open': {
              'max_energy_j': 9,
              'med_m': null,
              'fire_mode': 'bolt_only',
            },
          },
        },
      });
      expect(await c.runOnce(), isTrue);
      expect(checkin.settings()['federation_label'], 'BAA');
      expect(checkin.settings()['max_replicas'], 4);
      expect(checkin.limits.classes.keys.toList(), ['open']);
      // A restart keeps the field's rules, while the site keeps the branding.
      engine.close();
      engine = boot();
      expect(checkin.limits.id, 'portugal');
      client(branding: 'site');
      expect(checkin.limits.id, 'x');
      expect(checkin.settings()['max_replicas'], 4);
    });

    test('with local branding the settings are not asked for, nor kept '
        '(BR24)', () async {
      site.gets['/api/v1/sync/field'] = fieldAnswer(ukSettings());
      final c = client(); // branding stays local: nothing is pulled
      expect(await c.runOnce(), isTrue);
      expect(site.queries['/api/v1/sync/field'], isNull);
      expect(checkin.limits.id, 'portugal');
      expect(checkin.settings()['max_replicas'], 5);
    });

    test('an older site server sends no settings (BR24)', () async {
      site.gets['/api/v1/sync/field'] = fieldAnswer();
      final c = client(branding: 'site');
      expect(await c.runOnce(), isTrue, reason: c.lastError);
      expect(checkin.limits.id, 'portugal');
      expect(checkin.settings()['max_replicas'], 5);
      expect((c.status()['branding']! as Map)['settings'], false);
      expect(engine.branding!.view()['accent'], '#123456');
    });

    test('a settings block out of form is refused, nothing applied', () async {
      final bad = ukSettings();
      ((bad['limit_template']! as Map)['classes']! as Map)['rifle'] = {
        'max_energy_j': 0,
        'med_m': 0,
        'fire_mode': 'full_auto',
      };
      site.gets['/api/v1/sync/field'] = fieldAnswer(bad);
      final c = client(branding: 'site');
      expect(await c.runOnce(), isFalse);
      expect(c.lastError, 'bad_answer');
      expect(checkin.settings()['max_replicas'], 5);
    });

    test('field.changed pulls at once, only with the site\'s branding '
        '(BR24)', () async {
      final c = client(branding: 'site');
      c.fieldChanged();
      expect((c.status()['branding']! as Map)['field_changes'], 1);
      final local = client();
      local.fieldChanged();
      expect((local.status()['branding']! as Map)['field_changes'], 0);
    });

    test('field.changed what pulls the library and the schedule too '
        '(PKD-1)', () {
      final c = client(library: true);
      c
        ..fieldChanged(['library'])
        ..fieldChanged(['schedule'])
        ..fieldChanged(['branding'])
        ..fieldChanged();
      expect((c.status()['library']! as Map)['changes'], 1);
      expect((c.status()['game_day']! as Map)['changes'], 1);
      expect((c.status()['branding']! as Map)['field_changes'], 0);
    });

    test('an image that does not hash to its name is refused', () async {
      final checked = checkImage(crestPng, 'image/png', ImageLimits.crest);
      final sha = sha256.convert(checked.data).toString();
      site.images[sha] = Uint8List.fromList([...checked.data, 0]);
      site.gets['/api/v1/sync/field'] = {
        'sync_version': 1,
        'field': {
          'logo': {
            'sha256': sha,
            'content_type': 'image/png',
            'width': checked.width,
            'height': checked.height,
            'bytes': checked.data.length,
          },
        },
        'teams': <Object?>[],
      };
      final c = client(branding: 'site');
      expect(await c.runOnce(), isTrue);
      expect(engine.branding!.view()['logo'], isNull);
      expect(c.brandingError, '1 images not fetched yet');
    });
  });

  group('the library', () {
    test('a scenario installed from the site once, a preset saved; a refused '
        'manifest is not fetched again', () async {
      final sha = sha256.convert(utf8.encode(manifest)).toString();
      site.gets['/api/v1/sync/presets'] = {
        'sync_version': 1,
        'scenarios': [
          {
            'scenario_id': 'org.club.vectors',
            'revision': 1,
            'version': '1.0.0',
            'name': 'Vectors',
            'sha256': sha,
          },
          {
            'scenario_id': 'org.club.broken',
            'revision': 1,
            'version': '1.0.0',
            'name': 'Broken',
            'sha256': sha256.convert(utf8.encode('id: x')).toString(),
          },
        ],
        'presets': [
          {
            'preset_id': '9e000000-0000-4000-8000-000000000001',
            'name': 'Domingo curto',
            'mode_id': domination,
            'params': <String, Object?>{},
          },
        ],
      };
      site.gets['/api/v1/sync/scenarios/org.club.vectors'] = {
        'sync_version': 1,
        'scenario_id': 'org.club.vectors',
        'revision': 1,
        'sha256': sha,
        'manifest': manifest,
      };
      site.gets['/api/v1/sync/scenarios/org.club.broken'] = {
        'sync_version': 1,
        'scenario_id': 'org.club.broken',
        'revision': 1,
        'sha256': sha256.convert(utf8.encode('id: x')).toString(),
        'manifest': 'id: x',
      };
      final c = client(library: true);
      expect(await c.runOnce(), isTrue, reason: c.lastError);
      expect(c.scenariosInstalled, 1);
      expect(engine.modes.package('org.club.vectors'), isNotNull);
      expect(
        engine.modes.presets().map((p) => p['name']),
        contains('Domingo curto'),
      );
      expect(c.libraryError, contains('org.club.broken'));
      site.requests.clear();
      await c.runOnce();
      expect(
        site.requests.where((r) => r.$2.startsWith('/api/v1/sync/scenarios/')),
        isEmpty,
      );
    });
  });

  group('the library: what the site archives or deletes', () {
    Map<String, Object?> listing(
      String sha, {
      bool scenario = true,
      bool preset = true,
    }) => {
      'sync_version': 1,
      'scenarios': [
        if (scenario)
          {
            'scenario_id': 'org.club.vectors',
            'revision': 1,
            'version': '1.0.0',
            'name': 'Vectors',
            'sha256': sha,
          },
      ],
      'presets': [
        if (preset)
          {
            'preset_id': '9e000000-0000-4000-8000-000000000001',
            'name': 'Domingo curto',
            'mode_id': domination,
            'params': <String, Object?>{},
          },
      ],
    };

    final sha = sha256.convert(utf8.encode(manifest)).toString();
    void serve({bool scenario = true, bool preset = true}) {
      site.gets['/api/v1/sync/presets'] = listing(
        sha,
        scenario: scenario,
        preset: preset,
      );
      site.gets['/api/v1/sync/scenarios/org.club.vectors'] = {
        'sync_version': 1,
        'scenario_id': 'org.club.vectors',
        'revision': 1,
        'sha256': sha,
        'manifest': manifest,
      };
    }

    test('both go on the next sync, and come back when restored', () async {
      serve();
      final c = client(library: true);
      engine.modes.savePreset('Do GM', domination, <String, Object?>{});
      expect(await c.runOnce(), isTrue, reason: c.lastError);
      expect(engine.modes.package('org.club.vectors'), isNotNull);
      serve(scenario: false, preset: false);
      expect(await c.runOnce(), isTrue, reason: c.lastError);
      expect(engine.modes.package('org.club.vectors'), isNull);
      expect(
        engine.store.getSetting('${scenarioManifestKey}org.club.vectors'),
        isNull,
      );
      expect(engine.modes.presets().map((p) => p['name']), ['Do GM']);
      final lib = c.status()['library']! as Map;
      expect((lib['scenarios_removed'], lib['presets_removed']), (1, 1));
      serve();
      expect(await c.runOnce(), isTrue, reason: c.lastError);
      expect(engine.modes.package('org.club.vectors'), isNotNull);
    });

    test(
      'a game that is not ended, or a scheduled game, keeps its scenario',
      () async {
        serve();
        final c = client(library: true);
        expect(await c.runOnce(), isTrue, reason: c.lastError);
        final gid =
            engine.createGame({
                  'name': 'Vectors',
                  'mode_id': 'org.club.vectors+org.atalaia.objectives',
                  'teams': ['red', 'blue'],
                })['id']!
                as int;
        serve(scenario: false);
        expect(await c.runOnce(), isTrue, reason: c.lastError);
        expect(engine.modes.package('org.club.vectors'), isNotNull);
        engine.endGame(gid);
        expect(await c.runOnce(), isTrue, reason: c.lastError);
        expect(engine.modes.package('org.club.vectors'), isNull);
      },
    );

    test('a scheduled game that names the scenario keeps it', () async {
      serve();
      final c = client(library: true);
      expect(await c.runOnce(), isTrue, reason: c.lastError);
      site.gets['/api/v1/sync/schedule'] = {
        'sync_version': 1,
        'games': [
          {
            'scheduled_game_id': scheduledId,
            'title': 'Domingo',
            'starts_at': t0 + 3600,
            'ends_at': t0 + 3600 + 7200,
            'status': 'published',
            'teams': ['red', 'blue'],
            'federation': 'off',
            'predeclare_replicas': false,
            'registered': 0,
            'mode_id': 'org.club.vectors+org.atalaia.objectives',
          },
        ],
      };
      site.gets['/api/v1/sync/claims'] = {
        'sync_version': 1,
        'claims': <Object?>[],
      };
      serve(scenario: false);
      expect(await c.runOnce(), isTrue, reason: c.lastError);
      expect(engine.modes.package('org.club.vectors'), isNotNull);
      site.gets['/api/v1/sync/schedule'] = {
        'sync_version': 1,
        'games': <Object?>[],
      };
      expect(await c.runOnce(), isTrue, reason: c.lastError);
      expect(engine.modes.package('org.club.vectors'), isNull);
    });

    test('a scenario the GM replaced is not removed', () async {
      serve();
      final c = client(library: true);
      expect(await c.runOnce(), isTrue, reason: c.lastError);
      engine.scenarios!.install(
        manifest.replaceFirst('"version": "1"', '"version": "7"'),
      );
      serve(scenario: false);
      expect(await c.runOnce(), isTrue, reason: c.lastError);
      expect(engine.modes.package('org.club.vectors'), isNotNull);
      expect((c.status()['library']! as Map)['from_site'], {
        'scenarios': <String>[],
        'refused': <String>[],
        'presets': ['Domingo curto'],
      });
    });
  });

  test('nothing private is ever sent', () async {
    final gid = play(end: false);
    api.handle(
      'POST',
      Uri.parse('/api/v1/games/$gid/checkin/open'),
      authorization: 'Bearer g',
      body: '{}',
    );
    final r = api.handle(
      'POST',
      Uri.parse('/api/v1/checkin'),
      body: jsonEncode({
        'game_id': gid,
        'player_id': 'p-aaaaaaaaaaaa',
        'player_secret': base64Url
            .encode(List.filled(32, 1))
            .replaceAll('=', ''),
        'display_name': 'Falcão Secreto',
        'notice_version': 2,
      }),
    );
    expect(r.status, 201);
    engine.endGame(gid);
    await client().runOnce();
    final all = jsonEncode([for (final x in site.requests) x.$4]);
    expect(all, isNot(contains('Falcão Secreto')));
    expect(all, isNot(contains('player_secret')));
    expect(all, isNot(contains('game_key')));
    final keyHex = engine.store.gameKey(gid);
    expect(keyHex, isNull); // gone with the game
    for (final x in site.requests) {
      expect(x.$4?.keys ?? const <String>[], isNot(contains('positions')));
    }
  });
}
