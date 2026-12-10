// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

/// The player's view (plan phase D, ADR-P3-10's "player role"): link to the
/// field controller with its address and access code (scan the scoreboard's
/// QR code, or type them), then follow the game: the clock, the teams'
/// points, who holds each objective, lives, eliminated teams, the GM's
/// messages and the game's events, in the app's language.
///
/// Plan phase 16 (phase 4, decision S16-13): *Online registration* opens
/// the field's site server (lib/site/).
///
/// Plan phase E: checking in at the field with its poster (lib/checkin/)
/// gives a player token; the view then follows the game over the field's
/// pinned HTTPS, shows the game's events from before the phone connected,
/// and lets the player share their position while the game runs (ADR-P3-6:
/// the controller decides who sees it).
///
/// A scenario's game (phase 4 plan phase 8, decision P4R24): the scenario's
/// objectives this player may know, with their names in the app's language
/// and where each stands (the controller sends a hidden one only once it is
/// revealed, and another team's or squad's never).
///
/// The field's boundary (decisions MF-31 to MF-40): while the player shares
/// their position in a running game, the phone tests its own fixes against
/// the field's boundary (lib/position/field_bounds.dart) and, once they have
/// stayed out, shows a banner, vibrates and says so in the sharing
/// notification; nothing about it is sent to anyone.
///
/// The field's branding (decisions BR1-BR24): its logo and name in the
/// header, its wallpaper behind the view (dimmed), its accent on the
/// primary buttons, and each team's crest and display name, downloaded
/// from the controller and kept per field; the default look without it.
library;

import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';

import '../app.dart';
import '../arsenal/arsenal_screen.dart';
import '../branding/branded.dart';
import '../branding/field_branding.dart';
import '../checkin/checkin_client.dart';
import '../checkin/checkin_screen.dart';
import '../checkin/failure_details.dart';
import '../checkin/field_trust.dart';
import '../l10n/strings.dart';
import '../platform/beacon_scan.dart' show BeaconScanService;
import '../platform/location.dart';
import '../platform/platform_check.dart';
import '../position/beacon_scanner.dart';
import '../protocol/checkin_poster.dart' show shortFingerprint;
import '../security/bytes.dart';
import '../session/deploy_screen.dart';
import '../session/session_recorder.dart';
import '../session/session_timer.dart';
import '../session/sessions_screen.dart';
import '../position/field_bounds.dart';
import '../position/position_reporter.dart';
import '../position/track_recorder.dart';
import '../position/track_switch.dart';
import '../prop/game_timer.dart';
import '../site/site_screens.dart';
import '../ui/code_kind.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import '../position/field_plan.dart';
import 'field_buzz.dart';
import 'field_feed.dart';
import 'field_map.dart';
import 'saved_links.dart';

class PlayerStartScreen extends StatefulWidget {
  const PlayerStartScreen({super.key});

  @override
  State<PlayerStartScreen> createState() => _PlayerStartScreenState();
}

class _PlayerStartScreenState extends State<PlayerStartScreen> {
  late final TextEditingController _address;
  late final TextEditingController _code;
  String? _error;

  /// The CA-pinned scoreboard links used before (decision APX-2).
  List<FieldLink> _saved = const [];
  late final SavedLinks _links;

  @override
  void initState() {
    super.initState();
    final st = AppScope.read(context).settings;
    _address = TextEditingController(text: st.controllerUrl ?? '');
    _code = TextEditingController(text: st.readToken ?? '');
    _links = SavedLinks(context.services.store);
    unawaited(_loadSaved());
  }

  Future<void> _loadSaved() async {
    final saved = await _links.load();
    if (mounted) setState(() => _saved = saved);
  }

  @override
  void dispose() {
    _address.dispose();
    _code.dispose();
    super.dispose();
  }

  /// What a scan or the typed [texts] give: a scoreboard link goes on; a
  /// check-in poster opens the check-in with it (as "Read the poster"
  /// would); another code of ours is named with where to use it; anything
  /// else is a bad link.
  Future<void> _use(List<String> texts) async {
    final link = FieldLink.parse(
      texts.first,
      texts.length > 1 ? texts[1] : null,
    );
    if (link != null) return _go(link);
    for (final t in texts) {
      final kind = classifyCode(t);
      if (kind == CodeKind.poster) {
        setState(() => _error = null);
        await Navigator.push(
          context,
          MaterialPageRoute<void>(builder: (_) => CheckinScreen(posterText: t)),
        );
        return;
      }
      if (kind != null && kind != CodeKind.scoreboard) {
        setState(() => _error = kind.messageKey);
        return;
      }
    }
    setState(() => _error = 'player.bad_link');
  }

  Future<void> _go(FieldLink link) async {
    setState(() => _error = null);
    final app = AppScope.read(context);
    // An https link names the field CA it was signed by (decision PD13):
    // fetch it, check it and trust it for this stream alone.
    if (link.caSha256 != null) {
      try {
        link = await link.trusted(context.services.trust);
      } on TrustException catch (e) {
        // The CA is no longer the one remembered for this field: forget it.
        if (e.reason == TrustFailure.mismatch && link.caSha256 != null) {
          await _links.forget(link.caSha256!);
          await _loadSaved();
        }
        if (mounted) {
          setState(
            () => _error = switch (e.reason) {
              TrustFailure.unreachable => 'player.link_unreachable',
              TrustFailure.mismatch => 'player.link_mismatch',
              _ => 'player.link_not_controller',
            },
          );
        }
        return;
      }
    }
    await app.update((x) {
      // An https address without its CA would not connect again: that one is
      // kept in the saved links, by its CA (APX-2), not here.
      x.controllerUrl = link.caSha256 == null ? link.base.toString() : null;
      x.readToken = link.token;
    });
    if (link.caSha256 != null) {
      await _links.remember(link);
      await _loadSaved();
    }
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => PlayerScreen(link: link)),
    );
  }

  Future<void> _scan() async {
    final s = context.s;
    final qr = context.services.qr;
    if (!await qr.available) {
      if (mounted) setState(() => _error = 'join.no_camera');
      return;
    }
    final text = await qr.scan(
      hint: s.t('player.scan_hint'),
      cancel: s.t('common.cancel'),
    );
    if (text != null && mounted) await _use([text]);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Scaffold(
      appBar: AppBar(title: Text(s.t('role.player'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(s.t('player.intro')),
          const SizedBox(height: 12),
          if (_error != null) Notice(s.t(_error!), kind: NoticeKind.error),
          FilledButton.icon(
            key: const Key('player-checkin'),
            icon: const Icon(Icons.how_to_reg),
            label: Text(s.t('player.checkin')),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(builder: (_) => const CheckinScreen()),
            ),
          ),
          const _ContinueCheckin(),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            key: const Key('player-site'),
            icon: const Icon(Icons.event_available),
            label: Text(s.t('player.site')),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(builder: (_) => const SiteScreen()),
            ),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            key: const Key('player-arsenal'),
            icon: const Icon(Icons.inventory_2_outlined),
            label: Text(s.t('arsenal.title')),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(builder: (_) => const ArsenalScreen()),
            ),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            key: const Key('player-deploy-manual'),
            icon: const Icon(Icons.timer_outlined),
            label: Text(s.t('deploy.manual_button')),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(builder: (_) => const DeployScreen()),
            ),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            key: const Key('player-sessions'),
            icon: const Icon(Icons.history),
            label: Text(s.t('sessions.title')),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(builder: (_) => const SessionsScreen()),
            ),
          ),
          SectionTitle(s.t('player.watch')),
          FilledButton.icon(
            key: const Key('player-scan'),
            icon: const Icon(Icons.qr_code_scanner),
            label: Text(s.t('player.scan')),
            onPressed: _scan,
          ),
          if (_saved.isNotEmpty) ...[
            SectionTitle(s.t('player.saved')),
            for (final l in _saved)
              ListTile(
                key: Key(
                  'player-saved-${hexEncode(l.caSha256!).substring(0, 8)}',
                ),
                leading: const Icon(Icons.lock_outline),
                title: Text('${l.base.host}:${l.base.port}'),
                subtitle: Text(shortFingerprint(l.caSha256!)),
                onTap: () => _go(l),
                trailing: IconButton(
                  tooltip: s.t('player.saved_forget'),
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () async {
                    await _links.forget(l.caSha256!);
                    await _loadSaved();
                  },
                ),
              ),
          ],
          SectionTitle(s.t('player.by_hand')),
          AddressField(
            fieldKey: const Key('player-address'),
            clearKey: const Key('player-address-clear'),
            controller: _address,
            label: s.t('player.address'),
            hint: '192.168.4.1:8080',
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('player-code'),
            controller: _code,
            decoration: InputDecoration(labelText: s.t('player.code')),
          ),
          const SizedBox(height: 12),
          FilledButton(
            key: const Key('player-connect'),
            onPressed: () => _use([_address.text, _code.text]),
            child: Text(s.t('player.connect')),
          ),
        ],
      ),
    );
  }
}

/// The latest check-in, to go back to it.
class _ContinueCheckin extends StatefulWidget {
  const _ContinueCheckin();

  @override
  State<_ContinueCheckin> createState() => _ContinueCheckinState();
}

class _ContinueCheckinState extends State<_ContinueCheckin> {
  @override
  void initState() {
    super.initState();
    unawaited(context.services.checkins.load());
  }

  @override
  Widget build(BuildContext context) {
    final services = context.services;
    return ListenableBuilder(
      listenable: services.checkins,
      builder: (context, _) {
        final c = services.checkins.latest();
        if (c == null) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(top: 8),
          child: OutlinedButton.icon(
            key: const Key('player-continue'),
            icon: const Icon(Icons.arrow_forward),
            label: Text(context.s.t('player.continue', {'game': c.gameName})),
            onPressed: () async {
              final field = await services.trust.known(c.fieldId);
              if (field == null || !context.mounted) return;
              await Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => CheckinStatusScreen(checkin: c, field: field),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class PlayerScreen extends StatefulWidget {
  const PlayerScreen({
    required this.link,
    this.feed,
    this.onAssignment,
    this.buzzNow,
    super.key,
  });

  final FieldLink link;

  /// The clock the event buzzes' rate limit reads (tests).
  final DateTime Function()? buzzNow;

  /// A new player token after the GM changed this player's team or role.
  final Future<String?> Function()? onAssignment;

  /// A feed to show instead of connecting (tests).
  final FieldFeed? feed;

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  late final FieldFeed feed;

  /// The player's game session, kept on the phone (lib/session/): it reads
  /// the feed and sends nothing (PRF-13).
  late final SessionRecorder _recorder;
  late final SessionTimer _timer;

  /// The player's own track, recorded on the phone (lib/position/
  /// track_recorder.dart): a switch of its own, next to the sharing one; it
  /// reads the phone's fixes itself and sends nothing (PRF-15).
  TrackRecorder? _track;

  /// A beacon scanner for the track alone, when the player does not share
  /// their position (the reporter owns the scanner otherwise).
  BeaconScanner? _trackScanner;
  bool _boundsLoaded = false;
  DateTime? _boundsTriedAt;
  Timer? _clock;
  FieldBranding? _brand;
  TeamBranding _teams = TeamBranding.none;
  BrandingSource? _source;
  String? _teamInfoSeen;
  int _ordersSeen = 0;
  String? _brandEtagSeen;

  Future<void>? _brandLoading;

  /// The field's branding: as kept (at once), then fresh from the controller
  /// (one request at a time).
  Future<void> _loadBranding() => _brandLoading ??= _fetchBranding()
      .whenComplete(() => _brandLoading = null);

  Future<void> _fetchBranding() async {
    final services = context.services;
    final field = widget.link.field;
    final source = _source ??= services.brandingSource(
      field?.urls ?? [widget.link.base.toString()],
      field,
    );
    if (field != null && _brand == null) {
      final kept = await services.branding.cached(field.fieldId);
      if (mounted && kept != null) setState(() => _brand = kept);
    }
    final fresh = await services.branding.refresh(
      source,
      fieldId: field?.fieldId,
    );
    if (mounted && fresh != null) setState(() => _brand = fresh);
  }

  /// The game's team names at once, their crests when they arrive; again
  /// when the game's teams change, and the field's branding when the
  /// stream says it changed.
  void _onFeed() {
    _autoShare();
    _syncBuzzService();
    // New orders (an objective revealed to this player, or their squad
    // leader's): two short pulses, no sound, as for the field's boundary
    // (SQ-5, MF-33): a tone could give a player's place away.
    if (feed.ordersSeq > _ordersSeen) {
      _ordersSeen = feed.ordersSeq;
      unawaited(_services.device.vibrate(const [0, 250, 120, 250]));
    }
    final info = feed.game?['team_info'];
    final key = jsonEncode(info);
    if (key != _teamInfoSeen) {
      _teamInfoSeen = key;
      setState(() => _teams = TeamBranding.namesOf(info));
      final services = context.services;
      unawaited(
        services.branding.teams(_source, info).then((t) {
          if (mounted && jsonEncode(feed.game?['team_info']) == key) {
            setState(() => _teams = t);
          }
        }),
      );
    }
    final etag = feed.brandingEtag;
    if (etag != null && etag != _brandEtagSeen) {
      _brandEtagSeen = etag;
      if (_brand?.etag != etag) unawaited(_loadBranding());
    }
    // The beacon registry again when the stream says it may have changed.
    if (feed.beaconsSeq != _beaconsSeen) {
      _beaconsSeen = feed.beaconsSeq;
      _beaconsMaybeChanged();
    }
    // The map's features and levels again when the stream says they changed.
    final seen = feed.mapFeatures;
    if (seen != null && !identical(seen, _planSeen)) {
      _planSeen = seen;
      unawaited(
        _plan?.load(streamFeatures: seen).then((_) => _keepPlan(force: true)),
      );
    }
    // The plan the player is shown goes into the session when it starts.
    final running = _recorder.session;
    if (_recorder.active && running != null && _planKeptFor != running.id) {
      final now = DateTime.now();
      final last = _planTriedAt;
      if (last == null || now.difference(last) >= const Duration(seconds: 15)) {
        _planTriedAt = now;
        unawaited(_keepPlan());
      }
    }
    // The GM changed the map features: the boundary again (MF-10, MF-35).
    final features = feed.mapFeatures;
    if (features != null &&
        !identical(features, _featuresSeen) &&
        ((_reporter?.running ?? false) || (_track?.running ?? false))) {
      _featuresSeen = features;
      unawaited(_loadBounds(features: features));
    }
    // The track waits for the boundary: read it again now and then until the
    // controller answers (nothing is kept meanwhile).
    if ((_track?.running ?? false) && !_boundsLoaded) {
      final now = DateTime.now();
      final last = _boundsTriedAt;
      if (last == null || now.difference(last) >= const Duration(seconds: 15)) {
        _boundsTriedAt = now;
        unawaited(_loadBounds(features: feed.mapFeatures));
      }
    }
    // Paused, ended, or no longer a playing role: no warning (MF-37).
    if (_watch.out && !_warns) unawaited(_clearWarning());
  }

  // --- the out-of-bounds warning (decisions MF-31 to MF-40) -------------------

  FieldHttp? _http;
  FieldBounds _bounds = FieldBounds.none;
  final _watch = BoundsWatch();
  List<Map<String, Object?>>? _featuresSeen;

  /// Who is warned: a player, a squad leader or a VIP in a running game, on a
  /// field with a boundary they may see (MF-37); not marshals, the GM's
  /// phone nor spectators.
  bool get _warns {
    final role = feed.me?['role'];
    return feed.gameState == 'running' &&
        !_bounds.isEmpty &&
        (role == null ||
            role == 'player' ||
            role == 'squad_leader' ||
            role == 'vip');
  }

  /// The room the controller says this player is in, from the beacon they
  /// reported (decisions BLE-4, BLE-8), or null.
  String? get _myRoom {
    final me = feed.me?['player_id'];
    final pos = feed.positions[me];
    final room = pos?['room'];
    if (room is! String || room.isEmpty) return null;
    final zone = pos?['zone'];
    return zone is String && zone.isNotEmpty ? '$room ($zone)' : room;
  }

  /// The room's name as the controller gives it (not the zone), or null.
  String? get _roomName {
    final me = feed.me?['player_id'];
    final room = feed.positions[me]?['room'];
    return room is String && room.isNotEmpty ? room : null;
  }

  /// The field plan for the map and the floor picker (null: no pinned field).
  FieldPlanLoader? _plan;

  /// The session that has its plan snapshot, and when one was last tried.
  String? _planKeptFor;
  DateTime? _planTriedAt;
  final _planTries = <String, int>{};

  /// Keeps the plan the player is shown in the running session (RFC section
  /// 9): when it starts, and again when the stream says it changed
  /// ([force]). Saved on the phone only; a field with no plan keeps none.
  Future<void> _keepPlan({bool force = false}) async {
    final plan = _plan;
    final session = _recorder.session;
    if (plan == null || session == null || !_recorder.active) return;
    if (!force && _planKeptFor == session.id) return;
    final snap = await plan.snapshot(DateTime.now().millisecondsSinceEpoch);
    if (!mounted || _recorder.session != session) return;
    // Nothing to keep (a field with no map features) or the controller gave
    // none after a few tries (the phone's own controller has no plan): stop
    // asking until the stream says the plan changed.
    if (snap == null) {
      if ((plan.levels != null && plan.features.isEmpty) ||
          (_planTries[session.id] = (_planTries[session.id] ?? 0) + 1) >= 4) {
        _planKeptFor = session.id;
      }
      return;
    }
    _planKeptFor = session.id;
    _recorder.setPlan(snap);
  }

  List<Map<String, Object?>>? _planSeen;

  /// What the player said about their floor (decision PM-1): null until they
  /// did, then a level or "not sure".
  ({int? level})? _levelChoice;

  /// The level the controller keeps for this player (ML-5), or null.
  int? get _controllerLevel {
    final me = feed.me?['player_id'];
    final level = feed.positions[me]?['level'];
    return level is int ? level : null;
  }

  /// The player's level: what they chose, unless a room beacon has the
  /// position (its level wins, decision PM-2), else the controller's.
  int? get _myLevel {
    final choice = _levelChoice;
    final indoors = _reporter?.indoors ?? false;
    return choice != null && !indoors ? choice.level : _controllerLevel;
  }

  void _pickLevel(int? level) {
    _levelChoice = (level: level);
    _reporter?.setLevel(level);
    setState(() {});
  }

  Future<void> _loadBounds({List<Map<String, Object?>>? features}) async {
    final http = _http;
    if (http == null) return;
    final b = await loadFieldBounds(http, feed.link.token, features: features);
    if (!mounted || b == null) return;
    setState(() {
      _bounds = b;
      _boundsLoaded = true;
    });
    _track?.boundsChanged();
    if (b.isEmpty && _watch.out) await _clearWarning();
  }

  void _onFix(LocationFix fix) {
    if (!_warns) return;
    final alert = _watch.check(
      _bounds,
      fix,
      _myLevel,
      DateTime.now().millisecondsSinceEpoch,
    );
    if (alert != BoundsAlert.none) unawaited(_alert(alert));
  }

  /// What the player feels and reads (MF-33): a long triple vibration and the
  /// banner on leaving (again every minute while out), a short one on coming
  /// back; the sharing notification says it too, for a phone in a pocket. No
  /// sound: a tone could give a player's place away.
  Future<void> _alert(BoundsAlert alert) async {
    final services = context.services;
    final s = context.s;
    setState(() {});
    if (alert == BoundsAlert.back) {
      await services.device.vibrate(const [0, 200]);
      await services.foreground.update(
        title: s.t('player.sharing_title'),
        text: s.t('player.sharing_text'),
      );
      return;
    }
    await services.device.vibrate(const [0, 600, 300, 600, 300, 600]);
    await services.foreground.update(
      title: s.t('player.out_title'),
      text: s.t('player.out_text'),
    );
  }

  /// Ends a warning without a buzz (the game paused or ended, the boundary
  /// went away, sharing stopped).
  Future<void> _clearWarning() async {
    final services = context.services;
    final s = context.s;
    _watch.reset();
    if (mounted) setState(() {});
    if (_reporter?.running ?? false) {
      await services.foreground.update(
        title: s.t('player.sharing_title'),
        text: s.t('player.sharing_text'),
      );
    }
  }

  /// The app's services, kept for dispose (no ancestor lookups there).
  late final AppServices _services;

  @override
  void initState() {
    super.initState();
    final services = _services = context.services;
    feed =
        widget.feed ??
        FieldFeed(
          widget.link,
          // A check-in's link trusts the field's pinned CA (tests give a fake).
          connect:
              widget.link.field != null && services.feedConnect == ioConnect
              ? null
              : services.feedConnect,
          onAssignment: widget.onAssignment,
          routes: services.routes,
        );
    if (widget.feed == null) unawaited(feed.start());
    unawaited(_loadBranding());
    final field = widget.link.field;
    if (field != null) {
      final plan = _plan = FieldPlanLoader(
        () => _http ??= services.fieldHttp(field),
        () => feed.link.token,
      );
      _planSeen = feed.mapFeatures;
      unawaited(plan.load(streamFeatures: _planSeen));
    }
    _recorder =
        SessionRecorder(
            services.sessions,
            onEnded: (s) => unawaited(services.uploads.autoEnqueue(s)),
          )
          ..attach(
            feed,
            fieldId: widget.link.field?.fieldId ?? 'link:${widget.link.base}',
          )
          ..addListener(_syncBuzzService);
    final here = services.location;
    if (here != null && widget.link.field != null) {
      _track = TrackRecorder(
        location: here,
        session: _recorder,
        // known once read from the controller (what the player's token may
        // already read); until then nothing is kept
        bounds: () => _boundsLoaded ? _bounds : null,
        level: () => _myLevel,
        room: () => _roomName,
        onStopped: _trackStopped,
      );
    }
    final settings = AppScope.read(context).settings;
    _timer = SessionTimer(
      recorder: _recorder,
      feed: feed,
      ownBleedOutS: () => settings.timerBleedOutS,
      vibrate: (p) => unawaited(services.device.vibrate(p)),
      vibrateEnabled: () => settings.vibrateOnEvents,
    );
    feed.addListener(_onFeed);
    // The buzzes for key game events (VB-1 to VB-9): live events only.
    final app = AppScope.read(context);
    _buzzer = FieldBuzzer(
      vibrate: (p) => unawaited(services.device.vibrate(p)),
      enabled: () => app.settings.vibrateOnEvents,
      team: () => (feed.me?['team'] ?? app.settings.myTeam) as String?,
      role: () => feed.me?['role'] as String?,
      now: widget.buzzNow,
    );
    _liveBuzz = feed.liveEvents.listen(_buzzer.onEvent);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _recorder.onFeed(); // a feed that is running already (a reconnect)
      _onFeed();
    });
    _clock = Timer.periodic(const Duration(milliseconds: 500), (_) {
      if (mounted && feed.gameState == 'running') setState(() {});
    });
  }

  PositionReporter? _reporter;
  String? _shareError;

  /// What the indoor beacons are doing, as a text key (null: nothing to say).
  String? _beaconNote;

  /// Whether the player has been (or cannot be) asked about the beacons in
  /// this sharing: a field that gets its first beacon later asks once (BLE-20).
  bool _beaconsAsked = false;

  /// The feed's [FieldFeed.beaconsSeq] this view last acted on.
  int _beaconsSeen = 0;
  Timer? _beaconsTimer;
  bool _beaconsBusy = false, _beaconsAgain = false;

  /// The beacon registry may have changed (BLE-20; the stream says so with no
  /// data, and after a reconnect): read it again after a short pause, so a GM
  /// registering ten tags costs one read, never a request per tag.
  void _beaconsMaybeChanged() {
    final r = _reporter;
    if (r == null || !r.running) return;
    _beaconsTimer?.cancel();
    _beaconsTimer = Timer(
      beaconsRereadDelay,
      () => unawaited(_rereadBeacons()),
    );
  }

  /// Reads the player's view of the registry (ids and UUIDs) and gives it to
  /// the scan, which restarts only when the UUIDs changed. A read that fails
  /// keeps the old registry: the next message or reconnect tries again.
  Future<void> _rereadBeacons() async {
    if (_beaconsBusy) {
      _beaconsAgain = true;
      return;
    }
    final r = _reporter, services = context.services, field = widget.link.field;
    final scan = services.beacons;
    if (r == null || !r.running || scan == null || field == null) return;
    _beaconsBusy = true;
    try {
      final client = CheckinClient(_http ??= services.fieldHttp(field));
      final reg = await client.fetchBeacons(feed.link.token);
      if (!mounted || !r.running) return;
      final scanner = r.beacons;
      if (scanner != null) {
        scanner.update(_registryOf(reg));
        final every = reg['ble_interval_s'];
        if (every is int) scanner.setWindow(Duration(seconds: every));
      } else if (!_beaconsAsked) {
        final made = await _scannerFor(services, scan, reg);
        if (!mounted || !r.running) {
          made?.dispose();
          return;
        }
        if (made != null) {
          r.attachBeacons(made);
          _adoptReporterBeacons(made);
        }
        setState(() {});
      }
    } on CheckinException {
      // out of reach or an older controller: the registry stays as it was
    } finally {
      _beaconsBusy = false;
      if (_beaconsAgain) {
        _beaconsAgain = false;
        _beaconsMaybeChanged();
      }
    }
  }

  /// Asks the field for its beacons and, if it has any and the phone may
  /// listen, the player's leave first (decisions BLE-1 to BLE-9): a field
  /// without beacons asks for nothing; the explanation (the beacons are
  /// optional, GPS is shared either way: LSW-1) comes before the system's
  /// Bluetooth and location prompts; a refusal, a phone without Bluetooth LE,
  /// or Bluetooth switched off leaves the GPS position as it was, and the
  /// line under the switch says "GPS only".
  Future<BeaconScanner?> _beaconScanner(
    AppServices services,
    CheckinClient client,
  ) async {
    _beaconNote = null;
    _beaconsAsked = false;
    final scan = services.beacons;
    if (scan == null) return null;
    Map<String, Object?> reg;
    try {
      reg = await client.fetchBeacons(feed.link.token);
    } on CheckinException {
      return null; // an older controller, or out of reach: GPS only
    }
    return _scannerFor(services, scan, reg);
  }

  static List<RegisteredBeacon> _registryOf(Map<String, Object?> reg) => [
    for (final b in (reg['beacons'] as List?) ?? const [])
      ?RegisteredBeacon.fromApi(b),
  ];

  /// The scanner for [reg], after the explanation and the permissions (null:
  /// no beacons, or the player or the phone says no; [_beaconNote] says why).
  Future<BeaconScanner?> _scannerFor(
    AppServices services,
    BeaconScanService scan,
    Map<String, Object?> reg, {
    bool forTrack = false,
  }) async {
    final registry = _registryOf(reg);
    if (registry.isEmpty) return null;
    // From here the player is not asked a second time (for the track, the
    // sharing's own note and question are left alone).
    if (!forTrack) _beaconsAsked = true;
    if (!await scan.available()) {
      if (!forTrack) _beaconNote = 'player.beacons_unavailable';
      return null;
    }
    if (!mounted) return null;
    final s = context.s;
    final go = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        key: const Key('player-beacons-why'),
        title: Text(s.t('player.beacons_why_title')),
        content: Text(
          s.t(
            forTrack
                ? (isIOS ? 'track.beacons_why_ios' : 'track.beacons_why')
                : (isIOS ? 'player.beacons_why_ios' : 'player.beacons_why'),
          ),
        ),
        actions: [
          TextButton(
            key: const Key('player-beacons-skip'),
            onPressed: () => Navigator.pop(context, false),
            child: Text(s.t('player.beacons_skip')),
          ),
          FilledButton(
            key: const Key('player-beacons-allow'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(s.t('player.beacons_allow')),
          ),
        ],
      ),
    );
    // "GPS only": nothing more to say, the line under the switch says what
    // is shared (LSW-2).
    if (go != true) return null;
    if (!await services.device.requestPermission('BLUETOOTH_SCAN') ||
        !await scan.granted()) {
      if (!forTrack) _beaconNote = 'player.beacons_denied';
      return null;
    }
    if (!await scan.bluetoothOn()) {
      if (!forTrack) _beaconNote = 'player.beacons_off';
      return null;
    }
    final every = reg['ble_interval_s'];
    // iOS ranges only with the app in front: say so, once, in the note.
    if (!forTrack) {
      _beaconNote = isIOS ? 'player.beacons_on_ios' : 'player.beacons_on';
    }
    return BeaconScanner(
      service: scan,
      registry: registry,
      window: every is int ? Duration(seconds: every) : bleIntervalDefault,
    );
  }

  /// The field's notice changed since the player read it: fetch the new text,
  /// show it with "read and confirm", remember the version the player
  /// confirmed and return it; null when they decline or it cannot be read.
  /// Sharing stays off meanwhile (NV-4).
  Future<int?> _readNoticeAgain(CheckinClient client, String fieldId) async {
    final s = context.s;
    final app = AppScope.read(context);
    final FieldInfo info;
    try {
      info = await client.info();
    } on CheckinException catch (e) {
      if (mounted) setState(() => _shareError = e.message);
      return null;
    }
    if (!mounted) return null;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        key: const Key('player-notice-changed'),
        title: Text(s.t('checkin.notice_title', {'field': info.fieldName})),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(s.t('checkin.notice_changed')),
              const SizedBox(height: 12),
              Text(
                info
                    .noticeText(s.code)
                    .replaceAll('**', '')
                    .replaceAll('*', ''),
                key: const Key('player-notice-text'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            key: const Key('player-notice-cancel'),
            onPressed: () => Navigator.pop(context, false),
            child: Text(s.t('common.cancel')),
          ),
          FilledButton(
            key: const Key('player-notice-ok'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(s.t('checkin.notice_ok')),
          ),
        ],
      ),
    );
    if (ok != true) return null;
    await app.update(
      (x) => x.noticeSeen = {...x.noticeSeen, fieldId: info.noticeVersion},
    );
    return info.noticeVersion;
  }

  /// The player's choice, kept on the check-in with its time and the notice
  /// version (decision LEG-12). Stopping never fails; a controller from
  /// before the route (404/405) just goes on as it did.
  Future<bool> _recordSharing(bool on) async {
    final field = widget.link.field;
    if (field == null) return true;
    final http = _http ??= context.services.fieldHttp(field);
    final client = CheckinClient(http);
    final app = AppScope.read(context);
    try {
      // The notice this phone showed for the field, so a controller whose
      // notice moved on asks again instead of recording a yes to text the
      // player never saw (NV-4).
      await client.setPositionSharing(
        feed.link.token,
        on,
        noticeVersion: on ? app.settings.noticeSeen[field.fieldId] : null,
      );
      return true;
    } on CheckinException catch (e) {
      if (on && e.noticeChanged) {
        final fresh = await _readNoticeAgain(client, field.fieldId);
        if (fresh == null) return false;
        try {
          await client.setPositionSharing(
            feed.link.token,
            true,
            noticeVersion: fresh,
          );
          return true;
        } on CheckinException catch (e2) {
          if (mounted) setState(() => _shareError = e2.message);
          return false;
        }
      }
      if (!on || e.status == 404 || e.status == 405) return true;
      if (mounted) setState(() => _shareError = e.message);
      return false;
    }
  }

  /// The check-in said yes (an unticked box the player ticked): start
  /// sharing once, as the switch would. Not again after they stop.
  bool _autoShared = false;
  void _autoShare() {
    if (_autoShared ||
        widget.link.field == null ||
        feed.me?['position_share'] != true ||
        (_reporter?.running ?? false)) {
      return;
    }
    _autoShared = true;
    unawaited(_share(true, record: false));
  }

  Future<void> _share(bool on, {bool record = true}) async {
    final services = context.services;
    final s = context.s;
    final app = AppScope.read(context);
    final location = services.location;
    final field = widget.link.field;
    if (!on) {
      await _recordSharing(false);
      _reporter?.stop();
      _beaconsTimer?.cancel();
      _beaconNote = null;
      _watch.reset();
      _track?.setBeacons(_trackScanner); // the reporter's scanner is gone
      await services.foreground.stop();
      // The track needs the location type; else the buzz service goes on for
      // the live game (it had been the same service; a stopped sharing drops
      // its location type).
      if (_track?.running ?? false) {
        if (mounted) await _startTrackService();
      } else if (_buzzService && mounted) {
        await _startBuzzService();
      }
      await app.update((x) => x.sharePosition = false);
      if (mounted) setState(() {});
      return;
    }
    if (location == null || field == null || !await location.available()) {
      setState(() => _shareError = s.t('player.no_location'));
      return;
    }
    if (!await services.device.requestPermission('ACCESS_FINE_LOCATION') ||
        !await location.granted()) {
      if (mounted) {
        setState(
          () => _shareError = s.t(
            isIOS ? 'player.location_denied_ios' : 'player.location_denied',
          ),
        );
      }
      return;
    }
    if (record && !await _recordSharing(true)) return;
    final http = _http ??= services.fieldHttp(field);
    final client = CheckinClient(http);
    final scanner = await _beaconScanner(services, client);
    if (!mounted) {
      scanner?.dispose();
      return;
    }
    _reporter?.dispose();
    _beaconsSeen = feed.beaconsSeq;
    final r = _reporter = PositionReporter(
      location: location,
      send: (reports) => client.reportPositions(feed.link.token, reports),
      onFix: _onFix,
      beacons: scanner,
    );
    final choice = _levelChoice;
    if (choice != null) r.setLevel(choice.level); // said once, kept (PM-1)
    r.start();
    if (scanner != null) _adoptReporterBeacons(scanner);
    _featuresSeen = feed.mapFeatures;
    unawaited(_loadBounds(features: _featuresSeen));
    await services.foreground.start(
      title: s.t('player.sharing_title'),
      text: s.t('player.sharing_text'),
      location: true,
    );
    await app.update((x) => x.sharePosition = true);
    if (mounted) setState(() => _shareError = null);
  }

  /// The sharing has a beacon scanner of its own: the track listens to it, and
  /// the one made for the track alone is given up (one radio scan at a time).
  void _adoptReporterBeacons(BeaconScanner scanner) {
    final own = _trackScanner;
    _trackScanner = null;
    _track?.setBeacons(scanner);
    own?.dispose();
  }

  // --- the track switch (increment 5) -----------------------------------------

  /// Before the recording starts (after the explanation and the location
  /// permission): the field's boundary is read (the track is cut to it), and
  /// the beacons are listened for the way the sharing does: its scanner if
  /// the position is shared, else one of its own, after its own explanation.
  Future<bool> _prepareTrack() async {
    final track = _track, field = widget.link.field;
    if (track == null || field == null) return false;
    _featuresSeen = feed.mapFeatures;
    unawaited(_loadBounds(features: _featuresSeen));
    final r = _reporter;
    if (r != null && r.running) {
      track.setBeacons(r.beacons);
      return true;
    }
    final services = context.services;
    final scan = services.beacons;
    if (scan == null) return true;
    try {
      final client = CheckinClient(_http ??= services.fieldHttp(field));
      final reg = await client.fetchBeacons(feed.link.token);
      if (!mounted) return false;
      final made = await _scannerFor(services, scan, reg, forTrack: true);
      if (!mounted) {
        made?.dispose();
        return false;
      }
      if (made != null) {
        _trackScanner = made;
        track.setBeacons(made);
        made.start();
      }
    } on CheckinException {
      // an older controller, or out of reach: GPS only
    }
    return true;
  }

  Future<void> _startTrackService() async {
    if (!mounted) return;
    final s = context.s;
    await _services.foreground.start(
      title: s.t('player.track_title'),
      text: s.t('player.track_text'),
      location: true,
    );
  }

  Future<void> _trackStarted() async {
    // The sharing's service already has the location type.
    if (_reporter?.running ?? false) return;
    await _startTrackService();
  }

  /// The recording ended (the player's switch, the session's end): the
  /// service goes back to what the buzzes need, or stops.
  Future<void> _trackStopped() async {
    final own = _trackScanner;
    _trackScanner = null;
    own?.dispose();
    if (!(_reporter?.running ?? false)) {
      await _services.foreground.stop();
      if (_buzzService && mounted) await _startBuzzService();
    }
    if (mounted) setState(() {});
  }

  late final FieldBuzzer _buzzer;
  StreamSubscription<FeedEvent>? _liveBuzz;

  /// Whether the Android foreground service is up for the buzzes (decision
  /// APX-3, amending VB-9): while this view is open on a live game, with the
  /// buzzes on, the service keeps the app's process (and this feed and its
  /// buzzes) running with the app closed or the screen off, behind an
  /// ongoing notification. It stops when the game ends, the buzzes go off or
  /// the player leaves. Position sharing uses the same service (its own
  /// notification and location type); neither stops the other's. iOS has no
  /// such service (ForegroundService is a no-op there).
  bool _buzzService = false;
  Future<void> _serviceTurn = Future.value();

  bool get _wantBuzzService {
    // A session being recorded needs the service as much as the buzzes do
    // (PRF-14): with the phone locked, the process must keep running.
    if (!AppScope.read(context).settings.vibrateOnEvents && !_recorder.active) {
      return false;
    }
    if (feed.me?['role'] == 'spectator' || feed.state == FeedState.denied) {
      return false;
    }
    return const ['ready', 'running', 'paused'].contains(feed.gameState);
  }

  void _syncBuzzService() {
    final want = _wantBuzzService;
    if (want == _buzzService) return;
    _buzzService = want;
    _serviceTurn = _serviceTurn.then(
      (_) => want ? _startBuzzService() : _stopBuzzService(),
    );
  }

  Future<void> _startBuzzService() async {
    if (!mounted ||
        (_reporter?.running ?? false) ||
        (_track?.running ?? false)) {
      return;
    }
    final s = context.s;
    final buzzing = AppScope.read(context).settings.vibrateOnEvents;
    await _services.foreground.start(
      title: s.t(buzzing ? 'player.buzz_title' : 'player.session_title'),
      text: s.t(buzzing ? 'player.buzz_text' : 'player.session_text'),
    );
  }

  Future<void> _stopBuzzService() async {
    // the sharing and the track need it
    if ((_reporter?.running ?? false) || (_track?.running ?? false)) return;
    await _services.foreground.stop();
  }

  @override
  void dispose() {
    _clock?.cancel();
    _beaconsTimer?.cancel();
    unawaited(_liveBuzz?.cancel());
    feed.removeListener(_onFeed);
    _timer.dispose();
    _track?.stop();
    _track?.dispose();
    _trackScanner?.dispose();
    _recorder
      ..removeListener(_syncBuzzService)
      ..dispose();
    if (_buzzService || (_reporter?.running ?? false)) {
      _buzzService = false;
      unawaited(_services.foreground.stop());
    }
    _reporter?.dispose();
    _plan?.dispose();
    if (widget.feed == null) feed.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return BrandedTheme(
      branding: _brand,
      child: Scaffold(
        appBar: AppBar(
          title: BrandTitle(branding: _brand, fallback: s.t('role.player')),
        ),
        body: BrandBackdrop(
          branding: _brand,
          child: ListenableBuilder(
            listenable: Listenable.merge([
              feed,
              ?_reporter,
              ?_reporter?.beacons,
              ?_plan,
            ]),
            builder: (context, _) => Column(
              children: [
                if (_watch.out && (_reporter?.running ?? false))
                  const OutOfBoundsBanner(),
                Expanded(
                  child: PlayerView(
                    feed: feed,
                    teams: _teams,
                    deploy: widget.link.field == null
                        ? null
                        : _DeployCard(
                            recorder: _recorder,
                            timer: _timer,
                            feed: feed,
                            teams: _teams,
                          ),
                    sharing: widget.link.field == null
                        ? null
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _SharePosition(
                                running: _reporter?.running ?? false,
                                sent: _reporter?.sent ?? 0,
                                stopped: _reporter?.stopReason,
                                error: _shareError,
                                beaconNote: _beaconNote,
                                byBeacons: _reporter?.beacons?.running ?? false,
                                room: _myRoom,
                                onChanged: _share,
                                squads:
                                    ((feed.game?['squads'] as int?) ?? 0) > 0,
                                bounds: _warns,
                                levels: _plan?.levels,
                                level: _levelChoice != null
                                    ? _levelChoice!.level
                                    : _controllerLevel,
                                levelFromBeacon: _reporter?.indoors ?? false,
                                onLevel: _pickLevel,
                              ),
                              if (_track != null)
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                  ),
                                  child: TrackSwitch(
                                    recorder: _track!,
                                    prepare: _prepareTrack,
                                    onStarted: _trackStarted,
                                  ),
                                ),
                            ],
                          ),
                    map: _plan == null
                        ? null
                        : FieldMapCard(
                            loader: _plan!,
                            feed: feed,
                            myLevel: _myLevel,
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// What a player sees of the game.
class PlayerView extends StatelessWidget {
  const PlayerView({
    required this.feed,
    this.sharing,
    this.deploy,
    this.teams = TeamBranding.none,
    this.map,
    super.key,
  });
  final FieldFeed feed;

  /// The way into the deploy screen (a check-in's link only).
  final Widget? deploy;

  /// The field plan with the positions (a check-in's link only).
  final Widget? map;

  /// The game's team display names and crests (decision BR14).
  final TeamBranding teams;

  /// The position-sharing switch (a check-in's link only).
  final Widget? sharing;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final app = context.app;
    final mine = app.settings.myTeam;
    final g = feed.game;
    final teamNames = feed.teams;
    final left = feed.remainingMs;
    final t = feed.gameTimeMs;
    final messages = [
      for (final e in feed.events)
        if (e.type == 'gm.message' && e.data['text'] is String) e,
    ];
    final objectiveNames = {
      for (final o in feed.objectives) o.id: o.name(s.code),
    };
    // Housekeeping events stay out of the player's list; the feed keeps them.
    final shown = [
      for (final e in feed.events)
        if (isPlayerFeedEvent(e.type)) e,
    ];
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        switch (feed.state) {
          FeedState.connecting => Notice(s.t('player.connecting')),
          FeedState.closed => Notice(
            s.t('player.offline'),
            kind: NoticeKind.warning,
          ),
          FeedState.denied => Notice(
            s.t('player.denied'),
            kind: NoticeKind.error,
          ),
          FeedState.open => const SizedBox.shrink(),
        },
        if (feed.state == FeedState.closed)
          FailureDetails(routeKey: feed.routeKey, routes: feed.routes),
        if (g == null && feed.state == FeedState.open)
          Notice(s.t('player.no_game')),
        if (g != null) ...[
          Text(
            '${g['name'] ?? ''}',
            key: const Key('player-game'),
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          Wrap(
            spacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Chip(label: Text(s.t('state.${feed.gameState}'))),
              if (left != null || t != null)
                Text(
                  clockText(left ?? t!),
                  key: const Key('player-clock'),
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              if (left != null) Text(s.t('player.left')),
            ],
          ),
          if (feed.gameState == 'ended') _Result(feed: feed, teams: teams),
          if (feed.me != null)
            Text(
              s.t('player.me', {
                'role': s.t('checkin.role.${feed.me!['role']}'),
                'team': feed.me!['team'] == null
                    ? s.t('player.no_team')
                    : _meTeam(
                        s,
                        teams,
                        '${feed.me!['team']}',
                        feed.me!['squad'],
                      ),
              }),
              key: const Key('player-me'),
            ),
          if (sharing != null && feed.gameState == 'running') sharing!,
          ?deploy,
          ?map,
          if (feed.positions.length > 1)
            Text(
              s.t('player.positions', {'n': feed.positions.length}),
              key: const Key('player-positions'),
            ),
          for (final m in messages.take(3))
            Notice(
              s.t('player.message', {'text': m.data['text']}),
              kind: NoticeKind.warning,
            ),
          SectionTitle(s.t('player.score')),
          for (final (team, points) in feed.ranking)
            _TeamRow(
              team: team,
              teams: teams,
              points: points,
              mine: team == mine,
              out: feed.eliminated.contains(team),
              lives: feed.lives[team],
              onTap: () => app.update((x) => x.myTeam = team),
            ),
          if (teamNames.isNotEmpty && mine == null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                s.t('player.pick_team'),
                style: TextStyle(color: Theme.of(context).hintColor),
              ),
            ),
          if (feed.leaderOrders > 0)
            ListTile(
              key: const Key('player-leader-orders'),
              dense: true,
              leading: const Icon(Icons.campaign_outlined),
              title: Text(s.t('player.leader_orders')),
            ),
          if (feed.objectives.isNotEmpty)
            _ScenarioObjectives(feed: feed, teams: teams),
          if (feed.activeBox != null)
            Card(
              key: const Key('player-active-box'),
              child: ListTile(
                leading: const Icon(Icons.flag),
                title: Text(s.t('player.active_box', {'zone': feed.activeBox})),
              ),
            ),
          if (feed.nodes.isNotEmpty) ...[
            SectionTitle(s.t('player.objectives')),
            for (final n in feed.nodes.values)
              ListTile(
                dense: true,
                trailing: n['name'] != null && n['name'] == feed.activeBox
                    ? Text(
                        s.t('player.active_box_tag'),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      )
                    : null,
                leading: teams.crest('${n['owner']}') == null
                    ? TeamDot(n['owner'] as String?)
                    : TeamCrest(
                        team: '${n['owner']}',
                        crest: teams.crest('${n['owner']}'),
                        size: 24,
                      ),
                title: Text(
                  '${n['name'] ?? s.t('player.node', {'n': n['node_id']})}',
                ),
                subtitle: Text(
                  n['owner'] is String
                      ? s.t('player.held_by', {
                          'team': teamLabel(s, teams, '${n['owner']}'),
                        })
                      : s.t('player.held_by_none'),
                ),
              ),
          ],
          if (feed.lives.isNotEmpty) ...[
            SectionTitle(s.t('player.lives')),
            for (final e in feed.lives.entries)
              ListTile(
                dense: true,
                title: Text(teamLabel(s, teams, e.key)),
                trailing: Text(
                  '${e.value}',
                  style: const TextStyle(fontSize: 22),
                ),
              ),
          ],
          SectionTitle(s.t('player.events')),
          if (shown.isEmpty) Text(s.t('player.no_events')),
          for (final e in shown.take(30))
            ListTile(
              dense: true,
              leading: TeamDot(e.team, size: 12),
              title: Text(eventText(s, e, teams, objectiveNames)),
              trailing: Text(clockText(e.tMs)),
            ),
        ],
      ],
    );
  }
}

/// The way into the deploy screen (lib/session/deploy_screen.dart): what the
/// session holds so far, or a line saying it starts by itself.
class _DeployCard extends StatelessWidget {
  const _DeployCard({
    required this.recorder,
    required this.timer,
    required this.feed,
    required this.teams,
  });
  final SessionRecorder recorder;
  final SessionTimer timer;
  final FieldFeed feed;
  final TeamBranding teams;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return ListenableBuilder(
      listenable: recorder,
      builder: (context, _) {
        final n = recorder.session?.entries.length ?? 0;
        return Card(
          child: ListTile(
            key: const Key('player-deploy'),
            leading: const Icon(Icons.sports_martial_arts),
            title: Text(s.t('deploy.title')),
            subtitle: Text(
              recorder.active
                  ? s.t('deploy.card_recording', {'n': n})
                  : s.t('deploy.card_hint'),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => DeployScreen(
                  recorder: recorder,
                  feed: feed,
                  timer: timer,
                  teams: teams,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// The scenario's objectives this player may know, and where each stands.
class _ScenarioObjectives extends StatelessWidget {
  const _ScenarioObjectives({required this.feed, required this.teams});

  final FieldFeed feed;
  final TeamBranding teams;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final scenario = feed.scenario ?? const {};
    final title = _scenarioName(scenario, s.code);
    return Column(
      key: const Key('player-scenario'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(s.t('player.scenario')),
        if (title != null)
          Text(title, style: Theme.of(context).textTheme.titleMedium),
        for (final o in feed.objectives)
          ListTile(
            key: Key('player-objective-${o.id}'),
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: Icon(switch (o.state) {
              ObjectiveState.waiting => Icons.hourglass_empty,
              ObjectiveState.active => Icons.flag_outlined,
              ObjectiveState.done => Icons.check_circle,
              ObjectiveState.failed => Icons.cancel_outlined,
            }, color: _stateColor(context, o)),
            title: Text(o.name(s.code)),
            subtitle: Text(
              [
                _stateText(s, o),
                if (o.assigneeTeam != null) _assignee(s, o),
              ].join(' · '),
            ),
            trailing: o.points == null
                ? null
                : Text(
                    s.t('player.objective_points', {'n': o.points}),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
          ),
      ],
    );
  }

  Color? _stateColor(BuildContext context, ScenarioObjective o) =>
      switch (o.state) {
        ObjectiveState.done =>
          o.team == null ? null : AtalaiaColors.team(o.team!),
        ObjectiveState.failed => Theme.of(context).colorScheme.error,
        _ => null,
      };

  String _stateText(Strings s, ScenarioObjective o) => switch (o.state) {
    ObjectiveState.waiting => s.t('player.objective_waiting'),
    ObjectiveState.active => s.t('player.objective_active'),
    ObjectiveState.done =>
      o.team == null
          ? s.t('player.objective_done_no_team')
          : s.t('player.objective_done', {
              'team': teamLabel(s, teams, o.team!),
            }),
    ObjectiveState.failed => s.tOr(
      'player.objective_failed_${o.reason}',
      s.t('player.objective_failed'),
    ),
  };

  String _assignee(Strings s, ScenarioObjective o) {
    final team = teamLabel(s, teams, o.assigneeTeam!);
    final squad = o.assigneeSquad;
    return squad == null
        ? s.t('player.objective_for_team', {'team': team})
        : s.t('player.objective_for_squad', {'team': team, 'squad': squad});
  }
}

String? _scenarioName(Map<String, Object?> scenario, String lang) {
  final i18n = scenario['i18n'];
  if (i18n is Map && i18n[lang] is Map) {
    final v = (i18n[lang] as Map)['name'];
    if (v is String && v.isNotEmpty) return v;
  }
  final v = scenario['name'];
  return v is String && v.isNotEmpty ? v : null;
}

class _SharePosition extends StatelessWidget {
  const _SharePosition({
    required this.running,
    required this.sent,
    required this.stopped,
    required this.error,
    required this.onChanged,
    this.squads = false,
    this.bounds = false,
    this.beaconNote,
    this.byBeacons = false,
    this.room,
    this.levels,
    this.level,
    this.levelFromBeacon = false,
    this.onLevel,
  });

  final bool running;
  final int sent;
  final String? stopped;
  final String? error;
  final ValueChanged<bool> onChanged;

  /// Whether the game has squads (the hint names them only then).
  final bool squads;

  /// Whether the phone watches the field's boundary (MF-31).
  final bool bounds;

  /// What the indoor beacons are doing (a text key), and the room the
  /// controller shows this player in (BLE-8).
  final String? beaconNote;
  final String? room;

  /// Whether the field's beacons are being listened for: the line under the
  /// switch says "GPS and beacons", else "GPS only" (decision LSW-2).
  final bool byBeacons;

  /// The field's levels (null or one: no floor to choose), the floor shown as
  /// the player's (null: not known), whether a room beacon gives it, and what
  /// to do when they choose (decisions ML-5, PM-1, PM-2).
  final FieldLevels? levels;
  final int? level;
  final bool levelFromBeacon;
  final ValueChanged<int?>? onLevel;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SwitchListTile(
          key: const Key('player-share-position'),
          value: running,
          onChanged: onChanged,
          title: Text(s.t('player.share')),
          subtitle: Text(
            running
                ? s.t('player.share_on', {'n': sent})
                : s.t(
                    squads ? 'player.share_hint_squads' : 'player.share_hint',
                  ),
          ),
        ),
        // What is shared, always, while sharing (LSW-2): "GPS only" is what
        // the switch asked for, the beacons only add the floor and the room.
        if (running)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
            child: Text(
              s.t(
                byBeacons
                    ? 'player.share_mode_beacons'
                    : 'player.share_mode_gps',
              ),
              key: const Key('player-share-mode'),
              style: Theme.of(context).textTheme.titleSmall,
            ),
          ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            s.t('player.share_remote_gm'),
            key: const Key('player-share-remote-gm'),
            style: TextStyle(color: Theme.of(context).hintColor),
          ),
        ),
        if (isIOS)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              s.t('player.share_ios_note'),
              key: const Key('player-share-ios-note'),
              style: TextStyle(color: Theme.of(context).hintColor),
            ),
          ),
        if (running && bounds)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              s.t('player.bounds_watch'),
              key: const Key('player-bounds-watch'),
              style: TextStyle(color: Theme.of(context).hintColor),
            ),
          ),
        if (running && beaconNote != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              s.t(beaconNote!),
              key: const Key('player-beacons-note'),
              style: TextStyle(color: Theme.of(context).hintColor),
            ),
          ),
        if (running && room != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              s.t('player.my_room', {'room': room!}),
              key: const Key('player-my-room'),
            ),
          ),
        if (running && levels != null && levels!.multi)
          _LevelPicker(
            levels: levels!,
            level: level,
            fromBeacon: levelFromBeacon,
            onLevel: onLevel,
          ),
        if (error != null) Notice(error!, kind: NoticeKind.warning),
        if (!running && stopped != null)
          Notice(s.t('player.share_stopped'), kind: NoticeKind.info),
      ],
    );
  }
}

/// "Which floor are you on?" (decisions ML-5, PM-1): the phone cannot tell
/// floors apart, so the player says, once; the GPS reports carry it. With a
/// room beacon heard, the beacon's floor is the position and the choice waits.
class _LevelPicker extends StatelessWidget {
  const _LevelPicker({
    required this.levels,
    required this.level,
    required this.fromBeacon,
    required this.onLevel,
  });

  final FieldLevels levels;
  final int? level;
  final bool fromBeacon;
  final ValueChanged<int?>? onLevel;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    if (fromBeacon) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: Text(
          s.t('player.level_beacon', {
            'level': level == null ? '' : levelName(s, levels, level!),
          }),
          key: const Key('player-level-beacon'),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Column(
        key: const Key('player-level-picker'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            s.t('player.level_title'),
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (var n = 0; n < levels.count; n++)
                ChoiceChip(
                  key: Key('player-level-$n'),
                  label: Text(levelName(s, levels, n)),
                  selected: level == n,
                  onSelected: (_) => onLevel?.call(n),
                ),
              ChoiceChip(
                key: const Key('player-level-unknown'),
                label: Text(s.t('player.level_unknown')),
                selected: level == null,
                onSelected: (_) => onLevel?.call(null),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            s.t('player.level_hint'),
            style: TextStyle(color: Theme.of(context).hintColor),
          ),
        ],
      ),
    );
  }
}

/// The out-of-bounds warning (decision MF-33): above the game, in the error
/// colour, announced by screen readers when it appears.
class OutOfBoundsBanner extends StatelessWidget {
  const OutOfBoundsBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Semantics(
      liveRegion: true,
      container: true,
      child: Material(
        key: const Key('player-out-of-bounds'),
        color: scheme.error,
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Icon(Icons.wrong_location, color: scheme.onError, size: 36),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.t('player.out_title'),
                        style: text.titleLarge?.copyWith(
                          color: scheme.onError,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        s.t('player.out_text'),
                        style: text.bodyMedium?.copyWith(color: scheme.onError),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The player's team (and squad) as the game names it.
String _meTeam(Strings s, TeamBranding teams, String team, Object? squad) {
  final n = squad is int ? squad : 0;
  final name = teamLabel(s, teams, team);
  return n > 0 ? s.t('checkin.team_squad', {'team': name, 'squad': n}) : name;
}

class _Result extends StatelessWidget {
  const _Result({required this.feed, required this.teams});
  final FieldFeed feed;
  final TeamBranding teams;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final r = feed.ranking;
    final String text;
    if (r.isEmpty || r.first.$2 <= 0) {
      text = s.t('player.ended');
    } else if (r.length > 1 && r[0].$2 == r[1].$2) {
      text = s.t('player.tie');
    } else {
      text = s.t('player.winner', {'team': teamLabel(s, teams, r.first.$1)});
    }
    return Notice(text, kind: NoticeKind.ok, key: const Key('player-result'));
  }
}

class _TeamRow extends StatelessWidget {
  const _TeamRow({
    required this.team,
    required this.teams,
    required this.points,
    required this.mine,
    required this.out,
    required this.lives,
    required this.onTap,
  });

  final String team;
  final TeamBranding teams;
  final int points;
  final bool mine;
  final bool out;
  final int? lives;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final color = AtalaiaColors.team(team);
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: color, width: mine ? 4 : 2),
      ),
      child: ListTile(
        key: Key('player-team-$team'),
        onTap: onTap,
        leading: teams.crest(team) == null
            ? TeamDot(team, size: 28)
            : TeamCrest(team: team, crest: teams.crest(team), size: 36),
        title: Text(
          teamLabel(s, teams, team).toUpperCase(),
          style: TextStyle(
            fontWeight: FontWeight.w700,
            decoration: out ? TextDecoration.lineThrough : null,
          ),
        ),
        subtitle: Text(
          [
            if (mine) s.t('player.my_team'),
            if (out) s.t('player.eliminated'),
            if (lives != null) s.t('player.lives_left', {'n': lives}),
          ].join(' · '),
        ),
        trailing: Text(
          '$points',
          key: Key('player-points-$team'),
          style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

/// An event of the game in words (the types of protocol/schema/events.yaml
/// that players care about; others show their type).
/// Event types the player's list leaves out: node, pod, script and reader
/// housekeeping with no meaning for someone in the game (and no `event.<type>`
/// text, which used to show the raw type name). See `protocol/schema/events.yaml`.
/// Everything not named here is shown, so a new game event appears by default.
/// Only the player's list uses this: the feed keeps every event, and the
/// history and staff views are not filtered.
const playerHiddenEventTypes = <String>{
  'battery.low',
  'chrono.checkin',
  'chrono.spotcheck',
  'node.module_lost',
  'node.modes_failed',
  'node.modules',
  'node.offline',
  'node.outputs_disabled',
  'node.online',
  'node.rebooted',
  'node.setup_applied',
  'node.update_failed',
  'output.switched',
  'pod.connected',
  'pod.disconnected',
  'script.error',
  'script.halted',
  'tag.scanned',
  'target.hit',
  'visibility.expired',
};

/// Whether the player's event list shows an event of [type].
bool isPlayerFeedEvent(String type) => !playerHiddenEventTypes.contains(type);

String eventText(
  Strings s,
  FeedEvent e, [
  TeamBranding? teams,
  Map<String, String> objectives = const {},
]) {
  String name(String t) => teamLabel(s, teams, t);
  final team = e.team == null ? '' : name(e.team!);
  final d = e.data;
  String? str(String k) => d[k] is String ? d[k]! as String : null;
  // A scenario objective this player knows is named (plan phase 8): its name
  // from the game's scenario, in the app's language.
  final objective = objectives[str('objective')];
  // Orders for this player's squad leader alone (SQ-3): their squad is told so,
  // not which.
  final type =
      d['leader_only'] == true && e.type == 'scenario.objective.revealed'
      ? 'scenario.objective.revealed.leader'
      : objective != null && e.type.startsWith('scenario.objective.')
      ? '${e.type}.named'
      : e.type;
  // An event that can come without a team has a text of its own for that
  // (`event.<type>.no_team`, such as a Hacking Terminal solved by nobody known).
  final key = team.isEmpty && s.tOr('event.$type.no_team', '').isNotEmpty
      ? 'event.$type.no_team'
      : 'event.$type';
  final args = <String, Object?>{
    'team': team,
    'zone': str('zone') ?? s.t('player.node', {'n': e.node}),
    'previous': name(str('previous_team') ?? ''),
    'player': str('player') ?? '',
    'owner': str('owner') ?? '',
    'lives': d['lives_left'] ?? '',
    // The count a text puts a noun after takes its singular at 1 (`_one`).
    if (e.type == 'player.respawn') 'n': d['lives_left'],
    'amount': d['amount'] ?? '',
    'winner': name(str('winner') ?? ''),
    'text': str('text') ?? '',
    'fuse': d['fuse_s'] ?? '',
    'reason': str('reason') ?? '',
    'remaining': d['remaining'] ?? '',
    'objective': objective ?? '',
    'step': d['step'] ?? '',
  };
  return s.tOr(key, e.type, args);
}
