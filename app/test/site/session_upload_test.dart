// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

// Uploading a game session to the player's account (lib/site/session_upload.dart,
// RFC 0000 increment 10): the bodies against the shared vectors
// (protocol/vectors/session_upload.json), the queue that works offline and
// retries with a back-off, a sign-in that ended, refusals that will not
// change, the automatic upload (off by default, never the track) and the
// track's own action.

import 'dart:convert';

import 'package:atalaia_app/session/session_model.dart';
import 'package:atalaia_app/session/session_recorder.dart';
import 'package:atalaia_app/session/session_store.dart';
import 'package:atalaia_app/site/session_upload.dart';
import 'package:atalaia_app/site/site_client.dart';
import 'package:atalaia_app/storage/app_store.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_site.dart';
import '../support/session_fixtures.dart';
import '../support/vectors.dart';

final origin = Uri.parse('https://campo.example.pt');
const id = '11111111-1111-4111-8111-111111111111';

/// A finished session with a track of two GPS points and a beacon one.
GameSession finished({bool track = true, String sid = id}) {
  final at = t0.millisecondsSinceEpoch;
  return GameSession(
    id: sid,
    startedAtMs: at,
    endedAtMs: at + 1385000,
    fieldId: 'f1',
    gameId: 7,
    gameName: 'Domingo',
    modeId: 'org.atalaia.domination',
    team: 'red',
    totals: {'red': 120, 'blue': 90},
    trackOn: track,
    entries: [
      SessionEntry(
        kind: EntryKind.recorded,
        type: 'medic.heal',
        atMs: at + 600000,
        gameMs: 600000,
        team: 'red',
        data: const {'player': 'p1'},
      ),
      SessionEntry(
        kind: EntryKind.self,
        type: 'hit',
        atMs: at + 700000,
        gameMs: 700000,
      ),
    ],
    track: track
        ? [
            TrackPoint(tMs: at + 5000, lat: 38.7, lon: -9.1, accuracyM: 4),
            TrackPoint(tMs: at + 10000, lat: 38.7001, lon: -9.1001),
            TrackPoint(tMs: at + 15000, beaconId: '1:2', room: 'Sala 3'),
          ]
        : null,
  );
}

/// Counts what reaches the site, answering from [site].
class CountingHttp implements SiteHttp {
  CountingHttp(this.site);
  final FakeSite site;
  var sent = 0;
  final paths = <String>[];

  @override
  Future<SiteResponse> send(
    String method,
    String path, {
    Object? body,
    String? bearer,
    String? refreshToken,
  }) {
    sent++;
    paths.add('$method $path');
    return site
        .http(origin)
        .send(
          method,
          path,
          body: body,
          bearer: bearer,
          refreshToken: refreshToken,
        );
  }
}

class Rig {
  Rig._(this.site, this.store, this.clock, this.http);
  final FakeSite site;
  final MemoryAppStore store;
  final Clock clock;
  final CountingHttp http;
  late SessionStore sessions;
  late SiteSessions sites;
  late SessionUploads uploads;

  static Future<Rig> make({bool login = true}) async {
    final site = FakeSite();
    final store = MemoryAppStore(AppSettings());
    final r = Rig._(site, store, Clock(), CountingHttp(site));
    r.build();
    if (login) await r.sites.of(origin).login(site.username, site.password);
    r.http
      ..sent = 0
      ..paths.clear();
    return r;
  }

  /// A new app over the same storage (a restart).
  void build() {
    sessions = SessionStore(store, now: clock.call);
    sites = SiteSessions(store, (_) => http);
    uploads = SessionUploads(
      store,
      sessions,
      sites,
      now: clock.call,
      retryTimer: false,
    );
  }

  Future<void> keep(GameSession s) => sessions.save(s);
  Future<void> autoOn() async {
    final settings = await store.loadSettings();
    settings.autoUploadSessions = true;
    await store.saveSettings(settings);
  }

  int get sessionPosts =>
      http.paths.where((p) => p == 'POST /me/sessions').length;
  int get trackPuts => http.paths.where((p) => p.startsWith('PUT ')).length;
}

void main() {
  group('the bodies (session_upload.json)', () {
    final v = loadVectors('session_upload.json');
    for (final c in cases(v, 'cases')) {
      test('${c['name']}', () {
        final s = GameSession.fromJson(c['session'])!;
        expect(jsonDecode(jsonEncode(buildSessionBody(s))), c['upload']);
        final track = buildTrackBody(s);
        expect(
          track == null ? null : jsonDecode(jsonEncode(track)),
          c['track'],
        );
      });
    }

    test('a session body never carries a track, a heart rate or an id of '
        'the phone\'s field identity', () {
      for (final c in cases(v, 'cases')) {
        final text = jsonEncode(
          buildSessionBody(GameSession.fromJson(c['session'])!),
        );
        for (final bad in [
          '"track"',
          '"points"',
          '"lat"',
          '"lon"',
          '"hr"',
          'player_id": "p',
        ]) {
          expect(text.contains(bad), isFalse, reason: '${c['name']}: $bad');
        }
      }
    });
  });

  test('a long track is thinned to fit the site\'s 2 MiB', () {
    final at = t0.millisecondsSinceEpoch;
    final s = GameSession(
      id: id,
      startedAtMs: at,
      track: [
        for (var i = 0; i < 20000; i++)
          TrackPoint(
            tMs: at + i * 5000,
            lat: 38.7 + i * 1e-6,
            lon: -9.1 - i * 1e-6,
            accuracyM: 3.25,
            altitudeM: 30.125,
            level: 0,
            beaconId: '12345:67890',
            room: 'A room with a rather long name indeed',
          ),
      ],
    );
    final body = buildTrackBody(s)!;
    final points = body['points']! as List;
    expect(points.length, lessThan(20000));
    expect(points.length, greaterThan(1000));
    expect(
      utf8.encode(jsonEncode(body)).length,
      lessThan(uploadTrackBodyLimit),
    );
  });

  test(
    'the back-off: 1, 2, 4 minutes, at most an hour, never under a minute',
    () {
      expect(
        [for (var n = 1; n <= 9; n++) nextDelay(n).inMinutes],
        [1, 2, 4, 8, 16, 32, 60, 60, 60],
      );
      expect(nextDelay(0), const Duration(minutes: 1));
    },
  );

  group('the queue', () {
    test('a session goes to the account, without its track', () async {
      final r = await Rig.make();
      await r.keep(finished());
      expect(await r.uploads.enqueueSession(id), EnqueueResult.queued);
      expect(r.sessionPosts, 1);
      expect(r.trackPuts, 0);
      final st = r.uploads.stateOf(id);
      expect(st.session, UploadPhase.uploaded);
      expect(st.track, UploadPhase.none);
      expect(st.uploadedAtMs, t0.millisecondsSinceEpoch);
      expect(st.matched, isFalse);
      expect(r.site.uploadedTracks, isEmpty);
      final body = r.site.bodies['POST /me/sessions']! as Map;
      expect(body['local_id'], id);
      expect((body['entries']! as List).length, 2);
      expect(jsonEncode(body).contains('"lat"'), isFalse);
      expect(await r.store.loadList('session_upload_queue'), isEmpty);
    });

    test('offline: it waits, is tried again with a back-off, and goes when '
        'the site answers', () async {
      final r = await Rig.make();
      await r.keep(finished());
      r.site.offline = true;
      await r.uploads.enqueueSession(id);
      expect(r.uploads.stateOf(id).session, UploadPhase.waiting);
      expect(r.http.sent, 1);
      expect(await r.store.loadList('session_upload_queue'), hasLength(1));
      // the retry is not before a minute
      r.clock.advance(const Duration(seconds: 59));
      await r.uploads.flush();
      expect(r.http.sent, 1);
      r.clock.advance(const Duration(seconds: 2));
      await r.uploads.flush();
      expect(r.http.sent, 2); // failed again: the next is in two minutes
      r.clock.advance(const Duration(seconds: 90));
      await r.uploads.flush();
      expect(r.http.sent, 2);
      r.clock.advance(const Duration(seconds: 40));
      r.site.offline = false;
      await r.uploads.flush();
      expect(r.uploads.stateOf(id).session, UploadPhase.uploaded);
      expect(r.sessionPosts, 3); // two that failed, then the one that went
      expect(await r.store.loadList('session_upload_queue'), isEmpty);
    });

    test('"try now" goes at once; the queue survives a restart', () async {
      final r = await Rig.make();
      await r.keep(finished());
      r.site.offline = true;
      await r.uploads.enqueueSession(id);
      r.build(); // the app was closed and opened again
      expect(r.uploads.stateOf(id).session, UploadPhase.none);
      await r.uploads.load();
      expect(r.uploads.stateOf(id).session, UploadPhase.waiting);
      r.site.offline = false;
      await r.uploads.flush(force: true);
      expect(r.uploads.stateOf(id).session, UploadPhase.uploaded);
    });

    test(
      'a server error is retried, a refusal that will not change is not',
      () async {
        final r = await Rig.make();
        await r.keep(finished());
        r.site.refusals['POST /me/sessions'] = (503, 'busy');
        await r.uploads.enqueueSession(id);
        expect(r.uploads.stateOf(id).session, UploadPhase.waiting);
        r.site.refusals['POST /me/sessions'] = (422, 'session_too_old');
        await r.uploads.flush(force: true);
        final st = r.uploads.stateOf(id);
        expect((st.session, st.error), (UploadPhase.failed, 'session_too_old'));
        expect(await r.store.loadList('session_upload_queue'), isEmpty);
        final posts = r.sessionPosts;
        await r.uploads.flush(force: true);
        expect(r.sessionPosts, posts); // nothing is tried again by itself
        // and the player can press the button again
        await r.uploads.enqueueSession(id);
        expect(r.uploads.stateOf(id).session, UploadPhase.uploaded);
      },
    );

    test(
      'a sign-in that ended holds the upload until the player signs in',
      () async {
        final r = await Rig.make();
        await r.keep(finished());
        r.site.offline = true;
        await r.uploads.enqueueSession(id);
        r.site.offline = false;
        await r.sites.accounts.forgetToken('$origin');
        r.build();
        await r.uploads.load();
        await r.uploads.flush(force: true);
        final st = r.uploads.stateOf(id);
        expect((st.session, st.needsLogin), (UploadPhase.waiting, true));
        expect(
          r.sessionPosts,
          1,
        ); // only the attempt that found the site offline
        await r.sites.of(origin).login(r.site.username, r.site.password);
        await r.uploads.resume();
        expect(r.uploads.stateOf(id).session, UploadPhase.uploaded);
        expect(r.uploads.stateOf(id).needsLogin, isFalse);
      },
    );

    test('with no account there is nothing to queue', () async {
      final r = await Rig.make(login: false);
      await r.keep(finished());
      expect(await r.uploads.enqueueSession(id), EnqueueResult.noAccount);
      expect(await r.store.loadList('session_upload_queue'), isEmpty);
      expect(r.http.sent, 0);
    });

    test('a session deleted from the phone meanwhile is dropped', () async {
      final r = await Rig.make();
      await r.keep(finished());
      r.site.offline = true;
      await r.uploads.enqueueSession(id);
      await r.sessions.delete(id);
      r.site.offline = false;
      await r.uploads.flush(force: true);
      expect(await r.store.loadList('session_upload_queue'), isEmpty);
      expect(r.sessionPosts, 1); // only the first, failed attempt
    });

    test('the site matching its own copy of the game is shown', () async {
      final r = await Rig.make();
      r.site.sessionMatched = true;
      await r.keep(finished());
      await r.uploads.enqueueSession(id);
      expect(r.uploads.stateOf(id).matched, isTrue);
    });
  });

  group('the track has its own action', () {
    test('only after the session, only when asked', () async {
      final r = await Rig.make();
      await r.keep(finished());
      expect(await r.uploads.enqueueTrack(id), EnqueueResult.noSession);
      expect(r.trackPuts, 0);
      await r.uploads.enqueueSession(id);
      expect(r.trackPuts, 0); // the session alone does not send it
      expect(await r.uploads.enqueueTrack(id), EnqueueResult.queued);
      expect(r.trackPuts, 1);
      expect(r.uploads.stateOf(id).track, UploadPhase.uploaded);
      final srv = r.site.uploadedSessions.values.single['id']! as String;
      final points = (r.site.uploadedTracks[srv]!['points']! as List);
      expect(points, hasLength(3));
      expect(points.any((p) => (p as Map).containsKey('hr')), isFalse);
    });

    test('offline it waits and goes on its own turn; a track needs its '
        'session first', () async {
      final r = await Rig.make();
      await r.keep(finished());
      await r.uploads.enqueueSession(id);
      r.site.offline = true;
      await r.uploads.enqueueTrack(id);
      expect(r.uploads.stateOf(id).track, UploadPhase.waiting);
      r.site.offline = false;
      await r.uploads.flush(force: true);
      expect(r.uploads.stateOf(id).track, UploadPhase.uploaded);
    });

    test('a session the account no longer has: the track says so and '
        'the session can be sent again', () async {
      final r = await Rig.make();
      await r.keep(finished());
      await r.uploads.enqueueSession(id);
      r.site.uploadedSessions.clear(); // deleted from the account elsewhere
      await r.uploads.enqueueTrack(id);
      final st = r.uploads.stateOf(id);
      expect(
        (st.track, st.trackError),
        (UploadPhase.failed, 'session_not_found'),
      );
      expect(st.session, UploadPhase.none);
      await r.uploads.enqueueSession(id);
      await r.uploads.enqueueTrack(id);
      expect(r.uploads.stateOf(id).track, UploadPhase.uploaded);
    });

    test('a session with no usable point has no track to upload', () async {
      final r = await Rig.make();
      await r.keep(finished(track: false));
      await r.uploads.enqueueSession(id);
      expect(await r.uploads.enqueueTrack(id), EnqueueResult.noSession);
      expect(r.trackPuts, 0);
    });

    test(
      'remove the track, then remove the session from the account',
      () async {
        final r = await Rig.make();
        await r.keep(finished());
        await r.uploads.enqueueSession(id);
        await r.uploads.enqueueTrack(id);
        await r.uploads.removeTrack(id);
        expect(r.site.uploadedTracks, isEmpty);
        expect(r.uploads.stateOf(id).track, UploadPhase.none);
        expect(r.uploads.stateOf(id).session, UploadPhase.uploaded);
        await r.uploads.removeFromAccount(id);
        expect(r.site.uploadedSessions, isEmpty);
        expect(r.uploads.stateOf(id).session, UploadPhase.none);
        // the phone's own copy, with its track, is untouched
        expect((await r.sessions.open(id))!.hasTrack, isTrue);
      },
    );

    test('removing while offline changes nothing and says so', () async {
      final r = await Rig.make();
      await r.keep(finished());
      await r.uploads.enqueueSession(id);
      r.site.offline = true;
      await expectLater(
        r.uploads.removeFromAccount(id),
        throwsA(isA<SiteException>()),
      );
      expect(r.uploads.stateOf(id).session, UploadPhase.uploaded);
    });
  });

  group('the automatic upload', () {
    test('is off by default and sends nothing', () async {
      expect(AppSettings().autoUploadSessions, isFalse);
      expect(AppSettings.fromJson(const {}).autoUploadSessions, isFalse);
      final r = await Rig.make();
      await r.keep(finished());
      await r.uploads.autoEnqueue(finished());
      expect(r.http.sent, 0);
      expect(r.uploads.stateOf(id).session, UploadPhase.none);
    });

    test('when on it sends the session and never the track', () async {
      final r = await Rig.make();
      await r.autoOn();
      final s = finished();
      expect(s.hasTrack, isTrue);
      await r.keep(s);
      await r.uploads.autoEnqueue(s);
      expect(r.uploads.stateOf(id).session, UploadPhase.uploaded);
      // not a single request touched a track, and nothing in a body has a point
      expect(r.http.paths.where((p) => p.contains('track')), isEmpty);
      expect(r.http.paths.where((p) => p.startsWith('PUT')), isEmpty);
      expect(r.site.uploadedTracks, isEmpty);
      for (final body in r.site.bodies.values) {
        final text = jsonEncode(body);
        for (final bad in [
          '"lat"',
          '"lon"',
          '"points"',
          '"track"',
          '"beacon"',
        ]) {
          expect(text.contains(bad), isFalse, reason: bad);
        }
      }
      // later, whatever happens, the track still goes only by its own action
      await r.uploads.flush(force: true);
      await r.uploads.resume();
      expect(r.trackPuts, 0);
    });

    test('an unfinished session, or one already on the account, is not '
        'queued', () async {
      final r = await Rig.make();
      await r.autoOn();
      final open = GameSession(id: id, startedAtMs: 1, gameName: 'x');
      await r.keep(open);
      await r.uploads.autoEnqueue(open);
      expect(r.http.sent, 0);
      final s = finished();
      await r.keep(s);
      await r.uploads.autoEnqueue(s);
      await r.uploads.autoEnqueue(s);
      expect(r.sessionPosts, 1);
    });

    test(
      'the recorder tells the app when a game ends, after saving it',
      () async {
        final clock = Clock();
        final store = MemoryAppStore(AppSettings());
        final sessions = SessionStore(store, now: clock.call);
        final ended = <GameSession>[];
        final rec = SessionRecorder(
          sessions,
          now: clock.call,
          newId: () => id,
          onEnded: (s) => ended.add(s),
        );
        addTearDown(rec.dispose);
        await rec.startManual(name: 'Quintal');
        rec.addSelf('hit');
        expect(ended, isEmpty);
        rec.end();
        await rec.flush();
        expect(ended.single.id, id);
        expect((await sessions.open(id))!.ended, isTrue); // saved before
      },
    );
  });
}
