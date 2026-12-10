// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

/// The share card and the share and export buttons of a game (draft RFC
/// "player profile, game session and after-action", increments 7 and 8;
/// decisions PRF-19, PRF-20, SHR-*).
///
/// [ShareCard] is a picture drawn from a widget tree: the field's name and
/// logo, the game, the mode, the date, the time played, the teams' totals
/// and the recorded counts; the self-reported counts only when the player
/// ticks them, in a dashed frame and marked as the player's own notes, never
/// as a result. It shows nothing that identifies another player (no player
/// id, no name), and **no heart rate** (health is on hold; the card has no
/// input for it). [ShareCardScreen] previews it, lets the player choose the
/// size and the tick, renders it to a PNG ([renderShareCard]) and hands it to
/// the system share sheet. [ShareButtons] adds the three buttons (card, GPX,
/// CSV) to the after-action view; the files are made by session_export.dart.
///
/// The player's own track (increment 5) goes out only by the player's action:
/// [ShareButtons.track] is what the GPX and CSV carry (their own buttons), and
/// [ShareCardScreen] draws it into [ShareCard.trackLayer], between the result
/// and the counts, only when the player ticks "include my track" (off by
/// default).
library;

import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../app.dart';
import '../branding/branded.dart' show teamLabel;
import '../branding/field_branding.dart';
import '../l10n/strings.dart';
import '../platform/services.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'after_action.dart';
import 'session_export.dart';
import 'session_model.dart';
import 'track_view.dart';

/// The card's two sizes, in pixels (RFC section 5).
enum ShareCardFormat {
  portrait(1080, 1350, 'share.size_portrait'),
  story(1080, 1920, 'share.size_story');

  const ShareCardFormat(this.width, this.height, this.labelKey);
  final int width;
  final int height;
  final String labelKey;
}

/// The most teams the card lists: the highest, and the player's own team
/// even if lower.
const shareCardMaxTeams = 3;

/// The card's picture, [ShareCardFormat.width] by [ShareCardFormat.height]
/// logical pixels (render it at a pixel ratio of 1 for the exact size).
class ShareCard extends StatelessWidget {
  const ShareCard({
    required this.session,
    this.format = ShareCardFormat.portrait,
    this.fieldName,
    this.logo,
    this.accent,
    this.teams = TeamBranding.none,
    this.includeSelf = false,
    this.callSign,
    this.photo,
    this.trackLayer,
    super.key,
  });

  final GameSession session;
  final ShareCardFormat format;

  /// The field's name and logo (its branding the app already has).
  final String? fieldName;
  final Uint8List? logo;
  final Color? accent;
  final TeamBranding teams;

  /// Whether the player ticked the self-reported counts.
  final bool includeSelf;

  /// The player's call sign and photo (the profile, increment 9: none yet).
  final String? callSign;
  final Uint8List? photo;

  /// The track on the field plan, when the player ticks it (increment 5).
  final Widget? trackLayer;

  static const _ink = Color(0xFFF2F4F6);

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final base = atalaiaTheme(Brightness.dark);
    final brand = accent == null
        ? AtalaiaColors.accent
        : brandPrimary(accent!, Brightness.dark);
    TextStyle t(double size, {FontWeight? w, Color? c, double? h}) => base
        .textTheme
        .bodyMedium!
        .copyWith(fontSize: size, fontWeight: w, color: c ?? _ink, height: h);

    final mode = session.modeId;
    final totals = session.totals;
    final names = <String>[...?totals?.keys]
      ..sort((a, b) => (totals![b] ?? 0).compareTo(totals[a] ?? 0));
    final shown = names.take(shareCardMaxTeams).toList();
    final mine = session.team;
    if (mine != null && names.contains(mine) && !shown.contains(mine)) {
      shown[shown.length - 1] = mine;
    }
    final counts = recordedCounts(session);
    final self = includeSelf ? selfCounts(session) : const <String, int>{};
    final played = timePlayed(session);
    final date = DateTime.fromMillisecondsSinceEpoch(session.startedAtMs);
    String two(int v) => v.toString().padLeft(2, '0');
    final dateText = '${two(date.day)}/${two(date.month)}/${date.year}';
    final gameName = session.gameName.isEmpty
        ? s.t('sessions.untitled')
        : session.gameName;

    Widget tile(String id, String label, int n) => Expanded(
      child: Container(
        key: Key('card-count-$id'),
        margin: const EdgeInsets.symmetric(horizontal: 6),
        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 8),
        decoration: BoxDecoration(
          color: AtalaiaColors.panel,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            Text(
              '$n',
              style: t(60, w: FontWeight.w700, c: brand),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              textAlign: TextAlign.center,
              style: t(24, c: AtalaiaColors.muted),
            ),
          ],
        ),
      ),
    );

    final content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            if (logo != null)
              Padding(
                padding: const EdgeInsets.only(right: 24),
                child: SizedBox.square(
                  dimension: 104,
                  child: Image.memory(
                    logo!,
                    key: const Key('card-logo'),
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
                ),
              ),
            Expanded(
              child: Text(
                fieldName ?? 'Atalaia',
                key: const Key('card-field'),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: t(40, w: FontWeight.w600),
              ),
            ),
            if (callSign != null || photo != null) ...[
              const SizedBox(width: 24),
              if (callSign != null)
                Text(
                  callSign!,
                  key: const Key('card-callsign'),
                  style: t(36, w: FontWeight.w600, c: brand),
                ),
              if (photo != null)
                Padding(
                  padding: const EdgeInsets.only(left: 16),
                  child: ClipOval(
                    child: Image.memory(
                      photo!,
                      key: const Key('card-photo'),
                      width: 104,
                      height: 104,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                  ),
                ),
            ],
          ],
        ),
        const SizedBox(height: 56),
        Text(
          gameName,
          key: const Key('card-game'),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: t(84, w: FontWeight.w700, h: 1.1),
        ),
        const SizedBox(height: 12),
        Text(
          [
            if (mode != null) s.tOr('mode.$mode', modeFallback(mode)),
            dateText,
          ].join('  ·  '),
          key: const Key('card-meta'),
          style: t(34, c: AtalaiaColors.muted),
        ),
        const SizedBox(height: 40),
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(s.t('aar.played'), style: t(32, c: AtalaiaColors.muted)),
            const SizedBox(width: 24),
            Text(
              _clock(played),
              key: const Key('card-played'),
              style: t(72, w: FontWeight.w700),
            ),
          ],
        ),
        const SizedBox(height: 32),
        if (shown.isNotEmpty) ...[
          Text(s.t('aar.result'), style: t(30, c: AtalaiaColors.muted)),
          const SizedBox(height: 8),
          for (final team in shown)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                key: Key('card-score-$team'),
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: AtalaiaColors.team(team),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: Text(
                      teamLabel(s, teams, team),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t(
                        40,
                        w: team == mine ? FontWeight.w700 : FontWeight.w400,
                      ),
                    ),
                  ),
                  Text('${totals![team]}', style: t(48, w: FontWeight.w700)),
                ],
              ),
            ),
        ],
        if (trackLayer != null) ...[
          const SizedBox(height: 24),
          SizedBox(
            key: const Key('card-track'),
            height: 420,
            width: double.infinity,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: trackLayer,
            ),
          ),
        ],
        const SizedBox(height: 32),
        Text(s.t('aar.recorded'), style: t(30, c: AtalaiaColors.muted)),
        const SizedBox(height: 12),
        Row(
          children: [
            tile('respawns', s.t('aar.respawns'), counts.respawns),
            tile('heals', s.t('aar.heals'), counts.heals),
            tile('tags', s.t('aar.tags'), counts.tags),
            tile('money', s.t('aar.money'), counts.money),
          ],
        ),
        if (self.isNotEmpty) ...[
          const SizedBox(height: 32),
          CustomPaint(
            key: const Key('card-self'),
            foregroundPainter: _Dashed(AtalaiaColors.muted),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.back_hand_outlined,
                        size: 34,
                        color: AtalaiaColors.muted,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          s.t('share.self_tag'),
                          style: t(28, c: AtalaiaColors.muted),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 28,
                    runSpacing: 8,
                    children: [
                      for (final e in self.entries)
                        Text(
                          '${s.t('deploy.self.${e.key}')}: ${e.value}',
                          style: t(34),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );

    return Theme(
      data: base,
      child: Container(
        key: const Key('share-card-image'),
        width: format.width.toDouble(),
        height: format.height.toDouble(),
        padding: const EdgeInsets.fromLTRB(72, 72, 72, 56),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color.alphaBlend(
                brand.withValues(alpha: 0.18),
                AtalaiaColors.background,
              ),
              AtalaiaColors.background,
            ],
          ),
        ),
        child: DefaultTextStyle(
          style: t(30),
          child: Column(
            children: [
              // A long list of teams or a long name shrinks to fit, never
              // overflows the picture.
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.topLeft,
                  child: SizedBox(width: format.width - 144.0, child: content),
                ),
              ),
              Row(
                children: [
                  Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      color: brand,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Text(
                    s.t('share.footer'),
                    key: const Key('card-footer'),
                    style: t(28, c: AtalaiaColors.muted),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _clock(Duration d) {
    String two(int v) => v.toString().padLeft(2, '0');
    final h = d.inHours;
    final m = d.inMinutes.remainder(60);
    final sec = d.inSeconds.remainder(60);
    return h > 0 ? '$h:${two(m)}:${two(sec)}' : '${two(m)}:${two(sec)}';
  }
}

class _Dashed extends CustomPainter {
  const _Dashed(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(12)),
      );
    for (final m in path.computeMetrics()) {
      var d = 0.0;
      while (d < m.length) {
        canvas.drawPath(m.extractPath(d, d + 14), paint);
        d += 24;
      }
    }
  }

  @override
  bool shouldRepaint(_Dashed old) => old.color != color;
}

/// The card's PNG, drawn from the [RepaintBoundary] with [key] at one pixel
/// per logical pixel (so exactly the format's size); null when it cannot be
/// drawn.
Future<Uint8List?> renderShareCard(GlobalKey key) async {
  final box = key.currentContext?.findRenderObject();
  if (box is! RenderRepaintBoundary) return null;
  final image = await box.toImage();
  try {
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    return data?.buffer.asUint8List();
  } finally {
    image.dispose();
  }
}

/// MIME types of what the share sheet is given.
const mimePng = 'image/png';
const mimeGpx = 'application/gpx+xml';
const mimeCsv = 'text/csv';

/// The share card as a page: the picture, its size, the tick for the
/// self-reported counts (off), and the button that shares it.
class ShareCardScreen extends StatefulWidget {
  const ShareCardScreen(
    this.session, {
    this.fieldName,
    this.logo,
    this.accent,
    this.teams = TeamBranding.none,
    this.callSign,
    this.photo,
    this.track = const [],
    super.key,
  });
  final GameSession session;
  final String? fieldName;
  final Uint8List? logo;
  final Color? accent;
  final TeamBranding teams;
  final String? callSign;
  final Uint8List? photo;

  /// The phone's own track: drawn on the card only when the player ticks
  /// "include my track" (off by default; RFC section 4).
  final List<TrackPoint> track;

  @override
  State<ShareCardScreen> createState() => _ShareCardScreenState();
}

class _ShareCardScreenState extends State<ShareCardScreen> {
  final _boundary = GlobalKey();
  var _format = ShareCardFormat.portrait;
  var _self = false;
  var _track = false;
  var _busy = false;
  SessionSharer? _sharer;

  @override
  void dispose() {
    unawaited(_sharer?.clear());
    super.dispose();
  }

  Future<void> _share() async {
    final s = context.s;
    final messenger = ScaffoldMessenger.of(context);
    final sharer = _sharer = context.services.sessionShare;
    setState(() => _busy = true);
    var ok = false;
    try {
      final png = await renderShareCard(_boundary);
      if (png != null && sharer != null && await sharer.available) {
        ok = await sharer.share(
          SharedFile(exportFileName(widget.session, 'png'), png),
          mime: mimePng,
          title: s.t('share.card'),
        );
      }
    } on Object {
      ok = false;
    }
    if (!mounted) return;
    setState(() => _busy = false);
    if (!ok) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            sharer == null ? s.t('share.unavailable') : s.t('share.failed'),
          ),
        ),
      );
    }
  }

  List<TrackPoint> get _fixes => [
    for (final p in widget.track)
      if (p.isGps) p,
  ]..sort((a, b) => a.tMs.compareTo(b.tMs));

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Scaffold(
      appBar: AppBar(title: Text(s.t('share.card_title'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            s.t('share.preview_hint'),
            style: TextStyle(color: Theme.of(context).hintColor),
          ),
          const SizedBox(height: 12),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: AspectRatio(
                aspectRatio: _format.width / _format.height,
                child: FittedBox(
                  fit: BoxFit.contain,
                  child: SizedBox(
                    width: _format.width.toDouble(),
                    height: _format.height.toDouble(),
                    child: RepaintBoundary(
                      key: _boundary,
                      child: ShareCard(
                        session: widget.session,
                        format: _format,
                        fieldName: widget.fieldName,
                        logo: widget.logo,
                        accent: widget.accent,
                        teams: widget.teams,
                        includeSelf: _self,
                        callSign: widget.callSign,
                        photo: widget.photo,
                        trackLayer: _track && _fixes.length >= 2
                            ? CardTrackLayer(
                                _fixes,
                                plan: widget.session.plan,
                                teams: widget.teams.teams.keys.toList(),
                              )
                            : null,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          SectionTitle(s.t('share.size')),
          SegmentedButton<ShareCardFormat>(
            key: const Key('share-size'),
            showSelectedIcon: false,
            segments: [
              for (final f in ShareCardFormat.values)
                ButtonSegment(
                  value: f,
                  label: Text(s.t(f.labelKey), textAlign: TextAlign.center),
                ),
            ],
            selected: {_format},
            onSelectionChanged: (v) => setState(() => _format = v.first),
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            key: const Key('share-self'),
            contentPadding: EdgeInsets.zero,
            title: Text(s.t('share.include_self')),
            subtitle: Text(s.t('share.include_self_hint')),
            value: _self,
            onChanged: (v) => setState(() => _self = v),
          ),
          if (_fixes.length >= 2)
            SwitchListTile(
              key: const Key('share-track'),
              contentPadding: EdgeInsets.zero,
              title: Text(s.t('share.include_track')),
              subtitle: Text(s.t('share.include_track_hint')),
              value: _track,
              onChanged: (v) => setState(() => _track = v),
            ),
          const SizedBox(height: 16),
          FilledButton.icon(
            key: const Key('share-send'),
            icon: const Icon(Icons.ios_share),
            label: Text(s.t('share.send')),
            onPressed: _busy ? null : _share,
          ),
        ],
      ),
    );
  }
}

/// The section of the after-action view with the share card and the two
/// exports. Shown for an ended session.
class ShareButtons extends StatelessWidget {
  const ShareButtons(
    this.session, {
    this.fieldName,
    this.logo,
    this.accent,
    this.teams = TeamBranding.none,
    this.track = const [],
    this.callSign,
    super.key,
  });
  final GameSession session;
  final String? fieldName;
  final Uint8List? logo;
  final Color? accent;
  final TeamBranding teams;

  /// The phone's own track: what the GPX and CSV carry, by the player's own
  /// button; the card draws it only when ticked there.
  final List<TrackPoint> track;

  /// The signed-in account's call sign, when it has one.
  final String? callSign;

  Future<void> _export(
    BuildContext context,
    String ext,
    String mime,
    Uint8List Function() make,
  ) async {
    final s = context.s;
    final messenger = ScaffoldMessenger.of(context);
    final sharer = context.services.sessionShare;
    var ok = false;
    try {
      if (sharer != null && await sharer.available) {
        ok = await sharer.share(
          SharedFile(exportFileName(session, ext), make()),
          mime: mime,
          title: s.t(ext == 'gpx' ? 'share.gpx' : 'share.csv'),
        );
        unawaited(sharer.clear());
      }
    } on Object {
      ok = false;
    }
    if (!ok && context.mounted) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            sharer == null ? s.t('share.unavailable') : s.t('share.failed'),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final hasGps = track.any((p) => p.isGps);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionTitle(s.t('share.section')),
        Text(
          s.t('share.privacy'),
          style: TextStyle(color: Theme.of(context).hintColor),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilledButton.icon(
              key: const Key('share-card'),
              icon: const Icon(Icons.image_outlined),
              label: Text(s.t('share.card')),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => ShareCardScreen(
                    session,
                    fieldName: fieldName,
                    logo: logo,
                    accent: accent,
                    teams: teams,
                    callSign: callSign,
                    track: track,
                  ),
                ),
              ),
            ),
            OutlinedButton.icon(
              key: const Key('share-gpx'),
              icon: const Icon(Icons.route_outlined),
              label: Text(s.t('share.gpx')),
              onPressed: () => _export(
                context,
                'gpx',
                mimeGpx,
                () => writeGpx(session, track: track),
              ),
            ),
            OutlinedButton.icon(
              key: const Key('share-csv'),
              icon: const Icon(Icons.table_chart_outlined),
              label: Text(s.t('share.csv')),
              onPressed: () => _export(
                context,
                'csv',
                mimeCsv,
                () => writeCsv(session, track: track),
              ),
            ),
          ],
        ),
        if (!hasGps) ...[
          const SizedBox(height: 8),
          Text(
            s.t('share.no_track'),
            key: const Key('share-no-track'),
            style: TextStyle(color: Theme.of(context).hintColor),
          ),
        ],
      ],
    );
  }
}
