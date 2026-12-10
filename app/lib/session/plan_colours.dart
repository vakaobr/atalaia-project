// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

/// The colours of the kept field plan's features in the after-action and on
/// the share card: the same as the player's map and the controller's
/// (`featureColour` and `teamColour` of the controller's ATAK file), copied
/// here because the session code reaches no controller code (PRF-13);
/// test/session/session_plan_test.dart checks every one against theirs.
library;

import 'dart:ui' show Color;

const _types = {
  'safe_zone': 0x14B8A6,
  'respawn': 0x6C757D,
  'hq': 0x6C757D,
  'parking': 0x546E7A,
  'first_aid': 0xE91E63,
  'objective': 0xF59E0B,
  'other': 0x94A3B8,
  'boundary': 0x84CC16,
};
const _teams = {
  'red': 0xD7263D,
  'blue': 0x1B6EE0,
  'green': 0x2A9D4B,
  'yellow': 0xE8B400,
  'orange': 0xEF7D1A,
  'purple': 0x8E44AD,
  'black': 0x333333,
  'white': 0xBBBBBB,
};
const _aliases = {
  'vermelho': 'red',
  'vermelha': 'red',
  'azul': 'blue',
  'verde': 'green',
  'amarelo': 'yellow',
  'amarela': 'yellow',
  'laranja': 'orange',
  'roxo': 'purple',
  'roxa': 'purple',
  'preto': 'black',
  'preta': 'black',
  'branco': 'white',
  'branca': 'white',
};
const _palette = [
  0xD7263D,
  0x1B6EE0,
  0x2A9D4B,
  0xE8B400,
  0x8E44AD,
  0xEF7D1A,
  0x16A2B8,
  0x6C757D,
];

/// A feature's colour: its team's, else its type's. [teams] are the game's
/// team names (the order gives a team with no colour name its palette slot).
Color planFeatureColour(String type, String? team, List<String> teams) {
  if (team != null && team.isNotEmpty) {
    final lower = team.toLowerCase();
    var rgb = _teams[_aliases[lower] ?? lower];
    if (rgb == null) {
      final i = teams.contains(team) ? teams.indexOf(team) : team.runes.length;
      rgb = _palette[i % _palette.length];
    }
    return Color(0xFF000000 | rgb);
  }
  return Color(0xFF000000 | (_types[type] ?? _types['other']!));
}
