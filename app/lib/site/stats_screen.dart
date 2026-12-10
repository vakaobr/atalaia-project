// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

/// The player's lifetime stats and achievements on a site server (RFC 0000
/// increment 11, decisions PRF-22 to PRF-25, STS-*; api/stats.py), reached
/// from the profile screen.
///
/// Both screens only show what the server counted: the stats come from the
/// recorded events of games that ended, never from what the player noted down
/// in a game session on this phone (PRF-1), and the screens say so. The phone
/// computes nothing: a counter, a rule or an achievement's text is the
/// server's (the catalogue is sent in the app's language). The one thing the
/// player changes is whether an achievement shows on the profile other
/// signed-in accounts of the server see (`hidden_achievements`, the profile's
/// own endpoint), and the reset of the counters.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../ui/widgets.dart';
import 'profile_screen.dart' show ProfileApi, profileError;
import 'site_client.dart';
import 'site_screens.dart' show siteMoment;

/// The counters in the order the screen lists them (`stats.<name>` is the
/// label); the server's names (`player_stats` columns).
const statCounters = [
  'games_played',
  'wins',
  'losses',
  'draws',
  'time_played_ms',
  'respawns',
  'heals_received',
  'tags_lost',
  'tags_recovered',
  'vip_extractions',
  'money_collected',
  'money_deposited',
  'chrono_passes',
];

DateTime? _time(Object? v) => v is String ? DateTime.tryParse(v) : null;

int _int(Object? v) => v is int ? v : 0;

/// The account's counters (`GET /me/stats`, `POST /me/stats/reset`).
final class PlayerStatsData {
  PlayerStatsData(Map<String, Object?> j)
    : counters = {for (final n in statCounters) n: _int(j[n])},
      firstGameAt = _time(j['first_game_at']),
      lastGameAt = _time(j['last_game_at']),
      resetAt = _time(j['reset_at']);

  final Map<String, int> counters;
  final DateTime? firstGameAt;
  final DateTime? lastGameAt;
  final DateTime? resetAt;

  int operator [](String name) => counters[name] ?? 0;

  /// Nothing was counted (a new account, or just after a reset).
  bool get isEmpty => this['games_played'] == 0;
}

/// How far a counter-rule achievement is.
final class AchievementProgress {
  AchievementProgress(Map<String, Object?> j)
    : stat = '${j['stat']}',
      have = _int(j['have']),
      need = _int(j['need']);
  final String stat;
  final int have;
  final int need;
}

/// One catalogue entry with the account's state (`GET /me/achievements`).
final class AchievementItem {
  AchievementItem(Map<String, Object?> j)
    : id = '${j['id']}',
      tier = '${j['tier']}',
      name = '${j['name']}',
      description = '${j['description']}',
      earned = j['earned'] == true,
      earnedAt = _time(j['earned_at']),
      hidden = j['hidden'] == true,
      progress = j['progress'] is Map
          ? AchievementProgress((j['progress']! as Map).cast<String, Object?>())
          : null;

  final String id;
  final String tier;
  final String name;
  final String description;
  final bool earned;
  final DateTime? earnedAt;

  /// The player hides it from the profile other accounts see.
  final bool hidden;
  final AchievementProgress? progress;
}

/// The stats and achievements endpoints (api/stats.py).
class StatsApi {
  StatsApi(this.session);
  final SiteSession session;

  Future<PlayerStatsData> stats() async =>
      PlayerStatsData(await session.call('GET', '/me/stats'));

  Future<PlayerStatsData> reset() async =>
      PlayerStatsData(await session.call('POST', '/me/stats/reset'));

  /// The whole catalogue in [lang] (`pt`, `en`, `de`, `zh-tw`).
  Future<List<AchievementItem>> achievements(String lang) async {
    final j = await session.call(
      'GET',
      '/me/achievements?lang=${Uri.encodeQueryComponent(lang)}',
    );
    final list = j['achievements'];
    return [
      if (list is List)
        for (final e in list)
          if (e is Map) AchievementItem(e.cast<String, Object?>()),
    ];
  }
}

/// `3 h 20 min` (or `45 min`) for a time in milliseconds.
String statDuration(Strings s, int ms) {
  final minutes = ms ~/ 60000;
  final h = minutes ~/ 60, m = minutes % 60;
  return h == 0
      ? s.t('stats.dur_min', {'m': m})
      : s.t('stats.dur_h_min', {'h': h, 'm': m});
}

/// A counter's value as the screen writes it.
String statValue(Strings s, String name, int v) =>
    name == 'time_played_ms' ? statDuration(s, v) : '$v';

class PlayerStatsScreen extends StatefulWidget {
  const PlayerStatsScreen({required this.session, super.key});
  final SiteSession session;

  @override
  State<PlayerStatsScreen> createState() => _PlayerStatsScreenState();
}

class _PlayerStatsScreenState extends State<PlayerStatsScreen> {
  late final StatsApi _api = StatsApi(widget.session);
  PlayerStatsData? _stats;
  bool _busy = false;
  String? _error;
  String? _ok;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final stats = await _api.stats();
      if (mounted) setState(() => _stats = stats);
    } on SiteException catch (e) {
      if (mounted) setState(() => _error = profileError(context.s, e));
    }
  }

  Future<void> _reset() async {
    final s = context.s;
    final yes = await confirm(
      context,
      title: s.t('stats.reset_title'),
      body: s.t('stats.reset_text'),
      yes: s.t('stats.reset_yes'),
    );
    if (!yes || !mounted || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
      _ok = null;
    });
    try {
      final stats = await _api.reset();
      if (!mounted) return;
      setState(() {
        _stats = stats;
        _ok = s.t('stats.reset_done');
      });
    } on Object catch (e) {
      if (mounted) setState(() => _error = profileError(context.s, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final st = _stats;
    return Scaffold(
      appBar: AppBar(title: Text(s.t('stats.title'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(s.t('stats.intro')),
          const SizedBox(height: 8),
          Notice(s.t('stats.self_note'), key: const Key('stats-self-note')),
          if (_error != null)
            Notice(
              _error!,
              kind: NoticeKind.error,
              key: const Key('stats-error'),
            ),
          if (_ok != null)
            Notice(_ok!, kind: NoticeKind.ok, key: const Key('stats-ok')),
          if (st == null && _error == null)
            const Center(child: CircularProgressIndicator())
          else if (st != null) ...[
            if (st.isEmpty)
              Text(s.t('stats.none'), key: const Key('stats-none')),
            const SizedBox(height: 4),
            for (final name in statCounters)
              ListTile(
                key: Key('stat-$name'),
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(s.t('stats.$name')),
                trailing: Text(
                  statValue(s, name, st[name]),
                  key: Key('stat-value-$name'),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            if (st.firstGameAt != null && st.lastGameAt != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  s.t('stats.span', {
                    'first': siteMoment(st.firstGameAt!),
                    'last': siteMoment(st.lastGameAt!),
                  }),
                  key: const Key('stats-span'),
                ),
              ),
            if (st.resetAt != null)
              Text(
                s.t('stats.reset_at', {'when': siteMoment(st.resetAt!)}),
                key: const Key('stats-reset-at'),
              ),
            const SizedBox(height: 12),
            Text(s.t('stats.kept')),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  key: const Key('stats-open-achievements'),
                  icon: const Icon(Icons.emoji_events_outlined),
                  label: Text(s.t('ach.open')),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          PlayerAchievementsScreen(session: widget.session),
                    ),
                  ),
                ),
                OutlinedButton(
                  key: const Key('stats-reset'),
                  onPressed: _busy ? null : _reset,
                  child: Text(s.t('stats.reset')),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class PlayerAchievementsScreen extends StatefulWidget {
  const PlayerAchievementsScreen({required this.session, super.key});
  final SiteSession session;

  @override
  State<PlayerAchievementsScreen> createState() =>
      _PlayerAchievementsScreenState();
}

class _PlayerAchievementsScreenState extends State<PlayerAchievementsScreen> {
  late final StatsApi _api = StatsApi(widget.session);
  late final ProfileApi _profile = ProfileApi(widget.session);
  List<AchievementItem>? _items;
  bool _busy = false;
  String? _error;
  String? _ok;
  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) return;
    _loaded = true;
    unawaited(_load(context.s.code));
  }

  Future<void> _load(String lang) async {
    try {
      final items = await _api.achievements(lang);
      if (mounted) setState(() => _items = items);
    } on SiteException catch (e) {
      if (mounted) setState(() => _error = profileError(context.s, e));
    }
  }

  /// Hides or shows one achievement on the profile: the profile's own list,
  /// sent whole.
  Future<void> _toggleHidden(AchievementItem item, bool hide) async {
    final items = _items;
    if (items == null || _busy) return;
    final hidden = {
      for (final i in items)
        if (i.hidden) i.id,
    };
    if (hide) {
      hidden.add(item.id);
    } else {
      hidden.remove(item.id);
    }
    final lang = context.s.code;
    setState(() {
      _busy = true;
      _error = null;
      _ok = null;
    });
    try {
      await _profile.patch({'hidden_achievements': hidden.toList()});
      final fresh = await _api.achievements(lang);
      if (!mounted) return;
      setState(() {
        _items = fresh;
        _ok = context.s.t('ach.saved');
      });
    } on Object catch (e) {
      if (mounted) setState(() => _error = profileError(context.s, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final items = _items;
    final earned = items?.where((i) => i.earned).length ?? 0;
    return Scaffold(
      appBar: AppBar(title: Text(s.t('ach.title'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(s.t('ach.intro')),
          const SizedBox(height: 8),
          if (_error != null)
            Notice(
              _error!,
              kind: NoticeKind.error,
              key: const Key('ach-error'),
            ),
          if (_ok != null)
            Notice(_ok!, kind: NoticeKind.ok, key: const Key('ach-ok')),
          if (items == null && _error == null)
            const Center(child: CircularProgressIndicator())
          else if (items != null) ...[
            Text(
              s.t('ach.count', {'earned': earned, 'total': items.length}),
              key: const Key('ach-count'),
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            for (final i in items) _tile(s, i),
          ],
        ],
      ),
    );
  }

  Widget _tile(Strings s, AchievementItem i) {
    final scheme = Theme.of(context).colorScheme;
    final tierColor = switch (i.tier) {
      'gold' => const Color(0xFFC9A227),
      'silver' => const Color(0xFF8A9199),
      _ => const Color(0xFFB0753A),
    };
    final p = i.progress;
    return Card(
      key: Key('ach-${i.id}'),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              i.earned ? Icons.emoji_events : Icons.lock_outline,
              color: i.earned ? tierColor : scheme.outline,
              semanticLabel: s.t('ach.tier.${i.tier}'),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    i.name,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  Text(i.description),
                  const SizedBox(height: 4),
                  if (i.earned && i.earnedAt != null)
                    Text(
                      s.t('ach.earned_on', {'when': siteMoment(i.earnedAt!)}),
                      key: Key('ach-earned-${i.id}'),
                    )
                  else if (p != null) ...[
                    LinearProgressIndicator(
                      key: Key('ach-bar-${i.id}'),
                      value: p.need == 0 ? 0 : p.have / p.need,
                    ),
                    Text(
                      s.t('ach.progress', {
                        'have': statValue(s, p.stat, p.have),
                        'need': statValue(s, p.stat, p.need),
                      }),
                    ),
                  ] else
                    Text(s.t('ach.locked')),
                  if (i.earned)
                    SwitchListTile(
                      key: Key('ach-hide-${i.id}'),
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      title: Text(s.t('ach.hide')),
                      value: i.hidden,
                      onChanged: _busy ? null : (v) => _toggleHidden(i, v),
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
