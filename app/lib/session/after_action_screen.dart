// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

/// The after-action view (draft RFC "player profile, game session and
/// after-action", increment 6; decision PRF-18, AAR-*): what a finished
/// session says, on the phone, from the session file alone. It is shown when
/// a session ends (inside the deploy screen) and later from "My games"
/// ([AfterActionScreen]).
///
/// * the summary: field, game, mode, time played, the team's result from the
///   stream's final totals, the recorded counts and, marked apart, the
///   self-reported counts;
/// * the timeline: recorded events and self-reported entries on one time axis
///   ([mergeTimeline]);
/// * a link to the account's history of the game, only when the site server
///   already has it.
///
/// * for an ended session, the share card (a PNG) and the GPX and CSV
///   exports through the system share sheet (share_card.dart,
///   session_export.dart): the only way anything leaves the phone from here.
///
/// The player's own track (increment 5) is drawn by [TrackSection] and its
/// beacon and room changes join the timeline through [mergeTimeline]'s
/// `extra` ([trackTimeline]); no heart rate yet (health is held):
/// [AfterActionView.extraSections] is where it goes.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../app.dart';
import '../branding/branded.dart' show teamLabel;
import '../branding/field_branding.dart';
import '../l10n/strings.dart';
import '../prop/game_timer.dart';
import '../site/session_upload_view.dart';
import '../ui/widgets.dart';
import 'after_action.dart';
import 'deploy_screen.dart' show EntryTile;
import 'session_model.dart';
import 'share_card.dart';
import 'track_view.dart';

/// The after-action of one session as a page, from "My games".
class AfterActionScreen extends StatelessWidget {
  const AfterActionScreen(this.session, {this.findHistory, super.key});
  final GameSession session;

  /// The page of the account's copy of the game, or null (tests give one).
  final Future<WidgetBuilder?> Function(GameSession session)? findHistory;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(context.s.t('aar.title'))),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Notice(context.s.t('deploy.private')),
        AfterActionView(session, findHistory: findHistory),
      ],
    ),
  );
}

/// The summary, the timeline and the history link, to put in a list.
class AfterActionView extends StatefulWidget {
  const AfterActionView(
    this.session, {
    this.teams = TeamBranding.none,
    this.findHistory,
    this.findCallSign,
    this.extraSections = const [],
    super.key,
  });
  final GameSession session;
  final TeamBranding teams;
  final Future<WidgetBuilder?> Function(GameSession session)? findHistory;

  /// The signed-in account's call sign for the share card (tests give one).
  final Future<String?> Function()? findCallSign;

  /// Sections a later increment adds between the summary and the timeline
  /// (the map on the kept plan), each a titled block of its own.
  final List<Widget> extraSections;

  @override
  State<AfterActionView> createState() => _AfterActionViewState();
}

class _AfterActionViewState extends State<AfterActionView> {
  WidgetBuilder? _history;
  String? _fieldName;
  FieldBranding? _branding;
  String? _callSign;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final session = widget.session;
    final services = context.services;
    final fid = session.fieldId;
    if (fid != null) {
      final f = await services.trust.known(fid);
      if (mounted && f != null) setState(() => _fieldName = f.fieldName);
      try {
        final b = await services.branding.cached(fid);
        if (mounted && b != null) setState(() => _branding = b);
      } on Object {
        // the card then has no logo: no branding is not an error
      }
    }
    if (session.ended) {
      try {
        final cs = await (widget.findCallSign ?? services.callSignFor)();
        if (mounted && cs != null) setState(() => _callSign = cs);
      } on Object {
        // the card then has no call sign
      }
    }
    if (!session.ended || session.manual || session.fieldId == null) return;
    WidgetBuilder? link;
    try {
      link = await (widget.findHistory ?? services.historyLinkFor)(session);
    } on Object {
      link = null; // no link is better than an error
    }
    if (mounted && link != null) setState(() => _history = link);
  }

  Widget _row(String label, String value, {Key? key}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 120,
          child: Text(
            label,
            style: TextStyle(color: Theme.of(context).hintColor),
          ),
        ),
        Expanded(child: Text(value, key: key)),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final theme = Theme.of(context);
    final session = widget.session;
    final mode = session.modeId;
    final totals = session.totals;
    final team = session.team;
    final counts = recordedCounts(session);
    final mine = selfCounts(session);
    final played = timePlayed(session);
    final timeline = mergeTimeline(session, extra: trackTimeline(session));
    final teamNames = <String>[...?totals?.keys]
      ..sort((a, b) => (totals![b] ?? 0).compareTo(totals[a] ?? 0));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          session.gameName.isEmpty
              ? s.t('sessions.untitled')
              : session.gameName,
          key: const Key('aar-game'),
          style: theme.textTheme.headlineMedium,
        ),
        Chip(
          key: const Key('aar-ended'),
          label: Text(
            session.ended ? s.t('deploy.ended') : s.t('deploy.not_ended'),
          ),
        ),
        const SizedBox(height: 8),
        if (_fieldName != null)
          _row(s.t('aar.field'), _fieldName!, key: const Key('aar-field')),
        if (mode != null)
          _row(
            s.t('aar.mode'),
            s.tOr('mode.$mode', modeFallback(mode)),
            key: const Key('aar-mode'),
          ),
        _row(
          s.t('aar.played'),
          clockText(played.inMilliseconds),
          key: const Key('aar-played'),
        ),
        if (session.kit != null)
          _row(
            s.t('deploy.kit_replica'),
            session.kit!.loadoutName == null
                ? session.kit!.replicaName
                : '${session.kit!.replicaName} (${session.kit!.loadoutName})',
            key: const Key('aar-kit'),
          ),
        SectionTitle(s.t('aar.result')),
        if (totals == null || totals.isEmpty)
          Text(s.t('aar.no_result'), key: const Key('aar-no-result'))
        else ...[
          for (final t in teamNames)
            ListTile(
              key: Key('aar-score-$t'),
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Text(
                teamLabel(s, widget.teams, t),
                style: t == team
                    ? const TextStyle(fontWeight: FontWeight.w700)
                    : null,
              ),
              trailing: Text(
                '${totals[t]}',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          if (team != null)
            Text(
              s.t('aar.result_you', {'team': teamLabel(s, widget.teams, team)}),
              key: const Key('aar-team'),
              style: TextStyle(color: theme.hintColor),
            ),
        ],
        SectionTitle(s.t('aar.recorded')),
        if (session.manual)
          Text(s.t('deploy.empty'), key: const Key('aar-recorded-none'))
        else if (!counts.any && session.recorded.isEmpty)
          Text(s.t('deploy.empty'), key: const Key('aar-recorded-none'))
        else
          Wrap(
            key: const Key('aar-recorded'),
            spacing: 8,
            runSpacing: 4,
            children: [
              _chip(s.t('aar.respawns'), counts.respawns, 'respawns'),
              _chip(s.t('aar.heals'), counts.heals, 'heals'),
              _chip(s.t('aar.tags'), counts.tags, 'tags'),
              _chip(s.t('aar.money'), counts.money, 'money'),
            ],
          ),
        SectionTitle(s.t('aar.self')),
        Text(s.t('aar.self_note'), style: TextStyle(color: theme.hintColor)),
        const SizedBox(height: 8),
        if (mine.isEmpty)
          Text(s.t('deploy.empty'), key: const Key('aar-self-none'))
        else
          Wrap(
            key: const Key('aar-self'),
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final e in mine.entries)
                Chip(
                  key: Key('aar-self-${e.key}'),
                  avatar: const Icon(Icons.back_hand_outlined, size: 16),
                  label: Text('${s.t('deploy.self.${e.key}')}: ${e.value}'),
                  shape: const StadiumBorder(),
                  backgroundColor: theme.colorScheme.surface,
                ),
            ],
          ),
        if (session.hasTrack || session.trackOn)
          TrackSection(
            session,
            onDelete: session.hasTrack ? _deleteTrack : null,
            teams: widget.teams.teams.keys.toList(),
          ),
        ...widget.extraSections,
        if (_history != null) ...[
          const SizedBox(height: 16),
          OutlinedButton.icon(
            key: const Key('aar-history'),
            icon: const Icon(Icons.history),
            label: Text(s.t('aar.history')),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(builder: _history!),
            ),
          ),
        ],
        if (session.ended)
          ShareButtons(
            session,
            fieldName: _fieldName,
            logo: _branding?.logo?.bytes,
            accent: _branding?.accent,
            teams: widget.teams,
            track: session.trackPoints,
            callSign: _callSign,
          ),
        if (session.ended) UploadSection(session),
        SectionTitle(s.t('deploy.timeline')),
        Text(
          s.t('aar.timeline_hint'),
          style: TextStyle(color: theme.hintColor),
        ),
        const SizedBox(height: 4),
        if (timeline.isEmpty)
          Text(s.t('deploy.empty'), key: const Key('aar-empty'))
        else
          for (var i = 0; i < timeline.length; i++)
            if (timeline[i].entry case final e?)
              EntryTile(key: Key('aar-entry-$i'), entry: e, teams: widget.teams)
            else if (timeline[i].point case final p?)
              _positionTile(i, p, s),
      ],
    );
  }

  /// A change of beacon or room on the player's own track.
  Widget _positionTile(int i, TrackPoint p, Strings s) {
    final time = DateTime.fromMillisecondsSinceEpoch(p.tMs);
    String two(int n) => n.toString().padLeft(2, '0');
    return ListTile(
      key: Key('aar-position-$i'),
      dense: true,
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.place_outlined, size: 20),
      title: Text(
        p.room != null
            ? s.t('aar.track_room', {'room': p.room})
            : s.t('aar.track_beacon', {'id': p.beaconId}),
      ),
      trailing: Text(
        '${two(time.hour)}:${two(time.minute)}:${two(time.second)}',
      ),
    );
  }

  /// The player's button: the track leaves the session on the phone.
  Future<void> _deleteTrack() async {
    final s = context.s;
    final services = context.services;
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(s.t('aar.track_delete')),
        content: Text(s.t('aar.track_delete_text')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(s.t('common.cancel')),
          ),
          FilledButton(
            key: const Key('aar-track-delete-yes'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(s.t('aar.track_delete_yes')),
          ),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    widget.session.clearTrack();
    await services.sessions.save(widget.session);
    if (mounted) setState(() {});
  }

  Widget _chip(String label, int n, String id) => Chip(
    key: Key('aar-count-$id'),
    avatar: const Icon(Icons.sensors, size: 16),
    label: Text('$label: $n'),
  );
}
