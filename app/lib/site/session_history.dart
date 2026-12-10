// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

/// The link from the after-action view to the account's history of the same
/// game (draft RFC "player profile, game session and after-action",
/// increment 6; decision AAR-3). It lives here, not in lib/session/, because
/// it reads the site server (`GET /me/data`, what a player is already
/// answered); the session folder reaches no site (PRF-13).
library;

import 'package:flutter/widgets.dart';

import '../session/session_model.dart';
import 'history_screens.dart';
import 'profile_screen.dart';
import 'site_api.dart';
import 'site_client.dart';

/// How far apart a session's start and the site server's copy of the game
/// may be (RFC PRF-21).
const historyStartTolerance = Duration(minutes: 10);

/// The account's own copy of the game [session] was, among [games] (what the
/// site server's history answers): the same game name and a start within
/// [historyStartTolerance]; the nearest start wins. Null when the session
/// was started by hand, has no name, or the server does not have it, so the
/// view hides the link. (The server's history names the field by its name
/// and gives no radio id, which the RFC's upload matching has; this only
/// decides whether to *show a link*, and the server's record is its own.)
HistoryGame? matchHistoryGame(
  GameSession session,
  Iterable<HistoryGame> games,
) {
  if (session.manual || session.gameName.trim().isEmpty) return null;
  final name = session.gameName.trim().toLowerCase();
  HistoryGame? best;
  var bestGap = historyStartTolerance + const Duration(milliseconds: 1);
  for (final g in games) {
    final start = g.startedAt;
    if (start == null || g.name.trim().toLowerCase() != name) continue;
    final gap = Duration(
      milliseconds: (start.millisecondsSinceEpoch - session.startedAtMs).abs(),
    );
    if (gap <= historyStartTolerance && gap < bestGap) {
      best = g;
      bestGap = gap;
    }
  }
  return best;
}

/// The page of the account's copy of [session]'s game, asking every site this
/// phone is signed in to; null when none has it (or none answers), so the
/// view hides the link. Nothing is sent but the history read.
Future<WidgetBuilder?> sessionHistoryLink(
  SiteSessions sites,
  GameSession session,
) async {
  if (!session.ended || session.manual || session.fieldId == null) return null;
  for (final site in await sites.accounts.loggedIn()) {
    final uri = Uri.tryParse(site);
    if (uri == null) continue;
    try {
      final games = await SiteApi(sites.of(uri)).history();
      final g = matchHistoryGame(session, games);
      if (g != null) return (_) => GameHistoryDetailScreen(g);
    } on Object {
      continue; // offline, signed out, an older server
    }
  }
  return null;
}

/// The call sign of the account this phone is signed in to, to put on the
/// share card, or null when no site is signed in, the account has none or
/// none answers (the card then has no name). Reads only the profile
/// (`GET /me/profile`); the photo is left out.
Future<String?> accountCallSign(SiteSessions sites) async {
  for (final site in await sites.accounts.loggedIn()) {
    final uri = Uri.tryParse(site);
    if (uri == null) continue;
    try {
      final cs = (await ProfileApi(sites.of(uri)).get()).callSign;
      if (cs != null && cs.isNotEmpty) return cs;
    } on Object {
      continue; // offline, signed out, an older server
    }
  }
  return null;
}
