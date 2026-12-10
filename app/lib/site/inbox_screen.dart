// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

/// The inbox of a site account (RFC 0000 increment 12, decision PRF-28): the
/// kudos the player received, the achievements earned and the leaderboards
/// published, as the site kept them for 90 days, with the kudos given and
/// received underneath. The in-app list is the source of truth; the local
/// notifications (lib/site/inbox_controller.dart) only point at it, and
/// nothing is announced while this screen is open. Opening it for the first
/// time asks once to allow notifications.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../app.dart';
import '../l10n/strings.dart';
import '../ui/widgets.dart';
import 'inbox_controller.dart';
import 'kudos_api.dart';
import 'profile_screen.dart' show profileError;
import 'site_client.dart';
import 'site_screens.dart' show siteMoment;

class InboxScreen extends StatefulWidget {
  const InboxScreen({required this.session, super.key});
  final SiteSession session;

  @override
  State<InboxScreen> createState() => _InboxScreenState();
}

class _InboxScreenState extends State<InboxScreen> {
  late final InboxApi _api = InboxApi(widget.session);
  late final InboxController _controller = context.services.inbox;
  Inbox? _inbox;
  MyKudos? _kudos;
  String? _error;
  bool _busy = false;
  bool _permissionOff = false;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _controller.viewing(true);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final lang = context.s.code;
    unawaited(_load(lang));
    unawaited(_permission());
  }

  @override
  void dispose() {
    _controller.viewing(false);
    super.dispose();
  }

  Future<void> _permission() async {
    final n = _controller.notifications;
    if (n == null) return;
    final ok = await _controller.askPermissionOnce();
    if (mounted && !ok) setState(() => _permissionOff = true);
  }

  Future<void> _load(String lang) async {
    try {
      final inbox = await _api.list(lang);
      _controller.setUnread(widget.session.site, inbox.unread);
      final kudos = await KudosApi(widget.session).mine();
      if (!mounted) return;
      setState(() {
        _inbox = inbox;
        _kudos = kudos;
        _error = null;
      });
    } on SiteException catch (e) {
      if (mounted) setState(() => _error = profileError(context.s, e));
    }
  }

  Future<void> _markAll() async {
    if (_busy) return;
    final lang = context.s.code;
    setState(() => _busy = true);
    try {
      await _api.markRead();
      await _load(lang);
    } on SiteException catch (e) {
      if (mounted) setState(() => _error = profileError(context.s, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _markOne(InboxItem item) async {
    if (!item.unread) return;
    final lang = context.s.code;
    try {
      await _api.markRead([item.id]);
      await _load(lang);
    } on SiteException catch (e) {
      if (mounted) setState(() => _error = profileError(context.s, e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final inbox = _inbox;
    final hint = TextStyle(color: Theme.of(context).hintColor);
    return Scaffold(
      appBar: AppBar(
        title: Text(s.t('inbox.title')),
        actions: [
          IconButton(
            key: const Key('inbox-refresh'),
            icon: const Icon(Icons.refresh),
            tooltip: s.t('inbox.refresh'),
            onPressed: () => unawaited(_load(s.code)),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(s.t('inbox.intro')),
          if (_permissionOff) ...[
            const SizedBox(height: 8),
            Notice(s.t('inbox.perm_off'), key: const Key('inbox-perm-off')),
          ],
          const SizedBox(height: 8),
          if (_error != null)
            Notice(
              _error!,
              kind: NoticeKind.error,
              key: const Key('inbox-error'),
            ),
          if (inbox == null && _error == null)
            const Center(child: CircularProgressIndicator())
          else if (inbox != null) ...[
            Row(
              children: [
                Expanded(
                  child: Text(
                    s.t('inbox.unread', {'n': inbox.unread}),
                    key: const Key('inbox-unread'),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                if (inbox.unread > 0)
                  TextButton(
                    key: const Key('inbox-mark-all'),
                    onPressed: _busy ? null : _markAll,
                    child: Text(s.t('inbox.mark_all')),
                  ),
              ],
            ),
            if (inbox.items.isEmpty)
              Text(s.t('inbox.none'), key: const Key('inbox-none')),
            for (final i in inbox.items) _tile(s, i, hint),
            if (_kudos != null) ..._kudosSection(s, _kudos!, hint),
          ],
        ],
      ),
    );
  }

  Widget _tile(Strings s, InboxItem i, TextStyle hint) {
    final icon = switch (i.kind) {
      InboxKind.kudosReceived => Icons.thumb_up_outlined,
      InboxKind.achievementEarned => Icons.emoji_events_outlined,
      InboxKind.leaderboardPublished => Icons.leaderboard_outlined,
      InboxKind.other => Icons.notifications_none,
    };
    return Card(
      key: Key('inbox-${i.id}'),
      child: ListTile(
        leading: Icon(icon),
        title: Text(
          inboxSentence(s, i),
          style: TextStyle(
            fontWeight: i.unread ? FontWeight.w700 : FontWeight.normal,
          ),
        ),
        subtitle: i.createdAt == null
            ? null
            : Text(siteMoment(i.createdAt!.toLocal()), style: hint),
        trailing: i.unread
            ? Icon(
                Icons.circle,
                size: 10,
                color: Theme.of(context).colorScheme.primary,
                semanticLabel: s.t('inbox.unread', {'n': 1}),
              )
            : null,
        onTap: () => _markOne(i),
      ),
    );
  }

  List<Widget> _kudosSection(Strings s, MyKudos k, TextStyle hint) => [
    const SizedBox(height: 16),
    SectionTitle(s.t('inbox.kudos_title')),
    Text(
      '${s.t('inbox.kudos_received', {'n': k.received.length})} · '
      '${s.t('inbox.kudos_given', {'n': k.given.length})}',
      key: const Key('inbox-kudos-counts'),
    ),
    for (final i in k.received) _kudosTile(s, i, hint),
  ];

  Widget _kudosTile(Strings s, KudosItem i, TextStyle hint) {
    final who = i.callSign ?? s.t('inbox.kudos_unknown');
    final game = i.game?.name;
    return ListTile(
      key: Key('inbox-kudos-${i.id}'),
      dense: true,
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.thumb_up_outlined, size: 18),
      title: Text(s.t('inbox.kudos_from', {'name': who})),
      subtitle: Text(
        [
          if (game != null) s.t('inbox.kudos_game', {'game': game}),
          if (i.createdAt != null) siteMoment(i.createdAt!.toLocal()),
        ].join(' · '),
        style: hint,
      ),
    );
  }
}
