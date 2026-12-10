// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

/// The exports of a game session (draft RFC "player profile, game session
/// and after-action", increment 8; decisions PRF-20, SHR-*): a **GPX 1.1**
/// file and a **CSV** file, written from the session file alone, as pure
/// functions (no widgets, no network, no clock: the share sheet is
/// lib/session/share_card.dart's `ShareButtons`). They are the only way a
/// track leaves the phone (RFC section 4), by the player's own button.
///
/// There is no track yet (increment 5): [writeGpx] and [writeCsv] take the
/// track as [TrackPoint]s, none today. With none, the GPX is a valid file
/// with its metadata and no `trk` (the session's events carry no position, so
/// there is no waypoint to write either), and its `metadata/desc` says so.
/// Increment 5 gives the points it kept; nothing in this file changes for it.
///
/// Both formats are pinned by protocol/vectors/session_export.json, written
/// by tools/session_export_vectors.py (a second writer in Python) and checked
/// byte for byte here (test/session/session_export_test.dart).
library;

import 'dart:convert';
import 'dart:typed_data';

import 'after_action.dart';
import 'session_model.dart';

/// One point of the phone's own track (increment 5 records them): a GPS fix
/// (with [lat] and [lon]) or, indoors, a beacon (with [beacon] and no
/// coordinates; not GPS, so GPX leaves it out and CSV keeps it).
final class TrackPoint {
  const TrackPoint({
    required this.atMs,
    this.lat,
    this.lon,
    this.ele,
    this.level,
    this.beacon,
    this.hr,
  });

  /// The phone's clock, milliseconds since the epoch.
  final int atMs;
  final double? lat;
  final double? lon;

  /// Metres above the WGS84 ellipsoid or sea level, as the phone gave it.
  final double? ele;

  /// The floor, when the field's plan has levels (0 when it has none).
  final int? level;
  final String? beacon;

  /// Heart rate in beats per minute. Only from a player's ticked health
  /// disclosure (RFC section 8, on hold): nothing fills it today and the
  /// share card never shows it.
  final int? hr;

  /// Whether this is a GPS fix GPX can carry.
  bool get isGps =>
      lat != null &&
      lon != null &&
      lat!.isFinite &&
      lon!.isFinite &&
      lat! >= -90 &&
      lat! <= 90 &&
      lon! >= -180 &&
      lon! <= 180;
}

/// The CSV's columns, as RFC section 5 lists them.
const csvColumns = [
  'time_utc',
  'game_time_ms',
  'kind',
  'type',
  'team',
  'detail',
  'lat',
  'lon',
  'level',
  'beacon',
  'hr',
];

/// Keys of a recorded event's data that name a player or a replica (opaque
/// ids): left out of the CSV's `detail`, since the file is the player's to
/// give away and the event may be about someone else (SHR-6).
const csvHiddenDataKeys = {'player', 'owner', 'replica'};

/// `2026-12-10T15:00:00Z` (with milliseconds only when not zero).
String isoUtc(int ms) {
  final t = DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true);
  final iso = t.toIso8601String(); // 2026-12-10T15:00:00.000Z
  return iso.endsWith('.000Z') ? '${iso.substring(0, iso.length - 5)}Z' : iso;
}

/// The file's name stem: `atalaia-<date>-<game>`, the date of the session's
/// start on the phone's clock ([offset] from UTC, the phone's own when null)
/// and the game's name as lower-case letters, digits and hyphens (accents
/// folded; a name with none of them, such as Chinese, becomes `game`), at
/// most 30 characters. Nothing else: no player, call sign or field id.
String exportStem(GameSession session, {Duration? offset}) {
  final start = DateTime.fromMillisecondsSinceEpoch(
    session.startedAtMs,
    isUtc: true,
  );
  final local = start.add(
    offset ??
        DateTime.fromMillisecondsSinceEpoch(session.startedAtMs).timeZoneOffset,
  );
  String two(int v) => v.toString().padLeft(2, '0');
  final date = '${local.year}${two(local.month)}${two(local.day)}';
  return 'atalaia-$date-${_slug(session.gameName)}';
}

const _fold = {
  'à': 'a', 'á': 'a', 'â': 'a', 'ã': 'a', 'ä': 'a', 'å': 'a', 'ç': 'c', //
  'è': 'e', 'é': 'e', 'ê': 'e', 'ë': 'e', 'ì': 'i', 'í': 'i', 'î': 'i',
  'ï': 'i', 'ñ': 'n', 'ò': 'o', 'ó': 'o', 'ô': 'o', 'õ': 'o', 'ö': 'o',
  'ù': 'u', 'ú': 'u', 'û': 'u', 'ü': 'u', 'ý': 'y', 'ÿ': 'y', 'ß': 'ss',
};

String _slug(String name) {
  final b = StringBuffer();
  for (final r in name.toLowerCase().runes) {
    final c = String.fromCharCode(r);
    b.write(_fold[c] ?? c);
  }
  var s = b.toString().replaceAll(RegExp('[^a-z0-9]+'), '-');
  s = s.replaceAll(RegExp(r'^-+|-+$'), '');
  if (s.length > 30) s = s.substring(0, 30).replaceAll(RegExp(r'-+$'), '');
  return s.isEmpty ? 'game' : s;
}

String exportFileName(
  GameSession session,
  String extension, {
  Duration? offset,
}) => '${exportStem(session, offset: offset)}.$extension';

// ---------------------------------------------------------------- GPX

/// A decimal for GPX: fixed notation, seven places (about a centimetre),
/// trailing zeros dropped, never an exponent and never `-0`.
String gpxNumber(double v, {int places = 7}) {
  var t = v.toStringAsFixed(places);
  if (t.contains('.')) {
    t = t.replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '');
  }
  return t == '-0' ? '0' : t;
}

String _xml(String s) {
  final b = StringBuffer();
  for (final r in s.runes) {
    // XML 1.0's allowed characters; the rest are dropped.
    if (r == 0x9 ||
        r == 0xA ||
        r == 0xD ||
        (r >= 0x20 && r <= 0xD7FF) ||
        (r >= 0xE000 && r <= 0xFFFD && r != 0xFFFE) ||
        (r >= 0x10000 && r <= 0x10FFFF)) {
      b.write(switch (r) {
        0x26 => '&amp;',
        0x3C => '&lt;',
        0x3E => '&gt;',
        0x22 => '&quot;',
        0x27 => '&apos;',
        _ => String.fromCharCode(r),
      });
    }
  }
  return b.toString();
}

/// The GPX 1.1 file of a session, as UTF-8 bytes.
///
/// `metadata` has the game's name, a description (what the file holds and
/// what it leaves out) and the session's start. The GPS [track] makes one
/// `trk` per level, in the order the levels first appear, each a `trkseg`
/// of `trkpt`s with their time (and elevation); a point's heart rate, if
/// given, is in the open Garmin `TrackPointExtension` v2 `hr`. Beacon points
/// are not GPS and are left out (the description says so); so are points with
/// no valid coordinates. No player id, call sign or field id is written.
Uint8List writeGpx(GameSession session, {List<TrackPoint> track = const []}) =>
    Uint8List.fromList(utf8.encode(gpxText(session, track: track)));

String gpxText(GameSession session, {List<TrackPoint> track = const []}) {
  final gps = [
    for (final p in track)
      if (p.isGps) p,
  ]..sort((a, b) => a.atMs.compareTo(b.atMs));
  final beacons = track.any((p) => !p.isGps && p.beacon != null);
  final levels = <int>[];
  for (final p in gps) {
    final l = p.level ?? 0;
    if (!levels.contains(l)) levels.add(l);
  }
  final name = session.gameName.isEmpty ? 'Atalaia game' : session.gameName;
  final desc = StringBuffer('Atalaia game');
  final mode = session.modeId;
  if (mode != null) desc.write(', mode ${modeFallback(mode)}');
  desc.write('. ');
  desc.write(
    gps.isEmpty
        ? 'No track was recorded for this session.'
        : 'Track recorded on the player\'s phone.',
  );
  if (beacons) {
    desc.write(' Indoor beacon points are not GPS and are left out.');
  }
  final o = StringBuffer()
    ..writeln('<?xml version="1.0" encoding="UTF-8"?>')
    ..writeln(
      '<gpx version="1.1" creator="Atalaia" '
      'xmlns="http://www.topografix.com/GPX/1/1" '
      'xmlns:gpxtpx="http://www.garmin.com/xmlschemas/TrackPointExtension/v2" '
      'xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" '
      'xsi:schemaLocation="http://www.topografix.com/GPX/1/1 '
      'http://www.topografix.com/GPX/1/1/gpx.xsd">',
    )
    ..writeln('  <metadata>')
    ..writeln('    <name>${_xml(name)}</name>')
    ..writeln('    <desc>${_xml(desc.toString())}</desc>')
    ..writeln('    <time>${isoUtc(session.startedAtMs)}</time>')
    ..writeln('  </metadata>');
  for (final l in levels) {
    o
      ..writeln('  <trk>')
      ..writeln('    <name>${_xml(name)} (level $l)</name>')
      ..writeln('    <trkseg>');
    for (final p in gps) {
      if ((p.level ?? 0) != l) continue;
      o.write(
        '      <trkpt lat="${gpxNumber(p.lat!)}" lon="${gpxNumber(p.lon! == 180 ? -180 : p.lon!)}">',
      );
      if (p.ele != null && p.ele!.isFinite) {
        o.write('<ele>${gpxNumber(p.ele!, places: 2)}</ele>');
      }
      o.write('<time>${isoUtc(p.atMs)}</time>');
      if (p.hr != null) {
        o.write(
          '<extensions><gpxtpx:TrackPointExtension>'
          '<gpxtpx:hr>${p.hr}</gpxtpx:hr>'
          '</gpxtpx:TrackPointExtension></extensions>',
        );
      }
      o.writeln('</trkpt>');
    }
    o
      ..writeln('    </trkseg>')
      ..writeln('  </trk>');
  }
  o.writeln('</gpx>');
  return o.toString();
}

// ---------------------------------------------------------------- CSV

/// One CSV field: quoted when it holds a comma, a quote, a line break or an
/// edge space (RFC 4180), and, if it is text a spreadsheet would run as a
/// formula (it starts with `=`, `+`, `-`, `@`, a tab or a carriage return),
/// with a leading apostrophe. [text] false for numbers, which may start with
/// a minus.
String csvField(String v, {bool text = true}) {
  var s = v;
  if (text && s.isNotEmpty && '=+-@\t\r'.contains(s[0])) s = "'$s";
  if (s.contains(RegExp('[",\r\n]')) || s != s.trim()) {
    s = '"${s.replaceAll('"', '""')}"';
  }
  return s;
}

String _detail(SessionEntry e) {
  if (e.isSelf) return e.note ?? '';
  final keys = e.data.keys.where((k) => !csvHiddenDataKeys.contains(k)).toList()
    ..sort();
  final parts = [
    for (final k in keys)
      '$k=${switch (e.data[k]) {
        final String s => s,
        final num n => '$n',
        final bool b => '$b',
        null => '',
        final Object o => jsonEncode(o),
      }}',
  ];
  var s = parts.join('; ');
  if (s.length > 500) s = s.substring(0, 500);
  return s;
}

/// The CSV file of a session, as UTF-8 bytes (no byte order mark): a header
/// row and one row per timeline entry, oldest first on the after-action's
/// axis ([mergeTimeline]), with the track's points (`kind` `position`) among
/// them. Lines end with CRLF. A self-reported entry's `kind` is `self`, so it
/// is never taken for a recorded one; its `detail` is the player's note.
Uint8List writeCsv(GameSession session, {List<TrackPoint> track = const []}) =>
    Uint8List.fromList(utf8.encode(csvText(session, track: track)));

String csvText(GameSession session, {List<TrackPoint> track = const []}) {
  final rows = <(int, int, List<String>)>[];
  var order = 0;
  for (final item in mergeTimeline(session)) {
    final e = item.entry;
    if (e == null) continue;
    rows.add((
      item.axisMs,
      order++,
      [
        isoUtc(item.axisMs),
        '${e.gameMs ?? ''}',
        e.isSelf ? 'self' : 'recorded',
        csvField(e.type),
        csvField(e.team ?? ''),
        csvField(_detail(e)),
        '',
        '',
        '',
        '',
        '',
      ],
    ));
  }
  for (final p in track) {
    if (!p.isGps && p.beacon == null) continue; // a bad fix is no row
    rows.add((
      p.atMs,
      order++,
      [
        isoUtc(p.atMs),
        '',
        'position',
        p.isGps ? 'gps' : 'beacon',
        '',
        '',
        p.isGps ? gpxNumber(p.lat!) : '',
        p.isGps ? gpxNumber(p.lon!) : '',
        '${p.level ?? ''}',
        csvField(p.beacon ?? ''),
        '${p.hr ?? ''}',
      ],
    ));
  }
  rows.sort((a, b) {
    final c = a.$1.compareTo(b.$1);
    return c != 0 ? c : a.$2.compareTo(b.$2);
  });
  final o = StringBuffer('${csvColumns.join(',')}\r\n');
  for (final r in rows) {
    o.write('${r.$3.join(',')}\r\n');
  }
  return o.toString();
}
