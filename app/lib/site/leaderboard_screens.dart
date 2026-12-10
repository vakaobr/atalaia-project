// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

/// A field's event leaderboards (RFC 0000 increment 12, decisions PRF-24,
/// KUD-*; api/leaderboards.py), reached from the field's page.
///
/// A board is the field staff's: a title, a period and up to four metrics,
/// counted by the site server from recorded games only (nothing noted down on
/// a phone counts). Only accounts that opted in ("Show me on this field's
/// leaderboards", off by default) and have a call sign are on it; the board
/// says how many chose not to appear and never names them. Call signs only:
/// no photo is drawn or fetched here. A board whose games left the history
/// is frozen: its ranks are final until it expires.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../ui/widgets.dart';
import 'kudos_api.dart';
import 'profile_screen.dart' show PlayerProfileScreen, ProfileApi, profileError;
import 'site_client.dart';
import 'site_screens.dart' show siteMoment;
import 'stats_screen.dart' show statValue;

class LeaderboardsScreen extends StatefulWidget {
  const LeaderboardsScreen({
    required this.session,
    required this.fieldId,
    super.key,
  });
  final SiteSession session;
  final String fieldId;

  @override
  State<LeaderboardsScreen> createState() => _LeaderboardsScreenState();
}

class _LeaderboardsScreenState extends State<LeaderboardsScreen> {
  late final LeaderboardApi _api = LeaderboardApi(widget.session);
  List<BoardSummary>? _boards;
  bool? _optedIn;
  String? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final boards = await _api.boards(widget.fieldId);
      final profile = await ProfileApi(widget.session).get();
      if (!mounted) return;
      setState(() {
        _boards = boards;
        _optedIn = profile.leaderboardOptIn;
        _error = null;
      });
    } on SiteException catch (e) {
      if (mounted) setState(() => _error = profileError(context.s, e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final boards = _boards;
    return Scaffold(
      appBar: AppBar(title: Text(s.t('board.title'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(s.t('board.intro')),
          const SizedBox(height: 8),
          if (_optedIn == false) _optInHint(s),
          if (_error != null)
            Notice(
              _error!,
              kind: NoticeKind.error,
              key: const Key('boards-error'),
            ),
          if (boards == null && _error == null)
            const Center(child: CircularProgressIndicator())
          else if (boards != null) ...[
            if (boards.isEmpty)
              Text(s.t('board.none'), key: const Key('boards-none')),
            for (final b in boards) _tile(s, b),
          ],
        ],
      ),
    );
  }

  Widget _optInHint(Strings s) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Notice(
      s.t('board.not_opted'),
      key: const Key('boards-not-opted'),
      action: TextButton(
        key: const Key('boards-open-profile'),
        onPressed: () async {
          await Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => PlayerProfileScreen(session: widget.session),
            ),
          );
          if (mounted) unawaited(_load());
        },
        child: Text(s.t('board.open_profile')),
      ),
    ),
  );

  Widget _tile(Strings s, BoardSummary b) => Card(
    key: Key('board-${b.id}'),
    child: ListTile(
      title: Text(b.title),
      subtitle: Text(
        [
          if (b.startsAt != null && b.endsAt != null)
            s.t('board.period', {
              'from': siteMoment(b.startsAt!),
              'to': siteMoment(b.endsAt!),
            }),
          if (b.frozen) s.t('board.frozen_short'),
        ].join(' · '),
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => LeaderboardScreen(session: widget.session, board: b),
        ),
      ),
    ),
  );
}

class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({
    required this.session,
    required this.board,
    super.key,
  });
  final SiteSession session;
  final BoardSummary board;

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  late final LeaderboardApi _api = LeaderboardApi(widget.session);
  Board? _board;
  String? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final b = await _api.board(widget.board.id);
      if (mounted) setState(() => _board = b);
    } on SiteException catch (e) {
      if (!mounted) return;
      setState(
        () => _error = e.status == 404
            ? context.s.t('board.e.not_found')
            : profileError(context.s, e),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final b = _board;
    final summary = b?.summary ?? widget.board;
    final hint = TextStyle(color: Theme.of(context).hintColor);
    return Scaffold(
      appBar: AppBar(title: Text(summary.title)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (summary.startsAt != null && summary.endsAt != null)
            Text(
              s.t('board.period', {
                'from': siteMoment(summary.startsAt!),
                'to': siteMoment(summary.endsAt!),
              }),
            ),
          Text(
            summary.frozen ? s.t('board.frozen') : s.t('board.live'),
            key: const Key('board-state'),
            style: hint,
          ),
          if (summary.public)
            Text(
              s.t('board.public'),
              key: const Key('board-public'),
              style: hint,
            ),
          const SizedBox(height: 8),
          if (_error != null)
            Notice(
              _error!,
              kind: NoticeKind.error,
              key: const Key('board-error'),
            ),
          if (b == null && _error == null)
            const Center(child: CircularProgressIndicator())
          else if (b != null) ...[
            if (b.rows.isEmpty)
              Text(s.t('board.empty'), key: const Key('board-empty')),
            for (final r in b.rows) _row(s, r, summary.metrics),
            if (b.hiddenCount > 0)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  s.t('board.hidden', {'n': b.hiddenCount}),
                  key: const Key('board-hidden'),
                  style: hint,
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _row(Strings s, BoardRow r, List<String> metrics) {
    final scheme = Theme.of(context).colorScheme;
    // On the player's own row the text must sit on primaryContainer, so use
    // its paired foreground colour; otherwise keep the inherited colour.
    final fg = r.you ? scheme.onPrimaryContainer : null;
    return Card(
      key: Key('board-row-${r.rank}'),
      color: r.you ? scheme.primaryContainer : null,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 36,
              child: Text(
                '${r.rank}',
                semanticsLabel: s.t('board.rank', {'n': r.rank}),
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: fg,
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    r.you ? '${r.callSign} · ${s.t('board.you')}' : r.callSign,
                    key: Key('board-name-${r.rank}'),
                    style: TextStyle(fontWeight: FontWeight.w600, color: fg),
                  ),
                  for (final m in metrics)
                    Text(
                      '${s.t(boardMetricKey(m))}: '
                      '${statValue(s, m, r.values[m] ?? 0)}',
                      style: TextStyle(color: fg),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
