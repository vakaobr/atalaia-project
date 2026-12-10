// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

/// Polling the site inbox while the app is open, and the local notification
/// for what is new (RFC 0000 increment 12, decision PRF-28).
///
/// There is no push: no FCM, no APNs, no key on a site server. While the app
/// runs (and is signed in to a site) it asks every site it is signed in to for
/// the inbox every 15 minutes, keeps the unread count for the badge and shows
/// a local notification for each item it has not announced before. It never
/// announces one while the inbox screen is open (the screen shows it), and
/// remembers what it announced (item ids, never a name) so a restart does not
/// repeat it. The in-app inbox is the source of truth; the notification only
/// points at it. A site that does not answer is skipped without a message.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../l10n/strings.dart';
import '../platform/local_notifications.dart';
import '../storage/app_store.dart';
import 'kudos_api.dart';
import 'site_client.dart';

/// How often the app looks, while it is open (the RFC: every 15 minutes).
const inboxPollInterval = Duration(minutes: 15);

/// The sentence for one inbox item, in the app's language.
String inboxSentence(Strings s, InboxItem item) {
  final name = item.name;
  return switch (item.kind) {
    InboxKind.kudosReceived =>
      name == null
          ? s.t('inbox.kind.kudos_received_anon')
          : s.t('inbox.kind.kudos_received', {'name': name}),
    InboxKind.achievementEarned => s.t('inbox.kind.achievement_earned', {
      'name': name ?? '',
    }),
    InboxKind.leaderboardPublished => s.t('inbox.kind.leaderboard_published', {
      'name': name ?? '',
    }),
    InboxKind.other => s.t('inbox.kind.other'),
  };
}

class InboxController extends ChangeNotifier {
  InboxController(
    this.store,
    this.sites,
    this.notifications, {
    this.interval = inboxPollInterval,
  });

  static const _list = 'inbox_state';
  static const _maxRemembered = 200;
  static const _maxShown = 3;

  final AppStore store;
  final SiteSessions sites;
  final LocalNotifications? notifications;
  final Duration interval;

  Strings Function()? _strings;
  Timer? _timer;
  var _viewing = 0;
  var _loaded = false;
  var _asked = false;
  var _disposed = false;
  final _notified = <String>[];
  final _unread = <String, int>{};
  Future<void>? _polling;

  /// Unread items over every site the phone is signed in to.
  int get unread => _unread.values.fold(0, (a, b) => a + b);

  /// Starts the polling (once; [strings] is read at each notification, so a
  /// change of language is followed).
  void start(Strings Function() strings) {
    _strings = strings;
    if (_timer != null || _disposed) return;
    _timer = Timer.periodic(interval, (_) => unawaited(poll()));
    unawaited(poll());
  }

  /// Stops it (the app closes).
  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  /// The inbox screen opens or closes: while it is open nothing is announced.
  void viewing(bool open) {
    _viewing = (_viewing + (open ? 1 : -1)).clamp(0, 1 << 20);
  }

  /// The screen read the inbox of [site] itself: the badge follows.
  void setUnread(Uri site, int n) {
    _unread['$site'] = n;
    if (!_disposed) notifyListeners();
  }

  Future<void> _load() async {
    if (_loaded) return;
    _loaded = true;
    final rows = await store.loadList(_list);
    final j = rows.isEmpty ? <String, Object?>{} : rows.first;
    _asked = j['asked'] == true;
    final ids = j['notified'];
    if (ids is List) _notified.addAll(ids.whereType<String>());
  }

  Future<void> _save() => store.saveList(_list, [
    {
      'asked': _asked,
      'notified': [..._notified],
    },
  ]);

  /// Asks the person once (when the inbox is first opened) to allow
  /// notifications; true when they are allowed. Without a plugin: false.
  Future<bool> askPermissionOnce() async {
    await _load();
    final n = notifications;
    if (n == null) return false;
    if (_asked) return true;
    _asked = true;
    await _save();
    return n.requestPermission();
  }

  /// One look at every site now. One at a time.
  Future<void> poll() {
    final running = _polling;
    if (running != null) return running;
    return _polling = _poll().whenComplete(() => _polling = null);
  }

  Future<void> _poll() async {
    await _load();
    final signed = await sites.accounts.loggedIn();
    _unread.removeWhere((site, _) => !signed.contains(site));
    final lang = (_strings?.call() ?? const Strings(AppLanguage.en)).code;
    for (final site in signed) {
      if (_disposed) return;
      try {
        final inbox = await InboxApi(sites.of(Uri.parse(site))).list(lang);
        _unread[site] = inbox.unread;
        await _announce(site, inbox);
      } on SiteException {
        // offline, or signed out meanwhile: nothing to say, the next look tries again
      }
    }
    if (!_disposed) notifyListeners();
  }

  Future<void> _announce(String site, Inbox inbox) async {
    final fresh = [
      for (final i in inbox.items)
        if (i.unread && !_notified.contains('$site|${i.id}')) i,
    ];
    if (fresh.isEmpty) return;
    for (final i in fresh) {
      _notified.add('$site|${i.id}');
    }
    if (_notified.length > _maxRemembered) {
      _notified.removeRange(0, _notified.length - _maxRemembered);
    }
    await _save();
    final n = notifications;
    final strings = _strings?.call();
    if (_viewing > 0 || n == null || strings == null) return;
    final title = strings.t('inbox.notify_title');
    if (fresh.length > _maxShown) {
      await n.show(
        id: site.hashCode,
        title: title,
        text: strings.t('inbox.notify_many', {'n': fresh.length}),
      );
      return;
    }
    for (final i in fresh) {
      await n.show(
        id: '$site|${i.id}'.hashCode,
        title: title,
        text: inboxSentence(strings, i),
      );
    }
  }

  @override
  void dispose() {
    _disposed = true;
    stop();
    super.dispose();
  }
}
