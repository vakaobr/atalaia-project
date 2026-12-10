// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

// The GPX and CSV exports of a game session (draft RFC "player profile, game
// session and after-action", increment 8; PRF-20, SHR-*): byte for byte the
// shared vectors (protocol/vectors/session_export.json, written by
// tools/session_export_vectors.py, a second writer in Python), the GPX
// 1.1's structure, file names, CSV escaping and what the files never hold.

import 'dart:convert';
import 'dart:io';

import 'package:atalaia_app/session/session_export.dart';
import 'package:atalaia_app/session/session_model.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/gpx_check.dart';

final _vectors =
    jsonDecode(
          File('../protocol/vectors/session_export.json').readAsStringSync(),
        )
        as Map<String, Object?>;

List<TrackPoint> _track(Object? json) => [
  for (final p in (json! as List).cast<Map<String, Object?>>())
    TrackPoint(
      atMs: p['at']! as int,
      lat: (p['lat'] as num?)?.toDouble(),
      lon: (p['lon'] as num?)?.toDouble(),
      ele: (p['ele'] as num?)?.toDouble(),
      level: p['level'] as int?,
      beacon: p['beacon'] as String?,
      hr: p['hr'] as int?,
    ),
];

GameSession _session({String name = 'Domingo', int at = 0}) => GameSession(
  id: '11111111-1111-4111-8111-111111111111',
  startedAtMs: at,
  gameName: name,
  manual: true,
);

void main() {
  checkerTests();
  final cases = (_vectors['cases']! as List).cast<Map<String, Object?>>();

  group('the shared vectors', () {
    test('the CSV header is the RFC\'s columns', () {
      expect(csvColumns, (_vectors['csv_columns']! as List).cast<String>());
      expect(csvColumns.join(','), startsWith('time_utc,game_time_ms,kind,'));
    });

    for (final c in cases) {
      test(c['name']! as String, () {
        final session = GameSession.fromJson(c['session'])!;
        final track = _track(c['track']);
        final offset = Duration(minutes: c['offset_minutes']! as int);
        expect(exportStem(session, offset: offset), c['stem']);
        final gpx = utf8.decode(writeGpx(session, track: track));
        expect(gpx, c['gpx']);
        expect(utf8.decode(writeCsv(session, track: track)), c['csv']);
        checkGpx11(gpx); // and the structure, by hand
      });
    }
  });

  group('GPX 1.1', () {
    test('no track: valid, with its metadata and no trk or waypoint', () {
      final gpx = utf8.decode(writeGpx(_session(at: 1796914800000)));
      checkGpx11(gpx);
      expect(gpx, contains('<name>Domingo</name>'));
      expect(gpx, contains('No track was recorded for this session.'));
      expect(gpx, contains('<time>2026-12-10T15:00:00Z</time>'));
      expect(gpx, isNot(contains('<trk>')));
      expect(gpx, isNot(contains('<wpt')));
    });

    test('a track: one trk per level, beacons and bad fixes left out', () {
      final gpx = gpxText(
        _session(),
        track: const [
          TrackPoint(atMs: 1000, lat: 38.5, lon: -9.5, level: 0),
          TrackPoint(atMs: 2000, beacon: 'stairs', level: 1),
          TrackPoint(atMs: 3000, lat: 38.6, lon: -9.4, level: 2, hr: 120),
          TrackPoint(atMs: 4000, lat: double.nan, lon: 0),
          TrackPoint(atMs: 5000, lat: 38.7, lon: -9.3, level: 0),
        ],
      );
      checkGpx11(gpx);
      expect(RegExp('<trk>').allMatches(gpx), hasLength(2));
      expect(RegExp('<trkpt ').allMatches(gpx), hasLength(3));
      expect(gpx, contains('Indoor beacon points are not GPS'));
      expect(gpx, contains('<gpxtpx:hr>120</gpxtpx:hr>'));
      expect(gpx, isNot(contains('stairs')));
    });

    test('markup in the name is escaped, control characters dropped', () {
      final gpx = gpxText(_session(name: 'A <b> & "c"\u0001\u0008'));
      checkGpx11(gpx);
      expect(gpx, contains('<name>A &lt;b&gt; &amp; &quot;c&quot;</name>'));
    });

    test('numbers never use an exponent and never write -0', () {
      expect(gpxNumber(1e-9), '0');
      expect(gpxNumber(-1e-9), '0');
      expect(gpxNumber(38.7), '38.7');
      expect(gpxNumber(-9.0), '-9');
      expect(gpxNumber(123456.789, places: 2), '123456.79');
    });

    test('the file holds no id of the player, the field or the session', () {
      final s = GameSession(
        id: 'aaaaaaaa-1111-4111-8111-bbbbbbbbbbbb',
        startedAtMs: 0,
        fieldId: 'field-secret',
        gameName: 'G',
        team: 'red',
        entries: [
          SessionEntry(
            kind: EntryKind.recorded,
            type: 'medic.heal',
            atMs: 1,
            data: const {'player': 'p-secret'},
          ),
        ],
      );
      for (final text in [gpxText(s), csvText(s)]) {
        expect(text, isNot(contains('field-secret')));
        expect(text, isNot(contains('aaaaaaaa')));
        expect(text, isNot(contains('p-secret')));
      }
    });
  });

  group('CSV', () {
    test('a header and one row per entry, CRLF, self-reported kept apart', () {
      final s = GameSession(
        id: '11111111-1111-4111-8111-111111111111',
        startedAtMs: 0,
        gameName: 'G',
        entries: [
          const SessionEntry(
            kind: EntryKind.self,
            type: 'note',
            atMs: 2000,
            gameMs: 2000,
            note: 'sore, "very"',
          ),
          const SessionEntry(
            kind: EntryKind.recorded,
            type: 'player.respawn',
            atMs: 1000,
            gameMs: 1000,
            team: 'red',
            data: {'lives_left': 2, 'player': 'p1'},
          ),
        ],
      );
      final lines = csvText(s).split('\r\n');
      expect(lines.first, csvColumns.join(','));
      expect(
        lines[1],
        '1970-01-01T00:00:01Z,1000,recorded,player.respawn,'
        'red,lives_left=2,,,,,',
      );
      expect(
        lines[2],
        '1970-01-01T00:00:02Z,2000,self,note,,"sore, ""very""",,,,,',
      );
      expect(lines.last, '');
      expect(csvText(s), isNot(contains('\n\n')));
    });

    test('text a spreadsheet would run as a formula gets an apostrophe', () {
      expect(csvField('=1+1'), "'=1+1");
      expect(csvField('@x'), "'@x");
      expect(csvField('-5'), "'-5");
      expect(csvField('-9.1', text: false), '-9.1');
      expect(csvField('plain'), 'plain');
      expect(csvField(' x'), '" x"');
    });

    test('a bad fix is no row; a beacon is a row with no coordinates', () {
      final csv = csvText(
        _session(),
        track: const [
          TrackPoint(atMs: 1000, lat: 95, lon: 0),
          TrackPoint(atMs: 2000, beacon: 'hall', level: 0),
        ],
      );
      expect(csv.split('\r\n'), hasLength(3)); // header, one row, ''
      expect(csv, contains('position,beacon,,,,,0,hall,'));
    });
  });

  group('file names', () {
    GameSession named(String n) => _session(name: n, at: 1796914800000);

    test('atalaia-<date>-<game>.<ext>, folded and cut', () {
      expect(
        exportFileName(
          named('Jogo Nº 3: À Noite!'),
          'gpx',
          offset: Duration.zero,
        ),
        'atalaia-20261210-jogo-n-3-a-noite.gpx',
      );
      expect(
        exportFileName(named('Größe'), 'csv', offset: Duration.zero),
        'atalaia-20261210-grosse.csv',
      );
      expect(
        exportStem(named('x' * 80), offset: Duration.zero),
        'atalaia-20261210-${'x' * 30}',
      );
    });

    test('a name with no Latin letters, or none, is "game"', () {
      expect(
        exportStem(named('週日遊戲'), offset: Duration.zero),
        endsWith('-game'),
      );
      expect(exportStem(named(''), offset: Duration.zero), endsWith('-game'));
    });

    test('the date is the phone\'s local date at the start', () {
      expect(
        exportStem(named('g'), offset: const Duration(hours: 10)),
        'atalaia-20261211-g',
      );
      expect(
        exportStem(named('g'), offset: const Duration(hours: -16)),
        'atalaia-20261209-g',
      );
    });
  });
}

void checkerTests() {
  group('the GPX structure check itself', () {
    const head =
        '<?xml version="1.0" encoding="UTF-8"?>\n'
        '<gpx version="1.1" creator="t" xmlns="http://www.topografix.com/GPX/1/1">';
    test('catches a bad latitude, a bad order and a bad time', () {
      checkGpx11('$head</gpx>\n');
      expect(
        () => checkGpx11(
          '$head<trk><trkseg><trkpt lat="95" lon="0"/></trkseg></trk></gpx>\n',
        ),
        throwsFormatException,
      );
      expect(
        () => checkGpx11(
          '$head<trk><trkseg><trkpt lat="1" lon="0"><time>x</time></trkpt>'
          '</trkseg></trk></gpx>\n',
        ),
        throwsFormatException,
      );
      expect(
        () => checkGpx11(
          '$head<trk><name>a</name><trkseg><trkpt lat="1" lon="0"/></trkseg>'
          '</trk><metadata/></gpx>\n',
        ),
        throwsFormatException,
      );
      expect(
        () => checkGpx11(
          '$head<trk><trkseg><trkpt lat="1" lon="180"/>'
          '</trkseg></trk></gpx>\n',
        ),
        throwsFormatException,
      );
    });
  });
}
