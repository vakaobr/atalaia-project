// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

/// The deploy screen (draft RFC "player profile, game session and
/// after-action", increment 2; decisions PRF-1, PRF-10, PRF-13, PRF-14,
/// DEP-*): the player's own page during a game. It shows the game clock, the
/// team and lives, the replica and loadout from the arsenal, large buttons
/// for self-reported entries (hit, respawned, healed, a kill claimed, a note)
/// and one timeline in which what the game recorded and what the player
/// reported are drawn differently: a box icon and a solid bar for recorded,
/// a hand icon, a dashed frame and the word "self-reported" for the player's
/// own (PRF-1).
///
/// The screen sends nothing to the controller (PRF-13): it takes no client,
/// only a [SessionRecorder], which reads the feed and writes to the phone.
///
/// Recording with the phone locked is the Android foreground service the
/// player view already starts (position sharing and the buzzes use it; PRF-14);
/// on iOS the session records only while the app is on screen.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../app.dart';
import '../arsenal/arsenal_screen.dart' show arsenalName;
import '../branding/field_branding.dart';
import '../l10n/strings.dart';
import '../position/field_bounds.dart' show FieldBounds;
import '../position/track_recorder.dart';
import '../position/track_switch.dart';
import '../platform/platform_check.dart';
import '../player/field_feed.dart';
import '../branding/branded.dart' show teamLabel;
import '../player/player_screens.dart' show eventText;
import '../prop/game_timer.dart';
import '../ui/widgets.dart';
import 'after_action_screen.dart';
import 'session_model.dart';
import 'session_recorder.dart';
import 'session_timer.dart';

String _two(int v) => v.toString().padLeft(2, '0');

/// The phone's time of an entry (local, hh:mm:ss).
String entryClock(int atMs) {
  final t = DateTime.fromMillisecondsSinceEpoch(atMs).toLocal();
  return '${_two(t.hour)}:${_two(t.minute)}:${_two(t.second)}';
}

class DeployScreen extends StatefulWidget {
  /// The live deploy screen. With a [recorder] (the player view's, attached
  /// to its [feed]) it follows that game; with none it is a session started
  /// by hand, which this screen owns ([resume] carries on one not ended).
  const DeployScreen({
    this.recorder,
    this.feed,
    this.timer,
    this.teams = TeamBranding.none,
    this.resume,
    this.now,
    super.key,
  }) : past = null;

  /// An earlier session, read only.
  const DeployScreen.past(GameSession this.past, {super.key})
    : recorder = null,
      feed = null,
      timer = null,
      teams = TeamBranding.none,
      resume = null,
      now = null;

  final SessionRecorder? recorder;
  final FieldFeed? feed;

  /// The timer the player view owns (it vibrates with the screen locked);
  /// with none, this screen makes its own.
  final SessionTimer? timer;
  final TeamBranding teams;
  final GameSession? resume;
  final GameSession? past;

  /// The clock the session time and the undo button read (tests).
  final DateTime Function()? now;

  @override
  State<DeployScreen> createState() => _DeployScreenState();
}

class _DeployScreenState extends State<DeployScreen> {
  SessionRecorder? _recorder;
  var _ownsRecorder = false;
  SessionTimer? _timer;
  var _ownsTimer = false;

  /// The track of a session started by hand (no field, so no boundary and
  /// no beacons): the same switch the player view has next to the sharing.
  TrackRecorder? _track;
  final _name = TextEditingController();
  Timer? _tick;
  var _screenOn = false;
  late final AppServices _services;

  DateTime _now() => (widget.now ?? DateTime.now)();

  @override
  void initState() {
    super.initState();
    _services = context.services;
    if (widget.past == null) {
      var r = widget.recorder;
      if (r == null) {
        r = SessionRecorder(
          _services.sessions,
          now: widget.now,
          onEnded: (s) => unawaited(_services.uploads.autoEnqueue(s)),
        );
        _ownsRecorder = true;
        final kept = widget.resume;
        if (kept != null) r.resume(kept);
      }
      _recorder = r;
      var t = widget.timer;
      if (t == null) {
        final app = AppScope.read(context);
        t = SessionTimer(
          recorder: r,
          feed: widget.feed,
          ownBleedOutS: () => app.settings.timerBleedOutS,
          vibrate: (p) => unawaited(_services.device.vibrate(p)),
          vibrateEnabled: () => app.settings.vibrateOnEvents,
          now: widget.now,
        );
        _ownsTimer = true;
      }
      _timer = t;
      final here = _services.location;
      if (widget.feed == null && here != null) {
        _track = TrackRecorder(
          location: here,
          session: r,
          bounds: () => FieldBounds.none,
          onStopped: () => _services.foreground.stop(),
          now: widget.now,
        );
      }
      unawaited(_services.checkins.load());
      _tick = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  void dispose() {
    _tick?.cancel();
    _track?.stop();
    _track?.dispose();
    if (_ownsTimer) _timer?.dispose();
    _name.dispose();
    if (_screenOn) unawaited(_services.device.keepScreenOn(false));
    final r = _recorder;
    if (r != null && _ownsRecorder) {
      unawaited(r.flush().whenComplete(r.dispose));
    }
    super.dispose();
  }

  Future<void> _keepScreen(bool on) async {
    setState(() => _screenOn = on);
    await _services.device.keepScreenOn(on);
  }

  Future<void> _end() async {
    final r = _recorder!;
    final s = context.s;
    if (widget.feed?.gameState == 'running') {
      final yes = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(s.t('deploy.end_title')),
          content: Text(s.t('deploy.end_text')),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(s.t('common.cancel')),
            ),
            FilledButton(
              key: const Key('deploy-end-yes'),
              onPressed: () => Navigator.pop(context, true),
              child: Text(s.t('deploy.end_yes')),
            ),
          ],
        ),
      );
      if (yes != true) return;
    }
    r.end();
  }

  Future<void> _note() async {
    final text = await showDialog<String>(
      context: context,
      builder: (context) => const _NoteDialog(),
    );
    if (text == null || !mounted) return;
    if (!_recorder!.addSelf('note', note: text) && mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.s.t('deploy.note_empty'))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final past = widget.past;
    final r = _recorder;
    return Scaffold(
      appBar: AppBar(title: Text(s.t('deploy.title'))),
      body: past != null
          ? ListView(
              padding: const EdgeInsets.all(16),
              children: _past(context, past),
            )
          : ListenableBuilder(
              listenable: Listenable.merge([r!, ?widget.feed]),
              builder: (context, _) => ListView(
                padding: const EdgeInsets.all(16),
                children: _live(context, r),
              ),
            ),
    );
  }

  List<Widget> _past(BuildContext context, GameSession session) {
    final s = context.s;
    return [
      Notice(s.t('deploy.private')),
      if (session.ended)
        AfterActionView(session, teams: widget.teams)
      else ...[
        ..._header(context, session, null),
        SectionTitle(s.t('deploy.timeline')),
        ..._timeline(context, session),
      ],
    ];
  }

  List<Widget> _live(BuildContext context, SessionRecorder r) {
    final s = context.s;
    final session = r.session;
    final feed = widget.feed;
    return [
      Notice(s.t('deploy.private'), key: const Key('deploy-private')),
      if (session == null && feed == null) ..._manualStart(context, r),
      if (session == null && feed != null)
        Notice(
          feed.me == null
              ? s.t('deploy.waiting_no_team')
              : s.t('deploy.waiting'),
          key: const Key('deploy-waiting'),
        ),
      if (session != null && session.ended)
        AfterActionView(session, teams: widget.teams)
      else if (session != null) ...[
        ..._header(context, session, feed),
        if (!session.ended) ...[
          _KitPicker(recorder: r),
          const SizedBox(height: 8),
          _SelfButtons(
            recorder: r,
            onNote: _note,
            undoSeconds: r.undoable == null
                ? null
                : (undoWindow.inSeconds -
                          (_now().millisecondsSinceEpoch - r.undoable!.atMs) ~/
                              1000)
                      .clamp(0, undoWindow.inSeconds),
          ),
          const SizedBox(height: 8),
          _TimerCard(timer: _timer!),
          SwitchListTile(
            key: const Key('deploy-screen-on'),
            contentPadding: EdgeInsets.zero,
            title: Text(s.t('deploy.screen_on')),
            value: _screenOn,
            onChanged: _keepScreen,
          ),
          Text(
            isIOS
                ? s.t('deploy.background_ios')
                : s.t('deploy.background_android'),
            key: const Key('deploy-background'),
            style: TextStyle(color: Theme.of(context).hintColor),
          ),
          if (_track != null)
            TrackSwitch(
              recorder: _track!,
              onStarted: () => _services.foreground.start(
                title: s.t('player.track_title'),
                text: s.t('player.track_text'),
                location: true,
              ),
            ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            key: const Key('deploy-end'),
            icon: const Icon(Icons.stop_circle_outlined),
            label: Text(s.t('deploy.end')),
            onPressed: _end,
          ),
        ],
        SectionTitle(s.t('deploy.timeline')),
        ..._timeline(context, session),
      ],
    ];
  }

  List<Widget> _manualStart(BuildContext context, SessionRecorder r) {
    final s = context.s;
    return [
      Text(s.t('deploy.manual_intro')),
      const SizedBox(height: 12),
      TextField(
        key: const Key('deploy-name'),
        controller: _name,
        maxLength: maxSessionNameLength,
        decoration: InputDecoration(labelText: s.t('deploy.name')),
      ),
      const SizedBox(height: 8),
      FilledButton.icon(
        key: const Key('deploy-start'),
        icon: const Icon(Icons.play_arrow),
        label: Text(s.t('deploy.start')),
        onPressed: () => unawaited(r.startManual(name: _name.text)),
      ),
    ];
  }

  List<Widget> _header(
    BuildContext context,
    GameSession session,
    FieldFeed? feed,
  ) {
    final s = context.s;
    final theme = Theme.of(context);
    final fed = feed != null && !session.ended && !session.manual;
    final left = fed ? feed.remainingMs : null;
    final t = fed ? feed.gameTimeMs : null;
    final end = session.endedAtMs ?? _now().millisecondsSinceEpoch;
    final elapsed = end - session.startedAtMs;
    final team = session.team;
    final lives = fed && team != null ? feed.lives[team] : null;
    return [
      Text(
        session.gameName.isEmpty ? s.t('sessions.untitled') : session.gameName,
        key: const Key('deploy-game'),
        style: theme.textTheme.headlineMedium,
      ),
      Wrap(
        spacing: 12,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          if (session.ended)
            Chip(label: Text(s.t('deploy.ended')))
          else if (fed && feed.gameState != null)
            Chip(label: Text(s.t('state.${feed.gameState}')))
          else
            Chip(label: Text(s.t('deploy.open_session'))),
          if (left != null || t != null)
            Text(
              clockText(left ?? t!),
              key: const Key('deploy-clock'),
              style: theme.textTheme.headlineSmall?.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            )
          else
            Text(
              '${s.t('deploy.elapsed')} ${clockText(elapsed < 0 ? 0 : elapsed)}',
              key: const Key('deploy-clock'),
            ),
          if (left != null) Text(s.t('player.left')),
        ],
      ),
      if (team != null)
        Text(
          s.t('deploy.team_line', {'team': teamLabel(s, widget.teams, team)}),
          key: const Key('deploy-team'),
        ),
      if (lives != null)
        Text(
          s.t('deploy.lives_line', {'n': lives}),
          key: const Key('deploy-lives'),
        ),
      Text(
        s.t('deploy.counts', {
          'recorded': session.count(EntryKind.recorded),
          'self': session.count(EntryKind.self),
        }),
        key: const Key('deploy-counts'),
        style: TextStyle(color: theme.hintColor),
      ),
    ];
  }

  List<Widget> _timeline(BuildContext context, GameSession session) {
    final s = context.s;
    if (session.entries.isEmpty) {
      return [Text(s.t('deploy.empty'), key: const Key('deploy-empty'))];
    }
    final objectives = <String, String>{
      if (widget.feed != null)
        for (final o in widget.feed!.objectives) o.id: o.name(s.code),
    };
    final sorted = [...session.entries]
      ..sort((a, b) => b.atMs != a.atMs ? b.atMs - a.atMs : 0);
    return [
      for (var i = 0; i < sorted.length; i++)
        EntryTile(
          key: Key('deploy-entry-$i'),
          entry: sorted[i],
          teams: widget.teams,
          objectives: objectives,
        ),
    ];
  }
}

/// The timer after a hit (PRF-11): the countdown, where its time comes from,
/// what to do, the Medic Kit's times, and the player's own time to change.
/// Advice only: the boxes decide, and nothing here is sent (PRF-13).
class _TimerCard extends StatelessWidget {
  const _TimerCard({required this.timer});
  final SessionTimer timer;

  Future<void> _editOwn(BuildContext context) async {
    final s = context.s;
    final app = AppScope.read(context);
    final result = await promptText(
      context,
      title: s.t('timer.own'),
      body: s.t('timer.own_hint'),
      fieldKey: const Key('timer-own-field'),
      keyboard: TextInputType.number,
      maxLength: 4,
      actions: [
        (s.t('common.cancel'), (_) => null, false),
        (s.t('common.save'), (t) => t, true),
      ],
    );
    if (result == null || !context.mounted) return;
    final seconds = int.tryParse(result.trim());
    if (seconds == null || seconds < 1 || seconds > 1800) {
      showMessage(context, s.t('timer.own_bad'));
      return;
    }
    await app.update((x) => x.timerBleedOutS = seconds);
  }

  static String _span(int seconds) => clockText(seconds * 1000);

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return ListenableBuilder(
      listenable: timer,
      builder: (context, _) {
        final r = timer.reading;
        final own = AppScope.of(context).settings.timerBleedOutS;
        final what = r.kind == TimerKind.respawn ? 'respawn' : 'bleed';
        final source = s.t(switch (r.source) {
          TimeSource.game => 'timer.src_game',
          TimeSource.field => 'timer.src_field',
          TimeSource.player => 'timer.src_player',
        });
        final String headline;
        switch (r.phase) {
          case TimerPhase.idle:
            headline = s.t('timer.idle');
          case TimerPhase.counting:
            headline = s.t('timer.$what');
          case TimerPhase.expired:
            headline = s.t('timer.over_$what');
          case TimerPhase.resolved:
            headline = s.t(
              '${r.resolvedBySelf ? 'timer.self_' : 'timer.stopped_'}${r.resolvedBy}',
            );
        }
        final hot = r.phase == TimerPhase.expired;
        return Card(
          key: const Key('deploy-timer'),
          margin: EdgeInsets.zero,
          color: hot ? scheme.errorContainer : null,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.timer_outlined, color: scheme.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        s.t('timer.title'),
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                    if (r.counting)
                      Text(
                        _span(r.remainingS),
                        key: const Key('timer-clock'),
                        style: theme.textTheme.headlineMedium?.copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(headline, key: const Key('timer-headline')),
                const SizedBox(height: 4),
                Text(
                  s.t('timer.from', {
                    'time': _span(r.totalS),
                    'source': source,
                  }),
                  key: const Key('timer-source'),
                  style: TextStyle(color: theme.hintColor),
                ),
                if (r.respawnThenS != null)
                  Text(
                    s.t('timer.then_respawn', {'time': _span(r.respawnThenS!)}),
                    key: const Key('timer-then-respawn'),
                  ),
                if (r.healHoldS != null)
                  Text(
                    s.t('timer.heal_hold', {'time': _span(r.healHoldS!)}),
                    key: const Key('timer-heal-hold'),
                  ),
                if (r.healCooldownS != null)
                  Text(
                    s.t('timer.heal_wait', {'time': _span(r.healCooldownS!)}),
                    key: const Key('timer-heal-wait'),
                  ),
                if (r.healsLeft != null)
                  Text(
                    r.healsLeft == 0
                        ? s.t('timer.heals_none')
                        : s.t('timer.heals_left', {'n': r.healsLeft!}),
                    key: const Key('timer-heals-left'),
                  ),
                const SizedBox(height: 4),
                Text(
                  s.t('timer.advice'),
                  key: const Key('timer-advice'),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.hintColor,
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    key: const Key('timer-own'),
                    icon: const Icon(Icons.edit, size: 18),
                    label: Text(s.t('timer.own_set', {'time': _span(own)})),
                    onPressed: () => _editOwn(context),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// The replica and loadout of the session, from the arsenal.
class _KitPicker extends StatelessWidget {
  const _KitPicker({required this.recorder});
  final SessionRecorder recorder;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final store = context.services.checkins;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final kit = recorder.session?.kit;
        final replicas = store.replicas;
        if (replicas.isEmpty && kit == null) {
          return Text(
            s.t('deploy.kit_empty'),
            key: const Key('deploy-kit-empty'),
            style: TextStyle(color: Theme.of(context).hintColor),
          );
        }
        final chosen = replicas
            .where((r) => r.id == kit?.replicaId)
            .firstOrNull;
        final loadout = chosen?.loadouts
            .where((l) => l.id == kit?.loadoutId)
            .firstOrNull;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionTitle(s.t('deploy.kit')),
            DropdownButtonFormField<String?>(
              key: const Key('deploy-kit-replica'),
              initialValue: chosen?.id,
              isExpanded: true,
              decoration: InputDecoration(labelText: s.t('deploy.kit_replica')),
              items: [
                DropdownMenuItem(
                  value: null,
                  child: Text(s.t('deploy.kit_none')),
                ),
                for (final r in replicas)
                  DropdownMenuItem(value: r.id, child: Text(arsenalName(s, r))),
              ],
              onChanged: (id) {
                final r = replicas.where((x) => x.id == id).firstOrNull;
                recorder.setKit(
                  r == null
                      ? null
                      : SessionKit(
                          replicaId: r.id,
                          replicaName: arsenalName(s, r),
                        ),
                );
              },
            ),
            if (chosen != null && chosen.loadouts.isNotEmpty) ...[
              const SizedBox(height: 8),
              DropdownButtonFormField<String?>(
                key: const Key('deploy-kit-loadout'),
                initialValue: loadout?.id,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: s.t('deploy.kit_loadout'),
                ),
                items: [
                  DropdownMenuItem(
                    value: null,
                    child: Text(s.t('deploy.kit_no_loadout')),
                  ),
                  for (final l in chosen.loadouts)
                    DropdownMenuItem(value: l.id, child: Text(l.name)),
                ],
                onChanged: (id) {
                  final l = chosen.loadouts
                      .where((x) => x.id == id)
                      .firstOrNull;
                  recorder.setKit(
                    SessionKit(
                      replicaId: chosen.id,
                      replicaName: arsenalName(s, chosen),
                      loadoutId: l?.id,
                      loadoutName: l?.name,
                    ),
                  );
                },
              ),
            ],
          ],
        );
      },
    );
  }
}

/// The self-reported buttons: three large ones, then a kill claimed and a
/// note, then undo while it can still be undone.
class _SelfButtons extends StatelessWidget {
  const _SelfButtons({
    required this.recorder,
    required this.onNote,
    required this.undoSeconds,
  });
  final SessionRecorder recorder;
  final VoidCallback onNote;
  final int? undoSeconds;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    Widget big(String type, IconData icon) => Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: FilledButton.tonal(
          key: Key('deploy-self-$type'),
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(88),
            padding: const EdgeInsets.symmetric(horizontal: 4),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          onPressed: () => recorder.addSelf(type),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 30),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  s.t('deploy.self.$type'),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return Column(
      children: [
        Row(
          children: [
            big('hit', Icons.flash_on),
            big('respawned', Icons.replay),
            big('healed', Icons.healing),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                key: const Key('deploy-self-kill'),
                icon: const Icon(Icons.gps_fixed),
                label: Text(s.t('deploy.self.kill')),
                onPressed: () => recorder.addSelf('kill'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                key: const Key('deploy-self-note'),
                icon: const Icon(Icons.edit_note),
                label: Text(s.t('deploy.self.note')),
                onPressed: onNote,
              ),
            ),
          ],
        ),
        if (undoSeconds != null)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              key: const Key('deploy-undo'),
              icon: const Icon(Icons.undo),
              label: Text('${s.t('deploy.undo')} (${undoSeconds}s)'),
              onPressed: recorder.undoLast,
            ),
          ),
      ],
    );
  }
}

/// One line of the timeline. A recorded entry has a solid bar on its left, a
/// box icon and "Recorded by the game"; a self-reported one a dashed frame, a
/// hand icon and "Self-reported" (PRF-1: the two are never mixed).
class EntryTile extends StatelessWidget {
  const EntryTile({
    required this.entry,
    this.teams = TeamBranding.none,
    this.objectives = const {},
    super.key,
  });
  final SessionEntry entry;
  final TeamBranding teams;
  final Map<String, String> objectives;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final self = entry.isSelf;
    final text = self
        ? (entry.type == 'note'
              ? '${s.t('deploy.self.note')}: ${entry.note ?? ''}'
              : s.t('deploy.self.${entry.type}'))
        : eventText(
            s,
            FeedEvent(
              entry.type,
              entry.team,
              entry.data,
              entry.gameMs ?? 0,
              entry.node ?? 0,
            ),
            teams,
            objectives,
          );
    final when = [
      entryClock(entry.atMs),
      if (entry.gameMs != null)
        s.t('deploy.game_time', {'time': clockText(entry.gameMs!)}),
    ].join(' · ');
    final label = self ? s.t('deploy.kind_self') : s.t('deploy.kind_recorded');
    final color = self ? scheme.tertiary : scheme.primary;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: CustomPaint(
        foregroundPainter: self ? _DashedFrame(color) : null,
        child: Container(
          decoration: BoxDecoration(
            color: self
                ? scheme.surface
                : Color.alphaBlend(
                    color.withValues(alpha: 0.10),
                    scheme.surfaceContainerHighest,
                  ),
            border: self
                ? null
                : Border(left: BorderSide(color: color, width: 5)),
            borderRadius: BorderRadius.circular(self ? 4 : 2),
          ),
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                self ? Icons.back_hand_outlined : Icons.sensors,
                key: Key(self ? 'entry-icon-self' : 'entry-icon-recorded'),
                color: color,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: color,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      text,
                      style: self
                          ? const TextStyle(fontStyle: FontStyle.italic)
                          : null,
                    ),
                    Text(
                      when,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.hintColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DashedFrame extends CustomPainter {
  const _DashedFrame(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(4)),
      );
    for (final m in path.computeMetrics()) {
      var d = 0.0;
      while (d < m.length) {
        canvas.drawPath(m.extractPath(d, d + 6), paint);
        d += 10;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedFrame old) => old.color != color;
}

/// The note's text field, with its own controller.
class _NoteDialog extends StatefulWidget {
  const _NoteDialog();

  @override
  State<_NoteDialog> createState() => _NoteDialogState();
}

class _NoteDialogState extends State<_NoteDialog> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return AlertDialog(
      title: Text(s.t('deploy.note_title')),
      content: TextField(
        key: const Key('deploy-note-text'),
        controller: _text,
        autofocus: true,
        maxLength: maxNoteLength,
        decoration: InputDecoration(
          hintText: s.t('deploy.note_hint', {'max': maxNoteLength}),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(s.t('common.cancel')),
        ),
        FilledButton(
          key: const Key('deploy-note-save'),
          onPressed: () => Navigator.pop(context, _text.text),
          child: Text(s.t('common.save')),
        ),
      ],
    );
  }
}
