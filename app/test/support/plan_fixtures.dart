// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

/// A kept field plan and a walk across it, for the tests and goldens of the
/// plan snapshot (decisions PLN-*): two levels, the first with a boundary,
/// an area, a circle and pins in fractions of its plan, placed on the ground
/// near Lisbon by three corners.
library;

import 'package:atalaia_app/position/field_bounds.dart';
import 'package:atalaia_app/session/session_model.dart';

import 'session_fixtures.dart';

/// Level 0's map position: 0.008 degrees of longitude across, 0.004 down.
const planMap = PlanToGround((38.7020, -9.1520), (38.7020, -9.1440), (
  38.6980,
  -9.1520,
));

/// The features as the controller's stream sends them (extra keys included:
/// the snapshot leaves them out).
List<Map<String, Object?>> planFeatures({bool second = false}) => [
  {
    'id': 1,
    'level': 0,
    'type': 'boundary',
    'label': 'Field',
    'shape': 'polygon',
    'points': [
      {'x': 0.08, 'y': 0.1},
      {'x': 0.92, 'y': 0.1},
      {'x': 0.92, 'y': 0.9},
      {'x': 0.08, 'y': 0.9},
    ],
    'team': null,
    'visibility': 'everyone',
    'note': '',
  },
  {
    'id': 2,
    'level': 0,
    'type': 'safe_zone',
    'label': 'Red base',
    'shape': 'polygon',
    'points': [
      {'x': 0.12, 'y': 0.15},
      {'x': 0.32, 'y': 0.15},
      {'x': 0.32, 'y': 0.4},
      {'x': 0.12, 'y': 0.4},
    ],
    'team': 'red',
    'visibility': 'team',
    'note': 'Keep it quiet',
  },
  {
    'id': 3,
    'level': 0,
    'type': 'objective',
    'label': 'Radio',
    'shape': 'circle',
    'x': 0.62,
    'y': 0.35,
    'radius_m': 40.0,
    'team': null,
  },
  {
    'level': 0,
    'type': 'hq',
    'label': 'HQ',
    'shape': 'point',
    'x': 0.5,
    'y': 0.7,
  },
  {
    'level': 0,
    'type': 'first_aid',
    'label': '',
    'shape': 'point',
    'x': 0.8,
    'y': 0.75,
  },
  if (second)
    {
      'level': 1,
      'type': 'objective',
      'label': 'Roof',
      'shape': 'point',
      'x': 0.5,
      'y': 0.5,
    },
];

PlanSnapshot keptPlan({bool second = false}) => PlanSnapshot.of(
  [
    const PlanLevel('Ground', planMap),
    if (second) const PlanLevel('Roof', planMap),
  ],
  planFeatures(second: second),
  t0.millisecondsSinceEpoch,
)!;

/// A walk of [n] fixes from the first corner of the field towards its
/// middle, on [level], every 10 seconds from [from].
List<TrackPoint> planWalk({int n = 40, int level = 0, int from = 0}) => [
  for (var i = 0; i < n; i++)
    TrackPoint(
      tMs: t0.millisecondsSinceEpoch + from + 10000 * i,
      lat: 38.7016 - 0.00006 * i + 0.00010 * (i % 7 == 3 ? 1 : 0),
      lon: -9.1510 + 0.00012 * i - 0.00004 * (i % 5),
      accuracyM: 4,
      level: level,
    ),
];
