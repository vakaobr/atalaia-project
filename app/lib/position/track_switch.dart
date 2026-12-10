// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

/// The switch "Record my track on this phone" and the permission flow behind
/// it (draft RFC increment 5; PRF-14, PRF-15; the privacy notice 2.5): next
/// to position sharing, never inside it; off by default, never ticked for the
/// player, asked per session; it works without sharing.
///
/// Turning it on asks, in this order:
///   1. a short explanation with "Start recording" and "Cancel" (what is
///      saved, that nothing is sent, that the boundary cuts it);
///   2. the location permission (the same one position sharing uses);
///   3. the host's [TrackSwitch.prepare] (the field's beacons, with their own
///      explanation);
///   4. on iOS only, background location updates ([BackgroundLocation]): the
///      app asks for them only now, and gives them back when the switch goes
///      off or the session ends;
///   5. the recording starts ([TrackRecorder.start]) and the host starts the
///      Android foreground service ([TrackSwitch.onStarted]).
/// Any refusal leaves the switch off and says why under it.
///
/// Nothing in here sends anything anywhere.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../app.dart';
import '../l10n/strings.dart';
import '../platform/location.dart';
import '../platform/platform_check.dart';
import 'track_recorder.dart';

class TrackSwitch extends StatefulWidget {
  const TrackSwitch({
    required this.recorder,
    this.prepare,
    this.onStarted,
    super.key,
  });

  final TrackRecorder recorder;

  /// Before the recording starts, after the location permission: the host's
  /// own preparation (the beacon scanner). Returns false to give up.
  final Future<bool> Function()? prepare;

  /// The recording started: the host starts the foreground service. (What
  /// to give back when it stops is [TrackRecorder.onStopped].)
  final Future<void> Function()? onStarted;

  @override
  State<TrackSwitch> createState() => _TrackSwitchState();
}

class _TrackSwitchState extends State<TrackSwitch> {
  String? _error;
  bool _busy = false;

  TrackRecorder get _r => widget.recorder;

  @override
  void initState() {
    super.initState();
    _r.addListener(_changed);
    _r.session.addListener(_changed);
  }

  @override
  void dispose() {
    _r.removeListener(_changed);
    _r.session.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  static Future<void> _background(LocationService loc, bool on) async {
    if (loc is BackgroundLocation) {
      await (loc as BackgroundLocation).setBackground(on);
    }
  }

  Future<void> _turn(bool on) async {
    if (_busy) return;
    _busy = true;
    try {
      if (!on) {
        _r.stop(); // gives back what it started: onStopped, iOS background
        return;
      }
      await _turnOn();
    } finally {
      _busy = false;
      if (mounted) setState(() {});
    }
  }

  Future<void> _turnOn() async {
    final s = context.s;
    final services = context.services;
    setState(() => _error = null);
    final go = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        key: const Key('track-why'),
        title: Text(s.t('track.why_title')),
        content: Text(
          '${s.t('track.why_text')}${isIOS ? '\n\n${s.t('track.why_ios')}' : ''}',
        ),
        actions: [
          TextButton(
            key: const Key('track-why-cancel'),
            onPressed: () => Navigator.pop(context, false),
            child: Text(s.t('common.cancel')),
          ),
          FilledButton(
            key: const Key('track-why-yes'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(s.t('track.why_yes')),
          ),
        ],
      ),
    );
    if (go != true || !mounted) return;
    final loc = _r.location;
    if (!await loc.available()) {
      _fail('track.no_location');
      return;
    }
    if (!await services.device.requestPermission('ACCESS_FINE_LOCATION') ||
        !await loc.granted()) {
      _fail(isIOS ? 'player.location_denied_ios' : 'player.location_denied');
      return;
    }
    if (!_r.session.active) {
      _fail('track.no_session');
      return;
    }
    if (await widget.prepare?.call() == false) return;
    if (isIOS) await _background(loc, true);
    if (!_r.start()) {
      await _background(loc, false);
      _fail('track.no_session');
      return;
    }
    await widget.onStarted?.call();
  }

  void _fail(String key) {
    if (mounted) setState(() => _error = context.s.t(key));
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final theme = Theme.of(context);
    final running = _r.running;
    final canTurnOn = _r.session.active;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SwitchListTile(
          key: const Key('track-switch'),
          contentPadding: EdgeInsets.zero,
          title: Text(s.t('track.switch')),
          subtitle: Text(
            running
                ? s.t('track.status', {
                    'n': _r.session.session?.trackPoints.length ?? 0,
                  })
                : canTurnOn
                ? s.t('track.hint')
                : s.t('track.needs_session'),
            key: const Key('track-status'),
          ),
          value: running,
          onChanged: _busy || (!running && !canTurnOn) ? null : _turn,
        ),
        if (running)
          Text(
            isIOS ? s.t('track.ios_note') : s.t('track.android_note'),
            key: const Key('track-note'),
            style: TextStyle(color: theme.hintColor),
          ),
        if (_error != null)
          Text(
            _error!,
            key: const Key('track-error'),
            style: TextStyle(color: theme.colorScheme.error),
          ),
      ],
    );
  }
}
