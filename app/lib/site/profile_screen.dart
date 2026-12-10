// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

/// The player's profile on a site server (RFC 0000 increment 9, decisions
/// PRF-3 to PRF-5; the staff page's twin at `/staff/account/profile`): the
/// call sign, one optional photo and the kudos and leaderboard switches.
///
/// The screen holds no rule the server does not hold too: the call sign's
/// shape is checked here only to spare a round trip ([callSignProblem], the
/// shared vectors `protocol/vectors/call_sign.json`), uniqueness (case and
/// width ignored) and everything else is the server's, and each refusal is
/// shown in words (`profile.e.<code>`). The photo is taken or picked with the
/// phone's own plugins, may have its background cut out on the phone
/// ([PhotoSource.cutout]: iOS 17+ now, Android behind a build flag), and
/// stays on the phone until the player confirms the upload, after being told
/// that a recognisable face is personal data shown to the other accounts of
/// the server that see the call sign. Nothing here reaches a controller.
library;

import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../app.dart';
import '../l10n/strings.dart';
import '../platform/services.dart' show PhotoSources;
import '../ui/widgets.dart';
import 'site_client.dart';
import 'site_screens.dart' show siteError, siteMoment;
import 'stats_screen.dart';

/// The photo's details as the server keeps it.
final class ProfilePhotoInfo {
  ProfilePhotoInfo(Map<String, Object?> j)
    : contentType = '${j['content_type']}',
      width = j['width'] is int ? j['width']! as int : 0,
      height = j['height'] is int ? j['height']! as int : 0,
      bytes = j['bytes'] is int ? j['bytes']! as int : 0,
      uploadedAt = '${j['uploaded_at']}';
  final String contentType;
  final String uploadedAt;
  final int width;
  final int height;
  final int bytes;
}

/// The account's profile (`GET /me/profile`).
final class PlayerProfile {
  PlayerProfile(Map<String, Object?> j)
    : userId = '${j['user_id']}',
      callSign = j['call_sign'] is String ? j['call_sign']! as String : null,
      clearedAt = j['call_sign_cleared_at'] is String
          ? DateTime.tryParse('${j['call_sign_cleared_at']}')
          : null,
      kudosReceive = j['kudos_receive'] != false,
      kudosGive = j['kudos_give'] != false,
      leaderboardOptIn = j['leaderboard_opt_in'] == true,
      photo = j['photo'] is Map
          ? ProfilePhotoInfo((j['photo']! as Map).cast<String, Object?>())
          : null;

  final String userId;
  final String? callSign;

  /// When the field's staff cleared the call sign; set until a new one is chosen.
  final DateTime? clearedAt;
  final bool kudosReceive;
  final bool kudosGive;
  final bool leaderboardOptIn;
  final ProfilePhotoInfo? photo;
}

/// The profile's endpoints (api/profile.py).
class ProfileApi {
  ProfileApi(this.session);
  final SiteSession session;

  Future<PlayerProfile> get() async =>
      PlayerProfile(await session.call('GET', '/me/profile'));

  /// Changes only the fields given (`call_sign: null` removes the call sign).
  Future<PlayerProfile> patch(Map<String, Object?> fields) async =>
      PlayerProfile(await session.call('PATCH', '/me/profile', body: fields));

  /// Uploads the photo; the player confirmed the notice (`acknowledged`).
  Future<PlayerProfile> putPhoto(Uint8List bytes, String contentType) async {
    final r = await session.callRaw(
      'PUT',
      '/me/profile/photo?acknowledged=true',
      body: RawBody(bytes, contentType),
    );
    if (!r.ok) throw SiteException(r.status, r.detail);
    return get();
  }

  Future<PlayerProfile> deletePhoto() async {
    final r = await session.callRaw('DELETE', '/me/profile/photo');
    if (!r.ok) throw SiteException(r.status, r.detail);
    return get();
  }

  /// The photo's bytes, or null when the server has none to give.
  Future<Uint8List?> photo(String userId) async {
    final r = await session.callRaw(
      'GET',
      '/profiles/${Uri.encodeComponent(userId)}/photo',
    );
    return r.ok ? r.bytes : null;
  }
}

/// The largest photo the site server takes, in bytes.
const profilePhotoMaxBytes = 1024 * 1024;

/// The long side the phone draws the photo at, and the cut-out's (a PNG with
/// alpha is bigger than a JPEG).
const profilePhotoSide = 1024;
const profileCutoutSide = 640;

/// Why [text] cannot be a call sign (`bad_call_sign`), or null when it can.
/// The server's rule without Unicode normalisation, which the app does not
/// have (the server decides what it folds): 2 to 24 characters, letters and
/// digits of any script and the combining marks after a letter, space, `-`,
/// `_`, `.`; no leading or trailing space, no two spaces in a row.
String? callSignProblem(String text) {
  final chars = text.runes.map(String.fromCharCode).toList();
  if (chars.length < 2 || chars.length > 24) return 'bad_call_sign';
  if (text.startsWith(' ') || text.endsWith(' ') || text.contains('  ')) {
    return 'bad_call_sign';
  }
  final base = RegExp(r'^[\p{L}\p{Nd}]$', unicode: true);
  final mark = RegExp(r'^\p{M}$', unicode: true);
  for (var i = 0; i < chars.length; i++) {
    final c = chars[i];
    if (base.hasMatch(c) || '-_. '.contains(c)) continue;
    if (mark.hasMatch(c) && i > 0 && !'-_. '.contains(chars[i - 1])) continue;
    return 'bad_call_sign';
  }
  return null;
}

/// The words for [e]: the profile's own text for the code, else the site's.
String profileError(Strings s, Object e) {
  if (e is SiteException) {
    if (e.offline) return s.t('site.err.offline');
    return s.tOr('profile.e.${e.code}', siteError(s, e));
  }
  return s.t('site.error', {'error': '$e'});
}

class PlayerProfileScreen extends StatefulWidget {
  const PlayerProfileScreen({required this.session, super.key});
  final SiteSession session;

  @override
  State<PlayerProfileScreen> createState() => _PlayerProfileScreenState();
}

class _PlayerProfileScreenState extends State<PlayerProfileScreen> {
  late final ProfileApi _api = ProfileApi(widget.session);
  final _callSign = TextEditingController();
  PlayerProfile? _profile;
  Uint8List? _photoBytes;
  PhotoSources _sources = const PhotoSources();
  bool _cutout = true;
  bool _busy = false;
  String? _error;
  String? _ok;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void dispose() {
    _callSign.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final photos = context.services.photos;
    try {
      final sources = await photos?.sources ?? const PhotoSources();
      final profile = await _api.get();
      if (!mounted) return;
      _apply(profile);
      setState(() => _sources = sources);
    } on SiteException catch (e) {
      if (mounted) setState(() => _error = profileError(context.s, e));
    }
  }

  /// Shows [profile]; the photo is fetched again only when it changed.
  void _apply(PlayerProfile profile) {
    final had = _profile?.photo?.uploadedAt;
    final has = profile.photo;
    setState(() {
      _profile = profile;
      _callSign.text = profile.callSign ?? '';
      if (has == null) _photoBytes = null;
    });
    if (has != null && (has.uploadedAt != had || _photoBytes == null)) {
      unawaited(_loadPhoto(profile));
    }
  }

  Future<void> _loadPhoto(PlayerProfile profile) async {
    try {
      final bytes = await _api.photo(profile.userId);
      if (mounted && _profile?.photo != null) {
        setState(() => _photoBytes = bytes);
      }
    } on SiteException {
      // The details still say a photo is kept.
    }
  }

  /// One action at a time: its refusal shown in words, [done] told when it worked.
  Future<void> _run(
    Future<PlayerProfile?> Function() work,
    String? done,
  ) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
      _ok = null;
    });
    try {
      final profile = await work();
      if (!mounted) return;
      if (profile != null) _apply(profile);
      setState(() => _ok = done == null ? null : context.s.t(done));
    } on Object catch (e) {
      if (mounted) setState(() => _error = profileError(context.s, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _saveCallSign() async {
    final text = _callSign.text;
    final problem = callSignProblem(text);
    if (problem != null) {
      setState(() {
        _error = context.s.t('profile.e.$problem');
        _ok = null;
      });
      return;
    }
    await _run(() => _api.patch({'call_sign': text}), 'profile.cs_saved');
  }

  Future<void> _removeCallSign() async {
    final s = context.s;
    final yes = await confirm(
      context,
      title: s.t('profile.cs_remove_title'),
      body: s.t('profile.cs_remove_text'),
      yes: s.t('profile.cs_remove_yes'),
    );
    if (!yes || !mounted) return;
    await _run(() => _api.patch({'call_sign': null}), 'profile.cs_removed');
  }

  Future<void> _switch(Map<String, Object?> change) async {
    if (change['leaderboard_opt_in'] == true &&
        (_profile?.callSign ?? '').isEmpty) {
      setState(() {
        _error = context.s.t('profile.sw_board_needs');
        _ok = null;
      });
      return;
    }
    await _run(() => _api.patch(change), 'profile.sw_saved');
  }

  bool _isPng(Uint8List b) =>
      b.length > 4 && b[0] == 0x89 && b[1] == 0x50 && b[2] == 0x4e;

  /// A photo from the camera or the gallery, cut out when asked and possible,
  /// shown for the player to confirm, then uploaded.
  Future<void> _choose({required bool camera}) async {
    final photos = context.services.photos;
    if (photos == null || _busy) return;
    final s = context.s;
    setState(() {
      _error = null;
      _ok = null;
    });
    final taken = camera
        ? await photos.take(maxSide: profilePhotoSide)
        : await photos.pick(maxSide: profilePhotoSide);
    if (taken == null || !mounted) return; // cancelled
    var bytes = taken;
    if (_cutout && _sources.cutout) {
      final cut = await photos.cutout(taken, maxSide: profileCutoutSide);
      if (cut != null && cut.length <= profilePhotoMaxBytes) bytes = cut;
    }
    if (!mounted) return;
    if (bytes.isEmpty || bytes.length > profilePhotoMaxBytes) {
      setState(() => _error = s.t('profile.photo_failed'));
      return;
    }
    final yes = await showDialog<bool>(
      context: context,
      builder: (_) => _ConfirmPhoto(bytes),
    );
    if (yes != true || !mounted) return;
    await _run(() async {
      try {
        return await _api.putPhoto(
          bytes,
          _isPng(bytes) ? 'image/png' : 'image/jpeg',
        );
      } on SiteException catch (e) {
        if (e.status == 413 || e.status == 415 || e.status == 422) {
          throw SiteException(e.status, 'photo_refused', e.message);
        }
        rethrow;
      }
    }, 'profile.photo_saved');
  }

  Future<void> _removePhoto() async {
    final s = context.s;
    final yes = await confirm(
      context,
      title: s.t('profile.photo_remove_title'),
      yes: s.t('profile.photo_remove_yes'),
    );
    if (!yes || !mounted) return;
    await _run(() => _api.deletePhoto(), 'profile.photo_removed');
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = _profile;
    return Scaffold(
      appBar: AppBar(title: Text(s.t('profile.title'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(s.t('profile.intro')),
          const SizedBox(height: 12),
          if (_error != null)
            Notice(
              _error!,
              kind: NoticeKind.error,
              key: const Key('profile-error'),
            ),
          if (_ok != null)
            Notice(_ok!, kind: NoticeKind.ok, key: const Key('profile-ok')),
          if (p == null && _error == null)
            const Center(child: CircularProgressIndicator())
          else if (p != null) ...[
            if (p.clearedAt != null && (p.callSign ?? '').isEmpty)
              Notice(
                s.t('profile.cleared', {'when': siteMoment(p.clearedAt!)}),
                kind: NoticeKind.warning,
                key: const Key('profile-cleared'),
              ),
            ..._statsSection(s),
            ..._callSignSection(s, p),
            ..._photoSection(s, p),
            ..._switchSection(s, p),
          ],
        ],
      ),
    );
  }

  /// The stats and achievements the site server counted from recorded games
  /// (RFC 0000 increment 11): two screens of their own.
  List<Widget> _statsSection(Strings s) => [
    Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        OutlinedButton.icon(
          key: const Key('profile-open-stats'),
          icon: const Icon(Icons.bar_chart),
          label: Text(s.t('stats.open')),
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => PlayerStatsScreen(session: widget.session),
            ),
          ),
        ),
        OutlinedButton.icon(
          key: const Key('profile-open-achievements'),
          icon: const Icon(Icons.emoji_events_outlined),
          label: Text(s.t('ach.open')),
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => PlayerAchievementsScreen(session: widget.session),
            ),
          ),
        ),
      ],
    ),
  ];

  List<Widget> _callSignSection(Strings s, PlayerProfile p) => [
    SectionTitle(s.t('profile.cs_title')),
    Text(s.t('profile.cs_text')),
    const SizedBox(height: 8),
    Text(
      p.callSign == null
          ? s.t('profile.cs_none')
          : s.t('profile.cs_current', {'call_sign': p.callSign!}),
      key: const Key('profile-call-sign-current'),
      style: const TextStyle(fontWeight: FontWeight.w600),
    ),
    const SizedBox(height: 8),
    TextField(
      key: const Key('profile-call-sign'),
      controller: _callSign,
      maxLength: 24,
      autocorrect: false,
      decoration: InputDecoration(
        labelText: s.t('profile.cs_label'),
        helperText: s.t('profile.cs_rules'),
        helperMaxLines: 6,
      ),
    ),
    const SizedBox(height: 8),
    Wrap(
      spacing: 8,
      children: [
        FilledButton(
          key: const Key('profile-save-call-sign'),
          onPressed: _busy ? null : _saveCallSign,
          child: Text(s.t('profile.cs_save')),
        ),
        if (p.callSign != null)
          OutlinedButton(
            key: const Key('profile-remove-call-sign'),
            onPressed: _busy ? null : _removeCallSign,
            child: Text(s.t('profile.cs_remove')),
          ),
      ],
    ),
  ];

  List<Widget> _photoSection(Strings s, PlayerProfile p) => [
    SectionTitle(s.t('profile.photo_title')),
    Text(s.t('profile.photo_text')),
    const SizedBox(height: 8),
    if (p.photo == null)
      Text(s.t('profile.photo_none'), key: const Key('profile-photo-none'))
    else
      Row(
        children: [
          SizedBox(
            width: 96,
            height: 96,
            child: _photoBytes == null
                ? const Icon(Icons.account_circle_outlined, size: 64)
                : Image.memory(
                    _photoBytes!,
                    key: const Key('profile-photo'),
                    fit: BoxFit.cover,
                    gaplessPlayback: true,
                    errorBuilder: (_, _, _) =>
                        const Icon(Icons.account_circle_outlined, size: 64),
                  ),
          ),
        ],
      ),
    if (_sources.cutout)
      SwitchListTile(
        key: const Key('profile-cutout'),
        contentPadding: EdgeInsets.zero,
        title: Text(s.t('profile.photo_cutout')),
        subtitle: Text(s.t('profile.photo_cutout_hint')),
        value: _cutout,
        onChanged: (v) => setState(() => _cutout = v),
      ),
    const SizedBox(height: 8),
    Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        if (_sources.camera)
          OutlinedButton.icon(
            key: const Key('profile-photo-camera'),
            icon: const Icon(Icons.photo_camera_outlined),
            label: Text(s.t('profile.photo_camera')),
            onPressed: _busy ? null : () => _choose(camera: true),
          ),
        if (_sources.gallery)
          OutlinedButton.icon(
            key: const Key('profile-photo-gallery'),
            icon: const Icon(Icons.photo_library_outlined),
            label: Text(s.t('profile.photo_gallery')),
            onPressed: _busy ? null : () => _choose(camera: false),
          ),
        if (p.photo != null)
          TextButton(
            key: const Key('profile-photo-remove'),
            onPressed: _busy ? null : _removePhoto,
            child: Text(s.t('profile.photo_remove')),
          ),
      ],
    ),
  ];

  List<Widget> _switchSection(Strings s, PlayerProfile p) => [
    SectionTitle(s.t('profile.sw_title')),
    SwitchListTile(
      key: const Key('profile-kudos-receive'),
      contentPadding: EdgeInsets.zero,
      title: Text(s.t('profile.sw_kudos_receive')),
      value: p.kudosReceive,
      onChanged: _busy ? null : (v) => _switch({'kudos_receive': v}),
    ),
    SwitchListTile(
      key: const Key('profile-kudos-give'),
      contentPadding: EdgeInsets.zero,
      title: Text(s.t('profile.sw_kudos_give')),
      value: p.kudosGive,
      onChanged: _busy ? null : (v) => _switch({'kudos_give': v}),
    ),
    SwitchListTile(
      key: const Key('profile-leaderboard'),
      contentPadding: EdgeInsets.zero,
      title: Text(s.t('profile.sw_board')),
      subtitle: (p.callSign ?? '').isEmpty
          ? Text(s.t('profile.sw_board_needs'))
          : null,
      value: p.leaderboardOptIn,
      onChanged: _busy ? null : (v) => _switch({'leaderboard_opt_in': v}),
    ),
  ];
}

/// The notice before a photo is uploaded: a recognisable face is personal
/// data, and who sees it.
class _ConfirmPhoto extends StatelessWidget {
  const _ConfirmPhoto(this.bytes);
  final Uint8List bytes;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return AlertDialog(
      key: const Key('profile-photo-confirm'),
      title: Text(s.t('profile.photo_confirm_title')),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: SizedBox(
                width: 160,
                height: 160,
                child: Image.memory(
                  bytes,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) =>
                      const Icon(Icons.account_circle_outlined, size: 64),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(s.t('profile.photo_confirm_text')),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(s.t('common.cancel')),
        ),
        FilledButton(
          key: const Key('profile-photo-confirm-yes'),
          onPressed: () => Navigator.pop(context, true),
          child: Text(s.t('profile.photo_confirm_yes')),
        ),
      ],
    );
  }
}
