// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

/// The player's own track in the after-action view (draft RFC increment 5;
/// PRF-15, PRF-18; decisions TRC-*): a simple drawing of the GPS points of
/// the session, and what it holds. The session keeps no snapshot of the field
/// plan yet, so the drawing is the track alone (a later increment that keeps
/// the plan draws it under the same widget); points indoors are the beacons
/// and rooms of the timeline.
///
/// Everything here reads the session file; it sends nothing anywhere.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../ui/widgets.dart';
import 'after_action.dart';
import 'session_model.dart';

/// "1.2 km" or "340 m".
String distanceText(double m) =>
    m >= 1000 ? '${(m / 1000).toStringAsFixed(1)} km' : '${m.round()} m';

/// The track section of the after-action: shown for a session the player
/// recorded a track in (or switched the track on in, with nothing inside the
/// field's boundary to keep).
class TrackSection extends StatelessWidget {
  const TrackSection(this.session, {this.onDelete, super.key});
  final GameSession session;

  /// Deletes the track from the session (the player's button).
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final theme = Theme.of(context);
    final points = session.trackPoints;
    final fixes = [
      for (final p in points)
        if (p.hasFix) p,
    ];
    final indoors = points.length - fixes.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionTitle(s.t('aar.track_title')),
        if (points.isEmpty)
          Text(s.t('aar.track_none'), key: const Key('aar-track-none'))
        else ...[
          Text(
            s.t('aar.track_summary', {
              'n': points.length,
              'dist': distanceText(trackDistanceM(points)),
            }),
            key: const Key('aar-track-summary'),
          ),
          if (indoors > 0)
            Text(
              s.t('aar.track_indoors', {'n': indoors}),
              key: const Key('aar-track-indoors'),
              style: TextStyle(color: theme.hintColor),
            ),
          if (fixes.length >= 2) ...[
            const SizedBox(height: 8),
            Semantics(
              label: s.t('aar.track_title'),
              child: AspectRatio(
                aspectRatio: 4 / 3,
                child: CustomPaint(
                  key: const Key('aar-track-map'),
                  painter: TrackPainter(
                    fixes,
                    line: theme.colorScheme.primary,
                    start: Colors.green.shade700,
                    end: theme.colorScheme.error,
                    frame: theme.dividerColor,
                    fill: theme.colorScheme.surfaceContainerHighest,
                  ),
                ),
              ),
            ),
            Text(
              s.t('aar.track_only'),
              style: TextStyle(color: theme.hintColor),
            ),
          ],
          if (onDelete != null) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              key: const Key('aar-track-delete'),
              icon: const Icon(Icons.delete_outline),
              label: Text(s.t('aar.track_delete')),
              onPressed: onDelete,
            ),
          ],
        ],
      ],
    );
  }
}

/// The GPS points as a line in a flat plane of metres around the first point
/// (east = cos(lat) dlon, north = dlat), fitted into the box, north up. A
/// gap of more than [maxGap] between two points breaks the line (a stretch
/// indoors, a pause). The first point is marked [start], the last [end].
class TrackPainter extends CustomPainter {
  TrackPainter(
    this.points, {
    required this.line,
    required this.start,
    required this.end,
    required this.frame,
    required this.fill,
    this.maxGap = const Duration(minutes: 2),
  });

  final List<TrackPoint> points;
  final Color line, start, end, frame, fill;
  final Duration maxGap;

  /// The points as (x east, y north) in metres from the first.
  static List<(double, double)> flatten(List<TrackPoint> pts) {
    final lat0 = pts.first.lat!, lon0 = pts.first.lon!;
    const k = math.pi / 180 * 6371000.0;
    final kLon = k * math.cos(lat0 * math.pi / 180);
    return [for (final p in pts) ((p.lon! - lon0) * kLon, (p.lat! - lat0) * k)];
  }

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..color = fill);
    canvas.drawRect(
      rect.deflate(0.5),
      Paint()
        ..color = frame
        ..style = PaintingStyle.stroke,
    );
    if (points.isEmpty) return;
    final xy = flatten(points);
    var minX = xy.first.$1, maxX = minX, minY = xy.first.$2, maxY = minY;
    for (final (x, y) in xy) {
      minX = math.min(minX, x);
      maxX = math.max(maxX, x);
      minY = math.min(minY, y);
      maxY = math.max(maxY, y);
    }
    const pad = 16.0;
    // At least 20 m across, so a track standing still is not blown up.
    final w = math.max(maxX - minX, 20.0), h = math.max(maxY - minY, 20.0);
    final scale = math.min(
      (size.width - 2 * pad) / w,
      (size.height - 2 * pad) / h,
    );
    final ox = (size.width - (maxX - minX) * scale) / 2;
    final oy = (size.height - (maxY - minY) * scale) / 2;
    Offset at(int i) => Offset(
      ox + (xy[i].$1 - minX) * scale,
      size.height - (oy + (xy[i].$2 - minY) * scale),
    );
    final paintLine = Paint()
      ..color = line
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    var path = Path()..moveTo(at(0).dx, at(0).dy);
    for (var i = 1; i < points.length; i++) {
      if (points[i].tMs - points[i - 1].tMs > maxGap.inMilliseconds) {
        canvas.drawPath(path, paintLine);
        path = Path()..moveTo(at(i).dx, at(i).dy);
      } else {
        path.lineTo(at(i).dx, at(i).dy);
      }
    }
    canvas.drawPath(path, paintLine);
    canvas.drawCircle(at(0), 6, Paint()..color = start);
    canvas.drawCircle(at(points.length - 1), 6, Paint()..color = end);
  }

  @override
  bool shouldRepaint(TrackPainter old) =>
      old.points != points || old.line != line;
}

/// The track alone, as the share card draws it (a flat drawing of the points,
/// north up, no map and no field plan), in the card's own dark colours.
class CardTrackLayer extends StatelessWidget {
  const CardTrackLayer(this.points, {super.key});

  /// The GPS points, oldest first.
  final List<TrackPoint> points;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: TrackPainter(
      points,
      line: const Color(0xFFF2F4F6),
      start: const Color(0xFF66BB6A),
      end: const Color(0xFFEF5350),
      frame: const Color(0xFF5B6570),
      fill: const Color(0xFF1B2128),
      maxGap: const Duration(minutes: 2),
    ),
    child: const SizedBox.expand(),
  );
}
