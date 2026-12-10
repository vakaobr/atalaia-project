// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

/// The arsenal's energy estimate (decision PRF-7): the energy a loadout's BB
/// weight would carry at a speed the player knows for the replica (their
/// latest chrono reading at a field, or a speed they type), next to a limit
/// template's limit for the replica's class.
///
/// It is an **estimate, never a chrono reading**: nothing here is signed,
/// stored or sent, and only a marshal's chrono counts at a field. The speed
/// is held constant when the BB weight changes (`E = 0.5 m v²` with the
/// loadout's m and the known v, energy.dart). A replica shoots a heavier BB
/// slower, so for a heavier BB than the one measured the figure is high, on
/// the safe side of the limit (decision ARS-4).
library;

import '../chrono/energy.dart';
import '../chrono/limit_template.dart';
import '../site/site_api.dart' show MyChronoField;

/// Where the speed of an estimate comes from.
enum SpeedSource {
  /// A marshal's reading at a field (the site server's `GET /me/chrono`).
  fieldReading,

  /// A speed the player typed.
  typed,
}

/// A speed known for a replica, and where it comes from.
final class KnownSpeed {
  const KnownSpeed({
    required this.velocityMps,
    required this.source,
    this.bbWeightG,
    this.field,
    this.at,
  });

  final double velocityMps;
  final SpeedSource source;

  /// The BB weight it was measured with, when known.
  final double? bbWeightG;

  /// The field whose marshal measured it.
  final String? field;
  final DateTime? at;
}

/// How an estimate stands against the limit.
enum EstimateLevel {
  /// No limit to compare with.
  unknown,

  /// Below 95 % of the limit.
  below,

  /// From 95 % of the limit up to the limit.
  near,

  /// Over the limit.
  over,
}

/// An energy estimate for one BB weight.
final class EnergyEstimate {
  const EnergyEstimate({
    required this.bbWeightG,
    required this.speed,
    required this.energyJ,
    this.limit,
  });

  final double bbWeightG;
  final KnownSpeed speed;
  final double energyJ;

  /// The class's limit in the chosen template, when it has the class.
  final ClassLimit? limit;

  EstimateLevel get level {
    final l = limit;
    if (l == null) return EstimateLevel.unknown;
    if (energyJ > l.maxEnergyJ) return EstimateLevel.over;
    if (energyJ >= l.maxEnergyJ * 0.95) return EstimateLevel.near;
    return EstimateLevel.below;
  }
}

/// The BB weight an estimate uses: the loadout's, else the replica's usual
/// one, else the 0.20 g the limit templates' fps figures refer to.
double estimateBbWeight({double? loadout, double? replica}) =>
    loadout ?? replica ?? referenceBbWeightG;

/// The estimate for [bbWeightG] at [speed], against [replicaClass]'s limit
/// in [template] (none: no limit shown). Null when the speed is not a
/// usable figure (0 or less, or not finite) or above 300 m/s, which no
/// replica reaches (a typing slip).
EnergyEstimate? estimateEnergy({
  required double bbWeightG,
  required KnownSpeed speed,
  String? replicaClass,
  LimitTemplate? template,
}) {
  final v = speed.velocityMps;
  if (!v.isFinite || v <= 0 || v > 300) return null;
  if (!bbWeightG.isFinite || bbWeightG <= 0) return null;
  return EnergyEstimate(
    bbWeightG: bbWeightG,
    speed: speed,
    energyJ: energyJoules(bbWeightG: bbWeightG, velocityMps: v),
    limit: replicaClass == null ? null : template?.limitFor(replicaClass),
  );
}

/// The latest chrono reading at any field of [fields] for a replica the
/// fields registered under one of [registryIds] (the ids "my replicas"
/// learnt at check-in), as a [KnownSpeed]; null when there is none. Only
/// readings a marshal took (check-in, spot check or retest) count.
KnownSpeed? latestFieldSpeed(
  Iterable<String> registryIds,
  List<MyChronoField> fields,
) {
  final ids = registryIds.toSet();
  if (ids.isEmpty) return null;
  KnownSpeed? best;
  for (final f in fields) {
    for (final r in f.readings) {
      if (!ids.contains(r.replicaId) || r.velocityMps <= 0) continue;
      final at = r.timestamp;
      final bestAt = best?.at;
      // Oldest first from the site server: a later one, or one with a time
      // over one without, replaces it.
      if (best == null ||
          (at != null && (bestAt == null || !at.isBefore(bestAt)))) {
        best = KnownSpeed(
          velocityMps: r.velocityMps,
          source: SpeedSource.fieldReading,
          bbWeightG: r.bbWeightG > 0 ? r.bbWeightG : null,
          field: f.field,
          at: at,
        );
      }
    }
  }
  return best;
}
