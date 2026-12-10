// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

/// The player's own track in the after-action view (draft RFC increment 5;
/// PRF-15, PRF-18; decisions TRC-*, PLN-*): a simple drawing of the GPS points
/// of the session, over the field plan the session kept (the map features and
/// the boundary as the player's token saw them, level by level) when it has
/// one, else the track alone; points indoors are the beacons and rooms of the
/// timeline.
///
/// Everything here reads the session file; it sends nothing anywhere.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../ui/widgets.dart';
import 'after_action.dart';
import 'plan_colours.dart';
import 'session_model.dart';

/// "1.2 km" or "340 m".
String distanceText(double m) =>
    m >= 1000 ? '${(m / 1000).toStringAsFixed(1)} km' : '${m.round()} m';

/// The track section of the after-action: shown for a session the player
/// recorded a track in (or switched the track on in, with nothing inside the
/// field's boundary to keep).
class TrackSection extends StatelessWidget {
  const TrackSection(
    this.session, {
    this.onDelete,
    this.teams = const [],
    super.key,
  });
  final GameSession session;

  /// The game's team names, to colour the plan's team features as the map
  /// does.
  final List<String> teams;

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
            for (final panel in trackPanels(fixes, session.plan)) ...[
              if (panel.level != null && session.plan!.levels.length > 1)
                Padding(
                  padding: const EdgeInsets.only(top: 4, bottom: 4),
                  child: Text(
                    key: Key('aar-track-level-${panel.level}'),
                    planLevelName(s, session.plan!, panel.level!),
                    style: theme.textTheme.titleSmall,
                  ),
                ),
              Semantics(
                label: s.t('aar.track_title'),
                child: AspectRatio(
                  aspectRatio: 4 / 3,
                  child: CustomPaint(
                    key: panel.level == null || panel.level == 0
                        ? const Key('aar-track-map')
                        : Key('aar-track-map-${panel.level}'),
                    painter: TrackPainter(
                      panel.points,
                      line: theme.colorScheme.primary,
                      start: Colors.green.shade700,
                      end: theme.colorScheme.error,
                      frame: theme.dividerColor,
                      fill: theme.colorScheme.surfaceContainerHighest,
                      plan: session.plan,
                      level: panel.level ?? 0,
                      teams: teams,
                    ),
                  ),
                ),
              ),
            ],
            Text(
              planDrawn(session.plan, fixes)
                  ? s.t('aar.track_on_plan')
                  : s.t('aar.track_only'),
              key: const Key('aar-track-caption'),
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

/// A level's name in the kept plan as the GM gave it, else "Level n".
String planLevelName(Strings s, PlanSnapshot plan, int n) {
  final name = n < plan.levels.length ? plan.levels[n].name : '';
  return name.isNotEmpty ? name : s.t('player.level_n', {'n': n});
}

/// One drawing: the track points of a level ([level] null: all of them, no
/// plan).
typedef TrackPanel = ({int? level, List<TrackPoint> points});

/// The drawings of the GPS [fixes]: one per level that has some, when the
/// session kept a [plan] (a point with no level, or one the plan does not
/// have, is on level 0 as the controller's map shows it); else one with all
/// of them.
List<TrackPanel> trackPanels(List<TrackPoint> fixes, PlanSnapshot? plan) {
  if (plan == null) return [(level: null, points: fixes)];
  final by = <int, List<TrackPoint>>{};
  for (final p in fixes) {
    (by[plan.shown(p.level)] ??= []).add(p);
  }
  return [for (final n in by.keys.toList()..sort()) (level: n, points: by[n]!)];
}

/// Whether the drawing has any of the kept plan under the track: a level
/// with points whose plan is placed on the ground and has features.
bool planDrawn(PlanSnapshot? plan, List<TrackPoint> fixes) {
  if (plan == null) return false;
  for (final panel in trackPanels(fixes, plan)) {
    final n = panel.level!;
    if (plan.levels[n].corners != null && plan.on(n).isNotEmpty) return true;
  }
  return false;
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
    this.plan,
    this.level = 0,
    this.teams = const [],
  });

  final List<TrackPoint> points;
  final Color line, start, end, frame, fill;
  final Duration maxGap;

  /// The field plan kept with the session, drawn under the track: [level]'s
  /// features and boundary, placed on the ground by the level's map
  /// position. Null (or a level not placed): the track alone.
  final PlanSnapshot? plan;
  final int level;

  /// The game's team names, for the colours of team features.
  final List<String> teams;

  /// The points as (x east, y north) in metres from the first.
  static List<(double, double)> flatten(List<TrackPoint> pts) {
    final lat0 = pts.first.lat!, lon0 = pts.first.lon!;
    const k = math.pi / 180 * 6371000.0;
    final kLon = k * math.cos(lat0 * math.pi / 180);
    return [for (final p in pts) ((p.lon! - lon0) * kLon, (p.lat! - lat0) * k)];
  }

  /// The kept plan of [level] as drawable shapes in metres from the first
  /// point (empty when the plan is not placed on the ground).
  List<_Shape> _planShapes(double lat0, double lon0) {
    final p = plan;
    if (p == null || level >= p.levels.length) return const [];
    final map = p.levels[level].corners;
    if (map == null) return const [];
    const k = math.pi / 180 * 6371000.0;
    final kLon = k * math.cos(lat0 * math.pi / 180);
    (double, double) ground(double x, double y) {
      final (lat, lon) = map.apply(x, y);
      return ((lon - lon0) * kLon, (lat - lat0) * k);
    }

    return [
      for (final f in p.on(level))
        _Shape(
          planFeatureColour(f.type, f.team, teams),
          f.isBoundary,
          f.shape == 'polygon'
              ? [for (final (x, y) in f.points) ground(x, y)]
              : [ground(f.x!, f.y!)],
          f.shape == 'circle' ? f.radiusM : null,
        ),
    ];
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
    final shapes = _planShapes(points.first.lat!, points.first.lon!);
    var minX = xy.first.$1, maxX = minX, minY = xy.first.$2, maxY = minY;
    void grow(double x, double y, [double r = 0]) {
      minX = math.min(minX, x - r);
      maxX = math.max(maxX, x + r);
      minY = math.min(minY, y - r);
      maxY = math.max(maxY, y + r);
    }

    for (final (x, y) in xy) {
      grow(x, y);
    }
    for (final sh in shapes) {
      for (final (x, y) in sh.at) {
        grow(x, y, sh.radiusM ?? 0);
      }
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
    Offset to(double x, double y) => Offset(
      ox + (x - minX) * scale,
      size.height - (oy + (y - minY) * scale),
    );
    Offset at(int i) => to(xy[i].$1, xy[i].$2);
    // The plan first (areas, then the boundary, circles, pins), under the line.
    for (final sh in shapes.where((e) => e.at.length > 1)) {
      final path = Path()
        ..moveTo(
          to(sh.at[0].$1, sh.at[0].$2).dx,
          to(sh.at[0].$1, sh.at[0].$2).dy,
        );
      for (final (x, y) in sh.at.skip(1)) {
        final o = to(x, y);
        path.lineTo(o.dx, o.dy);
      }
      path.close();
      if (!sh.boundary) {
        canvas.drawPath(path, Paint()..color = sh.colour.withAlpha(0x40));
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = sh.colour
          ..strokeWidth = sh.boundary ? 2.5 : 1.5
          ..style = PaintingStyle.stroke,
      );
    }
    for (final sh in shapes.where((e) => e.at.length == 1)) {
      final o = to(sh.at[0].$1, sh.at[0].$2);
      final r = sh.radiusM;
      if (r != null) {
        canvas.drawCircle(
          o,
          r * scale,
          Paint()..color = sh.colour.withAlpha(0x40),
        );
        canvas.drawCircle(
          o,
          r * scale,
          Paint()
            ..color = sh.colour
            ..style = PaintingStyle.stroke,
        );
      }
      canvas.drawCircle(o, 4, Paint()..color = sh.colour);
      canvas.drawCircle(
        o,
        4,
        Paint()
          ..color = frame
          ..style = PaintingStyle.stroke,
      );
    }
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
      old.points != points ||
      old.line != line ||
      old.plan != plan ||
      old.level != level;
}

/// A feature of the plan in metres from the track's first point: a pin or a
/// circle (one place and maybe a radius) or an area (its corners).
final class _Shape {
  const _Shape(this.colour, this.boundary, this.at, this.radiusM);
  final Color colour;
  final bool boundary;
  final List<(double, double)> at;
  final double? radiusM;
}

/// The track as the share card draws it: the same drawing as the
/// after-action's, in the card's own dark colours, over the field plan kept
/// with the game when [plan] is given (one drawing per level, side by side),
/// else the track alone (no map).
class CardTrackLayer extends StatelessWidget {
  const CardTrackLayer(
    this.points, {
    this.plan,
    this.teams = const [],
    super.key,
  });

  /// The GPS points, oldest first.
  final List<TrackPoint> points;
  final PlanSnapshot? plan;
  final List<String> teams;

  @override
  Widget build(BuildContext context) {
    TrackPainter painter(List<TrackPoint> pts, int level) => TrackPainter(
      pts,
      line: const Color(0xFFF2F4F6),
      start: const Color(0xFF66BB6A),
      end: const Color(0xFFEF5350),
      frame: const Color(0xFF5B6570),
      fill: const Color(0xFF1B2128),
      maxGap: const Duration(minutes: 2),
      plan: plan,
      level: level,
      teams: teams,
    );
    final panels = trackPanels(points, plan);
    if (panels.length == 1) {
      return CustomPaint(
        painter: painter(panels.first.points, panels.first.level ?? 0),
        child: const SizedBox.expand(),
      );
    }
    return Row(
      children: [
        for (final p in panels)
          Expanded(
            child: CustomPaint(
              painter: painter(p.points, p.level ?? 0),
              child: const SizedBox.expand(),
            ),
          ),
      ],
    );
  }
}
