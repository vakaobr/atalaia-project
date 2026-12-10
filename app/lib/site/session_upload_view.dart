// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

/// The "My account" block of the after-action view (draft RFC "player
/// profile, game session and after-action", increment 10; decisions PRF-16,
/// PRF-21, UPL-*): the two buttons that send a finished game to the player's
/// account on a site server, and what became of them.
///
/// * **Upload to my account** queues the session (summary, the player's own
///   entries, the recorded events as the phone saw them); it works offline
///   and goes when the site answers ("waiting to upload").
/// * **Upload my track** is a separate button, shown only when the session has
///   a track and enabled only once the session is on the account. It asks
///   first, and it is the only way a track leaves the phone for the account.
/// * **Give kudos** (once the session is on the account) opens the kudos
///   screen for the players of the same recorded game (increment 12).
/// * **Remove from my account** deletes the site's copy; the phone's stays.
///
/// Nothing here talks to a controller.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../app.dart';
import '../l10n/strings.dart';
import '../session/session_model.dart';
import '../ui/widgets.dart';
import 'kudos_screen.dart';
import 'session_upload.dart';
import 'site_client.dart';
import 'site_screens.dart' show siteMoment;

class UploadSection extends StatefulWidget {
  const UploadSection(this.session, {super.key});
  final GameSession session;

  @override
  State<UploadSection> createState() => _UploadSectionState();
}

class _UploadSectionState extends State<UploadSection> {
  late final SessionUploads _uploads = context.services.uploads;

  @override
  void initState() {
    super.initState();
    unawaited(_uploads.load());
  }

  String _when(int ms) => siteMoment(DateTime.fromMillisecondsSinceEpoch(ms));

  void _say(String key) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.s.t(key))));

  Future<void> _upload() async {
    final r = await _uploads.enqueueSession(widget.session.id);
    if (!mounted) return;
    if (r == EnqueueResult.noAccount) _say('upload.need_account');
  }

  Future<void> _uploadTrack() async {
    final s = context.s;
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(s.t('upload.track_confirm_title')),
        content: Text(s.t('upload.track_confirm_text')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(s.t('common.cancel')),
          ),
          FilledButton(
            key: const Key('aar-track-upload-yes'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(s.t('upload.track_confirm_yes')),
          ),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    await _uploads.enqueueTrack(widget.session.id);
  }

  Future<void> _remove({required bool trackOnly}) async {
    final s = context.s;
    if (!trackOnly) {
      final yes = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(s.t('upload.remove_title')),
          content: Text(s.t('upload.remove_text')),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(s.t('common.cancel')),
            ),
            FilledButton(
              key: const Key('aar-upload-remove-yes'),
              onPressed: () => Navigator.pop(context, true),
              child: Text(s.t('upload.remove_yes')),
            ),
          ],
        ),
      );
      if (yes != true || !mounted) return;
    }
    try {
      if (trackOnly) {
        await _uploads.removeTrack(widget.session.id);
      } else {
        await _uploads.removeFromAccount(widget.session.id);
      }
    } on SiteException {
      if (mounted) _say('upload.remove_failed');
    }
  }

  String _reason(Strings s, String? code) {
    final c = code ?? 'other';
    return s.tOr('upload.e.$c', s.t('upload.e.other', {'code': c}), {
      'code': c,
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final theme = Theme.of(context);
    final session = widget.session;
    return ListenableBuilder(
      listenable: _uploads,
      builder: (context, _) {
        final st = _uploads.stateOf(session.id);
        final hint = TextStyle(color: theme.hintColor);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionTitle(s.t('upload.title')),
            Text(s.t('upload.intro'), style: hint),
            const SizedBox(height: 8),
            if (st.session == UploadPhase.uploaded) ...[
              Text(
                s.t('upload.done', {'when': _when(st.uploadedAtMs ?? 0)}),
                key: const Key('aar-upload-status'),
              ),
              Text(
                st.matched ? s.t('upload.matched') : s.t('upload.not_matched'),
                key: const Key('aar-upload-match'),
                style: hint,
              ),
              if (st.expiresAt != null)
                Text(
                  s.t('upload.expires', {
                    'when': siteMoment(DateTime.parse(st.expiresAt!).toLocal()),
                  }),
                  style: hint,
                ),
            ] else if (st.session == UploadPhase.waiting)
              Text(
                st.needsLogin
                    ? s.t('upload.need_login')
                    : s.t('upload.waiting'),
                key: const Key('aar-upload-status'),
              )
            else if (st.session == UploadPhase.failed)
              Text(
                s.t('upload.failed', {'reason': _reason(s, st.error)}),
                key: const Key('aar-upload-status'),
              ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (st.session == UploadPhase.waiting)
                  OutlinedButton.icon(
                    key: const Key('aar-upload-retry'),
                    icon: const Icon(Icons.refresh),
                    label: Text(s.t('upload.retry')),
                    onPressed: () => unawaited(
                      st.needsLogin
                          ? _uploads.resume()
                          : _uploads.flush(force: true),
                    ),
                  )
                else if (st.session != UploadPhase.uploaded)
                  FilledButton.icon(
                    key: const Key('aar-upload'),
                    icon: const Icon(Icons.cloud_upload_outlined),
                    label: Text(s.t('upload.button')),
                    onPressed: _upload,
                  )
                else
                  OutlinedButton.icon(
                    key: const Key('aar-upload-remove'),
                    icon: const Icon(Icons.cloud_off_outlined),
                    label: Text(s.t('upload.remove')),
                    onPressed: () => _remove(trackOnly: false),
                  ),
                if (st.session == UploadPhase.uploaded)
                  FilledButton.tonalIcon(
                    key: const Key('aar-kudos'),
                    icon: const Icon(Icons.thumb_up_outlined),
                    label: Text(s.t('kudos.open')),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => KudosScreen(
                          uploads: _uploads,
                          sessionId: session.id,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            if (session.hasTrack) ...[
              const SizedBox(height: 12),
              Text(s.t('upload.track_hint'), style: hint),
              const SizedBox(height: 8),
              if (st.track == UploadPhase.uploaded) ...[
                Text(
                  s.t('upload.track_done', {
                    'when': _when(st.trackUploadedAtMs ?? 0),
                  }),
                  key: const Key('aar-track-status'),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  key: const Key('aar-track-remove'),
                  icon: const Icon(Icons.location_off_outlined),
                  label: Text(s.t('upload.track_remove')),
                  onPressed: () => _remove(trackOnly: true),
                ),
              ] else if (st.track == UploadPhase.waiting) ...[
                Text(
                  s.t('upload.track_waiting'),
                  key: const Key('aar-track-status'),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  key: const Key('aar-track-retry'),
                  icon: const Icon(Icons.refresh),
                  label: Text(s.t('upload.retry')),
                  onPressed: () => unawaited(
                    st.needsLogin
                        ? _uploads.resume()
                        : _uploads.flush(force: true),
                  ),
                ),
              ] else ...[
                if (st.track == UploadPhase.failed)
                  Text(
                    s.t('upload.failed', {'reason': _reason(s, st.trackError)}),
                    key: const Key('aar-track-status'),
                  ),
                if (!st.uploaded) Text(s.t('upload.track_after'), style: hint),
                const SizedBox(height: 8),
                FilledButton.tonalIcon(
                  key: const Key('aar-upload-track'),
                  icon: const Icon(Icons.route_outlined),
                  label: Text(s.t('upload.track_button')),
                  onPressed: st.uploaded ? _uploadTrack : null,
                ),
              ],
            ],
          ],
        );
      },
    );
  }
}
