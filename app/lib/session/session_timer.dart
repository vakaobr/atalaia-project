// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

/// The deploy screen's timer (draft RFC "player profile, game session and
/// after-action", increment 3; decisions PRF-11, PRF-12, PRF-13, TMR-*):
/// after the player taps Hit the phone counts down, vibrates at 10 s left
/// and at zero, and says what to do.
///
/// Where its times come from, in order (PRF-11):
///
///  1. the running game's own public parameters (`game.params`): a respawn
///     wait from `respawn_cooldown_s` (Respawn and Lives), the heal hold
///     `heal_hold_s`, the wait between heals `cooldown_s` and the heals left
///     from `max_heals_per_player` (Medic Kit);
///  2. a bleed-out time: the standard optional parameter `bleed_out_s` of
///     the game's own parameters, then the field's default sent as
///     `house_rules.bleed_out_s` (PRF-12);
///  3. else the player's own setting, labelled as such.
///
/// The timer is advice: the boxes decide. A recorded event that resolves it
/// (a `player.respawn` or a `medic.heal` naming the player) stops it, and so
/// does the player's own Respawned or Healed tap. It never sends anything
/// (PRF-13): [computeTimer] is a pure function of what the phone already has,
/// and [SessionTimer] only reads the recorder and the feed and vibrates the
/// phone.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../player/field_feed.dart';
import 'session_model.dart';
import 'session_recorder.dart';

/// Where a time came from (PRF-11), shown with it.
enum TimeSource {
  /// The running game's own parameters.
  game,

  /// The field's house rules.
  field,

  /// The player's own setting: "your setting, not the field's rule".
  player,
}

/// What the countdown is for.
enum TimerKind {
  /// Time to be healed before being out (a bleed-out time).
  bleed,

  /// The wait before the game lets the player respawn.
  respawn,
}

enum TimerPhase {
  /// No hit tapped (or the session has none).
  idle,
  counting,

  /// The time is up.
  expired,

  /// A recorded event, or the player, said the hit is over.
  resolved,
}

/// Seconds before the end at which the phone buzzes once (RFC section 3).
const timerWarnS = 10;

/// What [computeTimer] says: the plan from the game's rules and the state of
/// the countdown at one moment.
final class TimerReading {
  const TimerReading({
    required this.phase,
    required this.kind,
    required this.source,
    required this.totalS,
    required this.remainingS,
    this.hitAtMs,
    this.resolvedBy,
    this.resolvedBySelf = false,
    this.respawnThenS,
    this.healHoldS,
    this.healCooldownS,
    this.healsLeft,
  });

  final TimerPhase phase;
  final TimerKind kind;
  final TimeSource source;

  /// The time the countdown runs for, in seconds.
  final int totalS;

  /// Seconds left (0 when [phase] is not counting).
  final int remainingS;

  /// The phone's time of the Hit tap the countdown follows.
  final int? hitAtMs;

  /// `respawn` or `heal` when [phase] is resolved, and whether the player
  /// said so ([resolvedBySelf]) or the game recorded it.
  final String? resolvedBy;
  final bool resolvedBySelf;

  /// After a bleed-out time, the respawn wait the game also has, if any.
  final int? respawnThenS;

  /// The game's Medic Kit times: the hold, the wait between two heals and
  /// the player's heals left (null: no limit, or no medic kit).
  final int? healHoldS;
  final int? healCooldownS;
  final int? healsLeft;

  bool get counting => phase == TimerPhase.counting;
}

int? _positive(Object? v) => v is int && v > 0 ? v : null;

/// The timer for [entries] (the session's, in the order they were saved) at
/// [nowMs]. [params] are the game's public parameters, [houseBleedOutS] the
/// field's rule (null: none), [ownBleedOutS] the player's own setting and
/// [playerId] who the recorded events must name.
TimerReading computeTimer({
  required List<SessionEntry> entries,
  required String? playerId,
  required Map<String, Object?> params,
  required int? houseBleedOutS,
  required int ownBleedOutS,
  required int nowMs,
}) {
  final respawnWait = _positive(params['respawn_cooldown_s']);
  final healHold = _positive(params['heal_hold_s']);
  final healCooldown = _positive(params['cooldown_s']);
  final maxHeals = _positive(params['max_heals_per_player']);
  final modeBleed = _positive(params['bleed_out_s']);

  int? healsLeft;
  if (healHold != null && maxHeals != null) {
    var used = 0;
    for (final e in entries) {
      if (e.isSelf || e.type != 'medic.heal' || e.data['player'] != playerId) {
        continue;
      }
      final n = e.data['player_heals_used'];
      if (n is int && n > used) used = n;
    }
    healsLeft = maxHeals > used ? maxHeals - used : 0;
  }

  // The respawn wait is the countdown when the game has one and no medic
  // kit (1); with a medic kit the bleed-out time is the window to be healed
  // and the respawn wait is what follows.
  final TimerKind kind;
  final TimeSource source;
  final int total;
  if (respawnWait != null && healHold == null) {
    kind = TimerKind.respawn;
    source = TimeSource.game;
    total = respawnWait;
  } else {
    kind = TimerKind.bleed;
    if (modeBleed != null) {
      source = TimeSource.game;
      total = modeBleed;
    } else if (houseBleedOutS != null) {
      source = TimeSource.field;
      total = houseBleedOutS;
    } else {
      source = TimeSource.player;
      total = ownBleedOutS;
    }
  }

  TimerReading make(
    TimerPhase phase, {
    int remaining = 0,
    int? hitAt,
    String? by,
    bool bySelf = false,
  }) => TimerReading(
    phase: phase,
    kind: kind,
    source: source,
    totalS: total,
    remainingS: remaining,
    hitAtMs: hitAt,
    resolvedBy: by,
    resolvedBySelf: bySelf,
    respawnThenS: kind == TimerKind.bleed ? respawnWait : null,
    healHoldS: healHold,
    healCooldownS: healHold == null ? null : healCooldown,
    healsLeft: healsLeft,
  );

  // The newest Hit the player tapped.
  var hitIndex = -1;
  for (var i = entries.length - 1; i >= 0; i--) {
    if (entries[i].isSelf && entries[i].type == 'hit') {
      hitIndex = i;
      break;
    }
  }
  if (hitIndex < 0) return make(TimerPhase.idle);
  final hit = entries[hitIndex];

  // The first thing after the Hit that resolves it.
  for (final e in entries.skip(hitIndex + 1)) {
    if (e.isSelf) {
      if (e.type == 'respawned' || e.type == 'healed') {
        return make(
          TimerPhase.resolved,
          hitAt: hit.atMs,
          by: e.type == 'healed' ? 'heal' : 'respawn',
          bySelf: true,
        );
      }
    } else if (playerId != null && e.data['player'] == playerId) {
      if (e.type == 'player.respawn' || e.type == 'medic.heal') {
        return make(
          TimerPhase.resolved,
          hitAt: hit.atMs,
          by: e.type == 'medic.heal' ? 'heal' : 'respawn',
        );
      }
    }
  }

  final leftMs = total * 1000 - (nowMs - hit.atMs);
  if (leftMs <= 0) return make(TimerPhase.expired, hitAt: hit.atMs);
  return make(
    TimerPhase.counting,
    remaining: (leftMs + 999) ~/ 1000,
    hitAt: hit.atMs,
  );
}

/// Android's waveform patterns for the two buzzes (wait, buzz, pause, buzz in
/// milliseconds), through the same device channel as the game buzzes.
const timerWarnPattern = [0, 200, 120, 200];
const timerEndPattern = [0, 600, 300, 600];

/// Follows a session's recorder and the feed, tells its listeners every
/// second while a countdown runs, and vibrates once at [timerWarnS] seconds
/// left and once at zero for each Hit. It reads and vibrates; it never sends
/// anything (PRF-13).
class SessionTimer extends ChangeNotifier {
  SessionTimer({
    required this.recorder,
    this.feed,
    required this.ownBleedOutS,
    required this.vibrate,
    required this.vibrateEnabled,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now {
    recorder.addListener(_changed);
    feed?.addListener(_changed);
    _changed();
  }

  final SessionRecorder recorder;
  final FieldFeed? feed;

  /// The player's own setting, in seconds (read when needed).
  final int Function() ownBleedOutS;
  final void Function(List<int> pattern) vibrate;
  final bool Function() vibrateEnabled;
  final DateTime Function() _now;

  Timer? _tick;
  var _disposed = false;

  /// The Hits (their phone times) already buzzed for, at each point.
  final _warned = <int>{};
  final _ended = <int>{};

  /// The timer now.
  TimerReading get reading {
    final f = feed;
    return computeTimer(
      entries: recorder.session?.entries ?? const [],
      playerId: f?.me?['player_id'] is String
          ? f!.me!['player_id']! as String
          : null,
      params: f?.gameParams ?? const {},
      houseBleedOutS: f?.houseBleedOutS,
      ownBleedOutS: ownBleedOutS(),
      nowMs: _now().millisecondsSinceEpoch,
    );
  }

  void _changed() {
    if (_disposed) return;
    final r = reading;
    _buzz(r);
    if (r.counting) {
      _tick ??= Timer.periodic(const Duration(seconds: 1), (_) => _onTick());
    } else {
      _tick?.cancel();
      _tick = null;
    }
    notifyListeners();
  }

  void _onTick() {
    if (_disposed) return;
    final r = reading;
    _buzz(r);
    if (!r.counting) {
      _tick?.cancel();
      _tick = null;
    }
    notifyListeners();
  }

  /// Vibrates at 10 s left and at zero, once per Hit; a Hit that ran out
  /// long ago (the app opened late) does not buzz.
  void _buzz(TimerReading r) {
    final at = r.hitAtMs;
    if (at == null || !vibrateEnabled()) return;
    if (r.counting && r.remainingS <= timerWarnS && _warned.add(at)) {
      vibrate(timerWarnPattern);
    }
    if (r.phase == TimerPhase.expired) {
      final over = _now().millisecondsSinceEpoch - (at + r.totalS * 1000);
      if (over <= 3000 && _ended.add(at)) vibrate(timerEndPattern);
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _tick?.cancel();
    recorder.removeListener(_changed);
    feed?.removeListener(_changed);
    super.dispose();
  }
}
