// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

/// "My games" (the sessions list): the game sessions this phone keeps (lib/session/), how
/// long it keeps them, a way to read or delete each, and the switch for
/// uploading a finished game's session to the player's account by itself (off
/// by default; never the track: RFC increment 10, PRF-16).
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../app.dart';
import '../l10n/strings.dart';
import '../site/session_upload.dart';
import '../storage/app_store.dart' show AppStore;
import '../site/site_screens.dart' show siteMoment;
import 'after_action_screen.dart';
import 'deploy_screen.dart';
import 'session_model.dart';
import 'session_store.dart';

class SessionsScreen extends StatefulWidget {
  const SessionsScreen({super.key});

  @override
  State<SessionsScreen> createState() => _SessionsScreenState();
}

class _SessionsScreenState extends State<SessionsScreen> {
  late final SessionStore store = context.services.sessions;
  late final SessionUploads uploads = context.services.uploads;
  late final AppStore appStore = context.services.store;
  var _keep = 0;
  var _auto = false;
  var _loaded = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    await store.load();
    final days = await store.keepDays();
    final auto = (await appStore.loadSettings()).autoUploadSessions;
    await uploads.load();
    if (mounted) {
      setState(() {
        _keep = days;
        _auto = auto;
        _loaded = true;
      });
    }
  }

  Future<void> _open(SessionSummary row) async {
    final session = await store.open(row.id);
    if (session == null || !mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => session.ended
            ? AfterActionScreen(session)
            : session.manual
            ? DeployScreen(resume: session)
            : DeployScreen.past(session),
      ),
    );
  }

  Future<void> _delete(SessionSummary row) async {
    final s = context.s;
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(s.t('sessions.delete_title')),
        content: Text(s.t('sessions.delete_text')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(s.t('common.cancel')),
          ),
          FilledButton(
            key: const Key('sessions-delete-yes'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(s.t('sessions.delete_yes')),
          ),
        ],
      ),
    );
    if (yes == true) await store.delete(row.id);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Scaffold(
      appBar: AppBar(title: Text(s.t('sessions.title'))),
      body: ListenableBuilder(
        listenable: Listenable.merge([store, uploads]),
        builder: (context, _) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(s.t('sessions.intro')),
            const SizedBox(height: 12),
            if (_loaded)
              DropdownButtonFormField<int>(
                key: const Key('sessions-keep'),
                initialValue: _keep,
                decoration: InputDecoration(
                  labelText: s.t('sessions.keep'),
                  helperText: s.t('sessions.keep_hint'),
                  helperMaxLines: 2,
                ),
                items: [
                  for (final d in sessionKeepChoices)
                    DropdownMenuItem(
                      value: d,
                      child: Text(s.t('sessions.keep_$d')),
                    ),
                ],
                onChanged: (d) async {
                  if (d == null) return;
                  setState(() => _keep = d);
                  await store.setKeepDays(d);
                },
              ),
            if (_loaded)
              SwitchListTile(
                key: const Key('sessions-auto-upload'),
                contentPadding: EdgeInsets.zero,
                title: Text(s.t('sessions.auto_upload')),
                subtitle: Text(s.t('sessions.auto_upload_hint')),
                value: _auto,
                onChanged: (on) async {
                  setState(() => _auto = on);
                  final settings = await appStore.loadSettings();
                  settings.autoUploadSessions = on;
                  await appStore.saveSettings(settings);
                },
              ),
            if (store.summaries.isEmpty) ...[
              const SizedBox(height: 16),
              Text(s.t('sessions.none'), key: const Key('sessions-none')),
            ],
            for (final row in store.summaries)
              Card(
                child: ListTile(
                  key: Key('session-${row.id}'),
                  title: Text(
                    row.gameName.isEmpty
                        ? s.t('sessions.untitled')
                        : row.gameName,
                  ),
                  subtitle: Text(
                    [
                      siteMoment(
                        DateTime.fromMillisecondsSinceEpoch(row.startedAtMs),
                      ),
                      s.t('deploy.counts', {
                        'recorded': row.recorded,
                        'self': row.self,
                      }),
                      if (row.manual) s.t('sessions.manual_tag'),
                      if (!row.ended) s.t('deploy.not_ended'),
                      if (uploads.stateOf(row.id).session ==
                          UploadPhase.uploaded)
                        s.t('sessions.uploaded')
                      else if (uploads.stateOf(row.id).session ==
                          UploadPhase.waiting)
                        s.t('sessions.upload_waiting'),
                    ].join('\n'),
                  ),
                  isThreeLine: true,
                  onTap: () => _open(row),
                  trailing: IconButton(
                    key: Key('session-delete-${row.id}'),
                    tooltip: s.t('sessions.delete'),
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => _delete(row),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
