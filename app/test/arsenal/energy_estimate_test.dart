// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

// The arsenal's energy estimate (decision PRF-7): E = 0.5 m v² with the
// loadout's BB weight at the known speed, against the class's limit in a
// limit template; the latest field reading of the replica as the speed.

import 'package:atalaia_app/arsenal/energy_estimate.dart';
import 'package:atalaia_app/chrono/limit_template.dart';
import 'package:atalaia_app/site/site_api.dart';
import 'package:flutter_test/flutter_test.dart';

final template = LimitTemplate.parse('''
format: 1
id: test
name: Test
status: unverified
warning: "Unverified"
source: "tests"
classes:
  rifle:
    max_energy_j: 1.14
    max_fps_020: 350
    med_m: 0
    fire_mode: full_auto
''');

KnownSpeed typed(double mps) =>
    KnownSpeed(velocityMps: mps, source: SpeedSource.typed);

MyChronoField field(String name, List<Map<String, Object?>> readings) =>
    MyChronoField({'field_id': name, 'field': name, 'readings': readings});

Map<String, Object?> reading(String replica, double mps, String? at) => {
  'reading_id': '$replica-$at',
  'replica_id': replica,
  'velocity_mps': mps,
  'bb_weight_g': 0.25,
  'energy_j': 0,
  'timestamp': at,
};

void main() {
  test('0.20 g at 100 m/s is 1 J, and the BB weight scales it', () {
    final e = estimateEnergy(bbWeightG: 0.20, speed: typed(100))!;
    expect(e.energyJ, closeTo(1.0, 1e-12));
    expect(e.level, EstimateLevel.unknown); // no template, no limit
    final heavy = estimateEnergy(bbWeightG: 0.30, speed: typed(100))!;
    expect(heavy.energyJ, closeTo(1.5, 1e-12));
  });

  test('levels against the class limit', () {
    EstimateLevel at(double mps) => estimateEnergy(
      bbWeightG: 0.20,
      speed: typed(mps),
      replicaClass: 'rifle',
      template: template,
    )!.level;
    // 1.14 J with 0.20 g is 106.77 m/s; 95 % of it is 1.083 J (104.07 m/s).
    expect(at(100), EstimateLevel.below);
    expect(at(105), EstimateLevel.near);
    expect(at(106.7), EstimateLevel.near);
    expect(at(107), EstimateLevel.over);
  });

  test('a class the template lacks has no limit', () {
    final e = estimateEnergy(
      bbWeightG: 0.20,
      speed: typed(100),
      replicaClass: 'sniper',
      template: template,
    )!;
    expect(e.limit, isNull);
    expect(e.level, EstimateLevel.unknown);
  });

  test('no estimate from an unusable speed or BB weight', () {
    expect(estimateEnergy(bbWeightG: 0.2, speed: typed(0)), isNull);
    expect(estimateEnergy(bbWeightG: 0.2, speed: typed(-3)), isNull);
    expect(estimateEnergy(bbWeightG: 0.2, speed: typed(301)), isNull);
    expect(estimateEnergy(bbWeightG: 0.2, speed: typed(double.nan)), isNull);
    expect(estimateEnergy(bbWeightG: 0, speed: typed(100)), isNull);
  });

  test('the BB weight: the loadout, else the replica, else 0.20 g', () {
    expect(estimateBbWeight(loadout: 0.3, replica: 0.25), 0.3);
    expect(estimateBbWeight(replica: 0.25), 0.25);
    expect(estimateBbWeight(), 0.20);
  });

  test('the latest field reading of the replica, at any field', () {
    final fields = [
      field('Campo Norte', [
        reading('rep-1', 98.5, '2026-10-10T09:00:00+00:00'),
        reading('rep-1', 99.0, '2026-10-10T11:30:00+00:00'),
        reading('other', 140, '2026-12-01T09:00:00+00:00'),
      ]),
      field('Campo Sul', [
        reading('rep-9', 101.0, '2026-11-02T10:00:00+00:00'),
      ]),
    ];
    final s = latestFieldSpeed(['rep-1', 'rep-9'], fields)!;
    expect(s.velocityMps, 101.0);
    expect(s.field, 'Campo Sul');
    expect(s.source, SpeedSource.fieldReading);
    expect(s.bbWeightG, 0.25);
    expect(latestFieldSpeed(['rep-1'], fields)!.velocityMps, 99.0);
    expect(latestFieldSpeed(['nothing'], fields), isNull);
    expect(latestFieldSpeed(const [], fields), isNull);
  });

  test('a reading with a time wins over one without', () {
    final s = latestFieldSpeed(
      ['r'],
      [
        field('A', [
          reading('r', 90, null),
          reading('r', 95, '2026-01-01T00:00:00+00:00'),
        ]),
      ],
    )!;
    expect(s.velocityMps, 95);
  });
}
