// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

/// Kudos for the players of a game (RFC 0000 increment 12, decisions PRF-27,
/// KUD-*), reached from the "My account" block of the after-action view.
///
/// The server lists the accounts that played the same recorded game, have a
/// call sign and accept kudos; the phone shows them with a thumbs-up button
/// each. No text: nothing to write, nothing to moderate. Who may get kudos,
/// the 7-day window and the once-per-person-and-game limit are the server's;
/// the screen shows its answers in words. Players without an account, or
/// who turned kudos off, are never listed or hinted at.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../ui/widgets.dart';
import 'kudos_api.dart';
import 'profile_screen.dart' show profileError;
import 'session_upload.dart';
import 'site_client.dart';
import 'site_screens.dart' show siteMoment;

/// The words for a refusal of the kudos endpoints.
String kudosError(Strings s, Object e) {
  if (e is SiteException) {
    if (e.offline) return s.t('site.err.offline');
    if (e.loginRequired) return s.t('kudos.need_login');
    return s.tOr('kudos.e.${e.code}', profileError(s, e));
  }
  return s.t('site.error', {'error': '$e'});
}

enum _Phase { loading, noSession, noGame, ready, failed }

class KudosScreen extends StatefulWidget {
  const KudosScreen({
    required this.uploads,
    required this.sessionId,
    super.key,
  });
  final SessionUploads uploads;

  /// The phone's id of the game session.
  final String sessionId;

  @override
  State<KudosScreen> createState() => _KudosScreenState();
}

class _KudosScreenState extends State<KudosScreen> {
  _Phase _phase = _Phase.loading;
  KudosTarget? _target;
  KudosCandidates? _data;
  List<KudosCandidate> _list = const [];
  String? _error;
  String? _ok;
  final _busy = <String>{};

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    setState(() {
      _phase = _Phase.loading;
      _error = null;
    });
    try {
      final target = await widget.uploads.kudosTarget(widget.sessionId);
      if (!mounted) return;
      if (target == null) {
        final st = widget.uploads.stateOf(widget.sessionId);
        setState(() => _phase = st.uploaded ? _Phase.noGame : _Phase.noSession);
        return;
      }
      _target = target;
      final data = await KudosApi(target.session).candidates(target.gameId);
      if (!mounted) return;
      setState(() {
        _data = data;
        _list = data.candidates;
        _phase = _Phase.ready;
      });
    } on Object catch (e) {
      if (!mounted) return;
      setState(() {
        _error = kudosError(context.s, e);
        _phase = _Phase.failed;
      });
    }
  }

  Future<void> _give(KudosCandidate c) async {
    final target = _target;
    if (target == null || _busy.contains(c.userId)) return;
    final s = context.s;
    setState(() {
      _busy.add(c.userId);
      _error = null;
      _ok = null;
    });
    try {
      await KudosApi(target.session).give(target.gameId, c.userId);
      if (!mounted) return;
      setState(() {
        _list = [for (final x in _list) x.userId == c.userId ? x.asGiven() : x];
        _ok = s.t('kudos.given_ok', {'name': c.callSign});
      });
    } on Object catch (e) {
      if (!mounted) return;
      setState(() => _error = kudosError(s, e));
      if (e is SiteException && e.code == 'kudos_window_closed') {
        unawaited(_load());
      }
    } finally {
      if (mounted) setState(() => _busy.remove(c.userId));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final hint = TextStyle(color: Theme.of(context).hintColor);
    final data = _data;
    return Scaffold(
      appBar: AppBar(title: Text(s.t('kudos.title'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(s.t('kudos.intro')),
          const SizedBox(height: 4),
          Text(s.t('kudos.privacy'), style: hint),
          const SizedBox(height: 12),
          if (_error != null)
            Notice(
              _error!,
              kind: NoticeKind.error,
              key: const Key('kudos-error'),
            ),
          if (_ok != null)
            Notice(_ok!, kind: NoticeKind.ok, key: const Key('kudos-ok')),
          ...switch (_phase) {
            _Phase.loading => [
              const Center(child: CircularProgressIndicator()),
            ],
            _Phase.noSession => [
              Text(s.t('kudos.not_uploaded'), key: const Key('kudos-state')),
            ],
            _Phase.noGame => [
              Text(s.t('kudos.no_game'), key: const Key('kudos-state')),
              const SizedBox(height: 8),
              OutlinedButton(
                key: const Key('kudos-retry'),
                onPressed: _load,
                child: Text(s.t('kudos.retry')),
              ),
            ],
            _Phase.failed => [
              OutlinedButton(
                key: const Key('kudos-retry'),
                onPressed: _load,
                child: Text(s.t('kudos.retry')),
              ),
            ],
            _Phase.ready => [
              if (data != null && !data.open)
                Text(s.t('kudos.closed'), key: const Key('kudos-state'))
              else if (data?.windowEndsAt != null)
                Text(
                  s.t('kudos.window', {
                    'when': siteMoment(data!.windowEndsAt!.toLocal()),
                  }),
                  key: const Key('kudos-window'),
                ),
              const SizedBox(height: 8),
              if (_list.isEmpty)
                Text(s.t('kudos.none'), key: const Key('kudos-none')),
              for (final c in _list) _tile(s, c, data),
            ],
          },
        ],
      ),
    );
  }

  Widget _tile(Strings s, KudosCandidate c, KudosCandidates? data) {
    final canGive = data != null && data.open && data.canGive;
    return Card(
      key: Key('kudos-${c.userId}'),
      child: ListTile(
        title: Text(c.callSign),
        trailing: c.given
            ? Chip(
                key: Key('kudos-given-${c.userId}'),
                avatar: const Icon(Icons.thumb_up, size: 16),
                label: Text(s.t('kudos.given')),
              )
            : IconButton(
                key: Key('kudos-give-${c.userId}'),
                icon: const Icon(Icons.thumb_up_outlined),
                tooltip: s.t('kudos.give', {'name': c.callSign}),
                onPressed: canGive && !_busy.contains(c.userId)
                    ? () => _give(c)
                    : null,
              ),
      ),
    );
  }
}
