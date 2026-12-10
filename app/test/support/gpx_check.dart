// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

/// A small structural check of a GPX 1.1 file against the rules of
/// http://www.topografix.com/GPX/1/1/gpx.xsd for the elements the app writes:
/// well-formed XML (a tiny parser for what the writer emits), the root's
/// attributes, the order of every element's children as the schema's
/// sequences fix it, the ranges of latitude and longitude, and the formats
/// of times, elevations and the heart rate extension. The XSD itself is
/// Topografix's and is not vendored; tools/session_export_vectors.py
/// --validate runs the real schema through xmllint when it is at hand (done
/// when this was written: every vector validates).
library;

final class XmlNode {
  XmlNode(this.name, this.attrs);
  final String name;
  final Map<String, String> attrs;
  final children = <XmlNode>[];
  final text = StringBuffer();
}

const _ns = 'http://www.topografix.com/GPX/1/1';

XmlNode parseXml(String xml) {
  var i = 0;
  final stack = <XmlNode>[];
  XmlNode? root;
  String unescape(String s) => s
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&quot;', '"')
      .replaceAll('&apos;', "'")
      .replaceAll('&amp;', '&');
  if (!xml.startsWith('<?xml version="1.0" encoding="UTF-8"?>\n')) {
    throw const FormatException('no XML declaration');
  }
  i = xml.indexOf('?>') + 2;
  final tag = RegExp(
    r'<(/?)([A-Za-z_][\w:.-]*)((?:\s+[\w:.-]+="[^"<]*")*)\s*(/?)>',
  );
  final attr = RegExp(r'([\w:.-]+)="([^"<]*)"');
  while (i < xml.length) {
    final lt = xml.indexOf('<', i);
    final chunk = lt < 0 ? xml.substring(i) : xml.substring(i, lt);
    if (chunk.contains('>') ||
        (chunk.contains('&') &&
            !RegExp(r'&(lt|gt|quot|apos|amp);').hasMatch(chunk))) {
      throw FormatException('bad text: $chunk');
    }
    if (stack.isNotEmpty) stack.last.text.write(unescape(chunk));
    if (lt < 0) break;
    final m = tag.matchAsPrefix(xml, lt);
    if (m == null) throw FormatException('bad tag at $lt');
    i = m.end;
    if (m.group(1) == '/') {
      if (stack.isEmpty || stack.last.name != m.group(2)) {
        throw FormatException('mismatched </${m.group(2)}>');
      }
      stack.removeLast();
      continue;
    }
    final node = XmlNode(m.group(2)!, {
      for (final a in attr.allMatches(m.group(3)!))
        a.group(1)!: unescape(a.group(2)!),
    });
    if (stack.isEmpty) {
      if (root != null) throw const FormatException('two roots');
      root = node;
    } else {
      stack.last.children.add(node);
    }
    if (m.group(4) != '/') stack.add(node);
  }
  if (stack.isNotEmpty || root == null) throw const FormatException('unclosed');
  return root;
}

/// Throws a [FormatException] naming the first rule the file breaks.
void checkGpx11(String xml) {
  final root = parseXml(xml);
  void fail(String m) => throw FormatException(m);
  if (root.name != 'gpx') {
    fail('root is ${root.name}');
  }
  if (root.attrs['version'] != '1.1') fail('version');
  if ((root.attrs['creator'] ?? '').isEmpty) {
    fail('creator');
  }
  if (root.attrs['xmlns'] != _ns) fail('namespace');

  // Each element's allowed children, in the order the schema's sequence
  // gives them, with how many are allowed.
  const seq = <String, List<(String, int, int)>>{
    // (name, min, max); max -1 is unbounded
    'gpx': [
      ('metadata', 0, 1), ('wpt', 0, -1), ('rte', 0, -1), ('trk', 0, -1),
      ('extensions', 0, 1), //
    ],
    'metadata': [
      ('name', 0, 1), ('desc', 0, 1), ('author', 0, 1), ('copyright', 0, 1),
      ('link', 0, -1), ('time', 0, 1), ('keywords', 0, 1), ('bounds', 0, 1),
      ('extensions', 0, 1), //
    ],
    'trk': [
      ('name', 0, 1), ('cmt', 0, 1), ('desc', 0, 1), ('src', 0, 1),
      ('link', 0, -1), ('number', 0, 1), ('type', 0, 1), ('extensions', 0, 1),
      ('trkseg', 0, -1), //
    ],
    'trkseg': [('trkpt', 0, -1), ('extensions', 0, 1)],
    'trkpt': [
      ('ele', 0, 1), ('time', 0, 1), ('magvar', 0, 1), ('geoidheight', 0, 1),
      ('name', 0, 1), ('cmt', 0, 1), ('desc', 0, 1), ('src', 0, 1),
      ('link', 0, -1), ('sym', 0, 1), ('type', 0, 1), ('fix', 0, 1),
      ('sat', 0, 1), ('hdop', 0, 1), ('vdop', 0, 1), ('pdop', 0, 1),
      ('ageofdgpsdata', 0, 1), ('dgpsid', 0, 1), ('extensions', 0, 1), //
    ],
  };
  final dateTime = RegExp(
    r'^-?\d{4,}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(\.\d+)?(Z|[+-]\d{2}:\d{2})$',
  );
  final decimal = RegExp(r'^[+-]?(\d+(\.\d*)?|\.\d+)$');

  void walk(XmlNode n, String path) {
    final rule = seq[n.name];
    if (rule != null) {
      var at = 0;
      final counts = <String, int>{};
      for (final c in n.children) {
        final local = c.name;
        if (local.contains(':')) {
          fail('$path: foreign element $local');
        }
        final idx = rule.indexWhere((r) => r.$1 == local, at);
        if (idx < 0) {
          fail('$path: <$local> out of order or not allowed');
        }
        at = idx;
        counts[local] = (counts[local] ?? 0) + 1;
      }
      for (final r in rule) {
        final n0 = counts[r.$1] ?? 0;
        if (n0 < r.$2 || (r.$3 >= 0 && n0 > r.$3)) {
          fail('$path: <${r.$1}> x$n0');
        }
      }
      if (n.text.toString().trim().isNotEmpty) {
        fail('$path: text in element-only');
      }
    }
    switch (n.name) {
      case 'trkpt':
        final lat = double.tryParse(n.attrs['lat'] ?? '');
        final lon = double.tryParse(n.attrs['lon'] ?? '');
        if (!decimal.hasMatch(n.attrs['lat'] ?? '') ||
            lat == null ||
            lat < -90 ||
            lat > 90) {
          fail('$path: lat ${n.attrs['lat']}');
        }
        if (!decimal.hasMatch(n.attrs['lon'] ?? '') ||
            lon == null ||
            lon < -180 ||
            lon >= 180) {
          fail('$path: lon ${n.attrs['lon']}');
        }
        if (n.attrs.length != 2) {
          fail('$path: extra attribute');
        }
      case 'time':
        if (!dateTime.hasMatch(n.text.toString())) {
          fail('$path: time ${n.text}');
        }
        if (n.children.isNotEmpty) {
          fail('$path: time has children');
        }
      case 'ele':
        if (!decimal.hasMatch(n.text.toString())) {
          fail('$path: ele ${n.text}');
        }
      case 'trkseg':
        if (n.children.isEmpty) {
          fail('$path: empty trkseg');
        }
      case 'trk':
        if (!n.children.any((c) => c.name == 'trkseg')) {
          fail('$path: trk with no trkseg');
        }
      case 'extensions':
        for (final c in n.children) {
          if (c.name != 'gpxtpx:TrackPointExtension') {
            fail('$path: extension ${c.name}');
          }
          for (final h in c.children) {
            final v = int.tryParse(h.text.toString());
            if (h.name != 'gpxtpx:hr' || v == null || v < 0 || v > 255) {
              fail('$path: ${h.name} ${h.text}');
            }
          }
        }
    }
    for (final c in n.children) {
      if (n.name == 'extensions') continue;
      walk(c, '$path/${c.name}');
    }
  }

  walk(root, 'gpx');
}
