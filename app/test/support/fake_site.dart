// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

/// A stand-in for a field's site server (server/atalaia_server/api/auth.py,
/// api/registrations.py and the app's field listing), for the app's tests:
/// the same paths, bodies, error codes and refresh-token rotation (a spent
/// refresh token that comes back ends the session), with its state in
/// memory.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:atalaia_app/site/site_auth.dart';
import 'package:atalaia_app/site/site_client.dart';

class FakeSite {
  FakeSite({this.totp = false});

  /// Whether the account has TOTP (the login then asks for [code]).
  bool totp;
  final username = 'falcao';
  final password = 'correct horse battery';
  final code = '123456';
  var offline = false;

  /// Whether `PUT /me/registrations/{id}/binding` exists (TKB-1).
  var bindingSupported = true;

  /// Access tokens live this many seconds.
  var accessTtl = 900;

  final requests = <String>[];
  final bodies = <String, Object?>{};
  var _n = 0;

  // --- sessions ---------------------------------------------------------------
  final _live = <String>{}; // refresh tokens not yet spent
  final _spent = <String>{};
  final _access = <String>{};
  var sessionEnded = false;
  var refreshes = 0;

  // --- login methods (the site server's LG-* and ACC-*) -------------------------
  /// What `GET /auth/methods` says.
  Map<String, Object?> offers = {
    'password_login': true,
    'passkeys': true,
    'oidc': [
      {'provider': 'google', 'label': 'Google'},
      {'provider': 'microsoft', 'label': 'Microsoft'},
    ],
  };

  /// The account's linked providers, passkeys, password and TOTP.
  final identities = <Map<String, Object?>>[];
  final passkeys = <Map<String, Object?>>[];
  var passwordSet = true;
  var totpEnabled = false;

  /// The account has a second factor or a staff role (the server's SR-1): its
  /// login methods change only after a TOTP or passkey step-up.
  var stepUpGuard = false;
  var _steppedUp = false;
  var totpPending = false;
  var accountPassword = 'correct horse battery';

  /// A proof from the last ten minutes (an account with no password).
  var confirmed = false;

  /// The ticket the next social login completes with, and the passkey the
  /// phone's Credential Manager "uses".
  var goodTicket = 'good-ticket';
  var goodCredential = 'cred-1';

  /// A refusal the next call to this `METHOD /path` gets: its status, code.
  final refusals = <String, (int, String)>{};

  /// The `return_to` of the last `start`, to see that it is the app's own.
  String? lastReturnTo;
  String? lastStartPurpose;
  bool? lastStartNoticeSeen;
  bool? lastStartAge;

  /// What the sign-up's `register` last sent, and the accounts it made
  /// (user name -> password; the login takes them too).
  Map<String, Object?>? lastRegister;
  final registered = <String, String>{};
  // (the notice version it carried: lastNoticeVersion, below)

  /// Ends every access token (as if they had expired).
  void expireAccess() => _access.clear();

  String _newRefresh() {
    final t = 'rt-${++_n}';
    _live.add(t);
    return t;
  }

  SiteResponse _session() {
    final a = 'at-${++_n}';
    _access.add(a);
    return SiteResponse(200, {
      'access_token': a,
      'token_type': 'bearer',
      'expires_in': accessTtl,
      'mfa': totp,
      'user': {'id': 'u1', 'username': username},
    }, refreshToken: _newRefresh());
  }

  // --- the field ----------------------------------------------------------------
  final fieldId = '0192f3a0-0000-7000-8000-00000000f1e1';
  final slug = 'campo-norte';
  final games = <Map<String, Object?>>[
    {
      'id': '0192f3a0-0000-7000-8000-000000000001',
      'title': 'Domingo de manhã',
      'description': 'Domination, 4 horas.',
      'starts_at': '2026-11-08T09:00:00+00:00',
      'ends_at': '2026-11-08T13:00:00+00:00',
      'location': 'Serra da Arrábida',
      'mode_id': 'org.atalaia.domination',
      'teams': ['red', 'blue'],
      'max_players': 60,
      'places_left': 12,
      'registration_opens_at': null,
      'registration_closes_at': '2026-11-07T20:00:00+00:00',
      'registration_state': 'open',
      'registration_open': true,
      'federation': 'required',
      'predeclare_replicas': true,
      'status': 'published',
      'cancelled_reason': null,
    },
    {
      'id': '0192f3a0-0000-7000-8000-000000000002',
      'title': 'Noturno',
      'description': null,
      'starts_at': '2026-11-14T20:00:00+00:00',
      'ends_at': '2026-11-14T23:30:00+00:00',
      'location': null,
      'mode_id': null,
      'teams': <String>[],
      'max_players': null,
      'places_left': null,
      'registration_opens_at': '2026-11-09T09:00:00+00:00',
      'registration_closes_at': null,
      'registration_state': 'not_yet',
      'registration_open': false,
      'federation': 'off',
      'predeclare_replicas': false,
      'status': 'published',
      'cancelled_reason': null,
    },
  ];

  /// `game_history` of `GET /me/data`: two games, the older first.
  final history = <Map<String, Object?>>[
    {
      'game': '0192f3a0-0000-7000-8000-0000000000a1',
      'field': 'Campo Norte',
      'name': 'Sábado de Domination',
      'mode_id': 'org.atalaia.domination',
      'teams': ['red', 'blue'],
      'state': 'ended',
      'started_at': '2026-09-12T09:00:00+00:00',
      'ended_at': '2026-09-12T11:00:00+00:00',
      'player_ids': ['p-sitemade2345'],
      'registered': true,
      'events': [
        {
          't': 65000,
          'type': 'player.checkin',
          'team': 'red',
          'squad': 0,
          'data': {'player': 'p-sitemade2345'},
          'received_at': '2026-09-12T09:01:10+00:00',
        },
        {
          't': 3725000,
          'type': 'score.delta',
          'team': 'red',
          'squad': 0,
          'data': {'player': 'p-sitemade2345', 'amount': 5},
          'received_at': '2026-09-12T10:02:10+00:00',
        },
      ],
      'totals': {'red': 120, 'blue': 90},
    },
    {
      'game': '0192f3a0-0000-7000-8000-0000000000a2',
      'field': 'Campo Norte',
      'name': 'Noturno',
      'mode_id': null,
      'teams': ['red', 'blue'],
      'state': 'ended',
      'started_at': '2026-10-03T20:00:00+00:00',
      'ended_at': '2026-10-03T22:00:00+00:00',
      'player_ids': ['p-sitemade2345'],
      'registered': true,
      'events': <Object?>[],
      'totals': {'red': 40, 'blue': 40},
    },
  ];

  /// The field's APD rule (protocol/apd.md), sent with the field; null: none.
  Map<String, Object?>? apdRule;

  /// The field's country, sent with the field when [sendsCountry] (a site
  /// server from before fields had one sends none: the app takes PT).
  String? country;
  var sendsCountry = false;
  final regs = <String, Map<String, Object?>>{};
  final claims = <Map<String, Object?>>[];
  final linked = <String, String>{};

  Map<String, Object?> _field() => {
    'id': fieldId,
    'slug': slug,
    'name': 'Campo Norte',
    'timezone': 'Europe/Lisbon',
    'federation_label': 'FPA',
    if (apdRule != null) 'apd': apdRule,
    if (sendsCountry) 'country': country,
    'limit_template': 'portugal',
    'classes': ['cqb', 'dmr', 'rifle', 'sniper'],
    'max_replicas': 3,
  };

  Map<String, Object?> _regJson(Map<String, Object?> r) {
    final g = games.firstWhere((x) => x['id'] == r['scheduled_game_id']);
    return {
      ...r,
      'field_id': fieldId,
      'source': 'site',
      'has_ticket': r['status'] == 'registered',
      'game': {
        'title': g['title'],
        'starts_at': g['starts_at'],
        'ends_at': g['ends_at'],
        'status': g['status'],
      },
      'field': {'name': 'Campo Norte', 'slug': slug},
    };
  }

  Map<String, Object?> _withTicket(Map<String, Object?> r) {
    final n = ++_n;
    // Not real tickets (the codec has its own vector tests): only their shape.
    return {
      ..._regJson(r),
      'ticket': 'T${'k' * 41}$n'.substring(0, 43),
      'ticket_text': 'atalaia:ticket:FAKE-${r['id']}-$n',
    };
  }

  // --- the privacy notice and which version the account was shown (api/privacy.py, CONS-*, LEG-*) -----
  /// The notice's current version and its Markdown per language (empty: the
  /// operator has not published one).
  var noticeVersion = '2026-11';
  Map<String, String> noticeTexts = {
    'pt': '# Aviso de privacidade\n\nTratamos o teu **nome**.\n\n- guardamos o registo\n- apagamos a pedido',
    'en': '# Privacy notice\n\nWe keep your **name**.\n\n- we keep the registration\n- we erase on request',
    'de': '# Datenschutzhinweis\n\nWir speichern deinen Namen.',
  };

  /// What `GET /me` says about the notice: `current`, `outdated` or `missing`
  /// (null: an older server whose /me has no `notice`), the version the
  /// account was last shown, and the languages the app asked the notice in.
  String? noticeStatus = 'current';
  String? noticeShownVersion = '2026-11';
  final noticeLangsAsked = <String>[];

  /// A notice that changes while the person reads: the version the server
  /// has from the next acknowledgement on (the 409 case).
  String? changeNoticeOnAck;

  /// A server that takes `notice_version` on the social sign-up's start.
  var startTakesNoticeVersion = true;
  // A server before APP-4 refuses `app_challenge` (422) and its ticket needs no verifier.
  var startTakesAppChallenge = true;
  String? lastAppChallenge;
  String? lastVerifier;

  /// A 422 for another reason on the start (a field the body got wrong).
  var startValidationError = false;
  String? lastNoticeVersion;

  // --- the chrono link of a hosted hub (api/hub_share.py, SVX-2) -----------------
  /// Hosted mode (otherwise 404 `not_hosted`), whether the account is linked,
  /// and whether sharing is on.
  var hosted = false;
  var hubLinked = false;
  var hubSharing = false;

  // --- the player's profile (RFC 0000 increment 9; api/profile.py) ---------------
  /// What `GET /me/profile` says: null call sign, the switches, the photo's bytes.
  String? profileCallSign;
  String? profileClearedAt;
  var profileKudosReceive = true;
  var profileKudosGive = true;
  var profileLeaderboard = false;
  Uint8List? profilePhoto;
  String profilePhotoType = 'image/png';

  /// The achievements the profile hides (`hidden_achievements`).
  final profileHidden = <String>{};

  // --- the player's stats and achievements (RFC 0000 increment 11; api/stats.py) -
  /// The counters `GET /me/stats` says, by the server's names (zero when absent).
  final statsCounters = <String, int>{};
  String? statsFirstGameAt;
  String? statsLastGameAt;
  String? statsResetAt;

  /// The achievements earned: id -> when.
  final achievementsEarned = <String, String>{};

  /// The `lang` of the last `GET /me/achievements`.
  String? achievementsLang;

  /// Call signs other accounts of this site server hold (compared by their
  /// lower-case, as the server's case folding would).
  final profileTaken = <String>{'lobo'};
  var codesMade = 0;

  /// The code another field made, which `link` takes (once).
  var otherFieldCode = 'ABCD-EFGH-JKLM';

  // --- the player's chrono history and sharing consents (api/me.py) -------------
  /// `GET /me/chrono`'s fields: Campo Norte with two readings, a replica and
  /// a violation; Campo Sul with nothing but the player id.
  final chronoFields = <Map<String, Object?>>[
    {
      'field_id': '0192f3a0-0000-7000-8000-00000000f1e1',
      'field': 'Campo Norte',
      'player_id': 'p-sitemade2345',
      'readings': [
        {
          'reading_id': 'r-1',
          'replica_id': 'rep-1',
          'type': 'checkin',
          'velocity_mps': 98.5,
          'bb_weight_g': 0.25,
          'energy_j': 1.21,
          'outcome': 'pass',
          'timestamp': '2026-10-10T09:00:00+00:00',
        },
        {
          'reading_id': 'r-2',
          'replica_id': 'rep-1',
          'type': 'spotcheck',
          'velocity_mps': 110.0,
          'bb_weight_g': 0.25,
          'energy_j': 1.51,
          'outcome': 'fail',
          'timestamp': '2026-10-10T11:30:00+00:00',
        },
      ],
      'replicas': [
        {
          'replica_id': 'rep-1',
          'type': 'aeg',
          'class': 'rifle',
          'make_model': 'Tokyo Marui M4',
        },
      ],
      'violations': [
        {
          'id': 'v-1',
          'violation_type': 'over_limit',
          'energy_j': 1.51,
          'limit_j': 1.49,
          'outcome': 'warning',
          'ban_active': false,
          'ban_expires_at': null,
          'created_at': '2026-10-10T11:31:00+00:00',
        },
      ],
      'refused_readings': [
        {'reason': 'bad_signature', 'times': 2},
      ],
    },
    {
      'field_id': '0192f3a0-0000-7000-8000-00000000f2e2',
      'field': 'Campo Sul',
      'player_id': 'p-south000001',
      'readings': <Object?>[],
      'replicas': <Object?>[],
      'violations': <Object?>[],
      'refused_readings': <Object?>[],
    },
  ];

  /// Every consent record, as `consents` in `GET /me/data` lists them.
  final consentRecords = <Map<String, Object?>>[];

  /// Fields `PUT /me/consents/chrono-sharing/{field}` knows (else 404).
  late final knownFields = <String>{
    fieldId,
    '0192f3a0-0000-7000-8000-00000000f2e2',
  };

  Set<String> get liveConsents => {
    for (final c in consentRecords)
      if (c['purpose'] == 'chrono_sharing' && c['withdrawn_at'] == null)
        '${c['field_id']}',
  };

  SiteResponse? _chrono(String method, String path) {
    if (method == 'GET' && path == '/me/chrono') {
      return SiteResponse(200, {'fields': chronoFields});
    }
    final m = RegExp(r'^/me/consents/chrono-sharing/([0-9a-f-]+)$')
        .firstMatch(path);
    if (m == null) return null;
    final field = m.group(1)!;
    final live = consentRecords.where(
      (c) =>
          c['purpose'] == 'chrono_sharing' &&
          c['field_id'] == field &&
          c['withdrawn_at'] == null,
    );
    if (method == 'PUT') {
      if (!knownFields.contains(field)) {
        return const SiteResponse(404, {'detail': 'field_not_found'});
      }
      final fresh = live.isEmpty;
      if (fresh) {
        consentRecords.add({
          'purpose': 'chrono_sharing',
          'field_id': field,
          'notice_version': '2026-11',
          'given_at': '2026-11-04T10:00:00+00:00',
          'withdrawn_at': null,
        });
      }
      return SiteResponse(fresh ? 201 : 200, {
        'purpose': 'chrono_sharing',
        'field_id': field,
        'given': true,
      });
    }
    if (method == 'DELETE') {
      if (live.isEmpty) {
        return const SiteResponse(404, {'detail': 'consent_not_found'});
      }
      live.first['withdrawn_at'] = '2026-11-04T11:00:00+00:00';
      return const SiteResponse(204, null);
    }
    return null;
  }

  // --- clubs (api/clubs.py) ------------------------------------------------------
  final myUserId = '0192f3a0-0000-7000-8000-0000000000u1';

  /// Club id -> the club (club_json without my_role).
  final clubs = <String, Map<String, Object?>>{
    'club-a': {
      'id': 'club-a',
      'name': 'Corvos da Serra',
      'short_name': 'Corvos',
      'slug': 'corvos-da-serra',
      'description': 'Airsoft ao domingo de manhã.',
      'colour': '#2e7d32',
      'logo': null,
      'crest': null,
      'public_page': true,
      'hidden': false,
      'hidden_reason': null,
      'created_at': '2026-10-01T10:00:00+00:00',
    },
    'club-b': {
      'id': 'club-b',
      'name': 'Lobos do Norte',
      'short_name': 'Lobos',
      'slug': 'lobos-do-norte',
      'description': null,
      'colour': null,
      'logo': null,
      'crest': null,
      'public_page': false,
      'hidden': false,
      'hidden_reason': null,
      'created_at': '2026-10-02T10:00:00+00:00',
    },
  };

  /// Club id -> its members (member_json, by username).
  late final clubMembers = <String, List<Map<String, Object?>>>{
    'club-a': [
      _member(myUserId, username, 'admin', accepted: true),
      _member('u-2', 'rita', 'member', accepted: true),
      _member('u-3', 'tiago', 'member', accepted: false),
    ],
    'club-b': [
      _member('u-4', 'ana', 'admin', accepted: true),
      _member(myUserId, username, 'member', accepted: false),
    ],
  };

  /// Club id -> the fields where it plays.
  final clubFields = <String, List<Map<String, Object?>>>{
    'club-a': [
      {
        'id': '0192f3a0-0000-7000-8000-00000000f1e1',
        'name': 'Campo Norte',
        'slug': 'campo-norte',
        'public_page': true,
      },
    ],
  };

  /// Usernames `PUT .../members` can invite.
  final accounts = <String, String>{'joana': 'u-5', 'rita': 'u-2'};
  var _clubN = 0;

  Map<String, Object?> _member(
    String id,
    String name,
    String role, {
    required bool accepted,
  }) => {
    'user_id': id,
    'username': name,
    'role': role,
    'accepted': accepted,
    'accepted_at': accepted ? '2026-10-05T10:00:00+00:00' : null,
    'invited_at': '2026-10-04T10:00:00+00:00',
  };

  Map<String, Object?>? _mine(String clubId) =>
      clubMembers[clubId]?.where((m) => m['user_id'] == myUserId).firstOrNull;

  SiteResponse? _clubs(String method, String path, Map<String, Object?> b) {
    SiteResponse err(int status, String detail) =>
        SiteResponse(status, {'detail': detail});
    String? role(String id) {
      final m = _mine(id);
      return m != null && m['accepted'] == true ? '${m['role']}' : null;
    }

    Map<String, Object?> json(String id) => {
      ...clubs[id]!,
      if (role(id) != null) 'my_role': role(id),
    };
    if (path == '/clubs' && method == 'GET') {
      final ids =
          [
            for (final id in clubs.keys)
              if (role(id) != null) id,
          ]..sort(
            (a, b) => '${clubs[a]!['slug']}'.compareTo('${clubs[b]!['slug']}'),
          );
      return SiteResponse(200, [for (final id in ids) json(id)]);
    }
    if (path == '/clubs' && method == 'POST') {
      final slug = '${b['slug']}';
      if (!RegExp(r'^[a-z0-9](?:[a-z0-9-]{0,126}[a-z0-9])?$').hasMatch(slug)) {
        return err(400, 'slug_invalid');
      }
      if (clubs.values.any((c) => c['slug'] == slug)) {
        return err(409, 'slug_taken');
      }
      final id = 'club-n${++_clubN}';
      clubs[id] = {
        'id': id,
        'name': '${b['name']}'.trim(),
        'short_name': '${b['short_name']}'.trim(),
        'slug': slug,
        'description': b['description'],
        'colour': b['colour'],
        'logo': null,
        'crest': null,
        'public_page': false,
        'hidden': false,
        'hidden_reason': null,
        'created_at': '2026-11-04T10:00:00+00:00',
      };
      clubMembers[id] = [_member(myUserId, username, 'admin', accepted: true)];
      return SiteResponse(201, json(id));
    }
    if (path == '/me/clubs' && method == 'GET') {
      final out = <Map<String, Object?>>[];
      for (final id in clubs.keys) {
        final m = _mine(id);
        if (m == null) continue;
        out.add({
          'club_id': id,
          'slug': clubs[id]!['slug'],
          'name': clubs[id]!['name'],
          ...m,
        });
      }
      return SiteResponse(200, out);
    }
    final accept = RegExp(r'^/me/clubs/([^/]+)/accept$').firstMatch(path);
    if (accept != null && method == 'POST') {
      final m = _mine(accept.group(1)!);
      if (m == null) return err(404, 'invitation_not_found');
      m['accepted'] = true;
      m['accepted_at'] = '2026-11-04T10:00:00+00:00';
      return SiteResponse(200, m);
    }
    final one = RegExp(r'^/clubs/([^/]+)(/members(?:/([^/]+))?)?$')
        .firstMatch(path);
    if (one == null) return null;
    final id = one.group(1)!;
    if (!clubs.containsKey(id)) return err(404, 'club_not_found');
    final r = role(id);
    final visible = clubs[id]!['public_page'] == true;
    if (one.group(2) == null) {
      if (method == 'GET') {
        if (r == null && !visible) return err(404, 'club_not_found');
        return SiteResponse(200, {
          ...json(id),
          'fields': clubFields[id] ?? const [],
        });
      }
      if (r == null && !visible) return err(404, 'club_not_found');
      if (r != 'admin') return err(403, 'club_admin_required');
      if (method == 'PATCH') {
        final colour = b['colour'];
        if (colour is String &&
            colour.isNotEmpty &&
            !RegExp(r'^#[0-9a-f]{6}$').hasMatch(colour.toLowerCase())) {
          return err(400, 'colour_invalid');
        }
        for (final k in ['name', 'short_name', 'description', 'public_page']) {
          if (b.containsKey(k)) clubs[id]![k] = b[k];
        }
        if (b.containsKey('colour')) {
          clubs[id]!['colour'] = colour == '' ? null : colour;
        }
        return SiteResponse(200, json(id));
      }
      if (method == 'DELETE') {
        clubs.remove(id);
        clubMembers.remove(id);
        return const SiteResponse(204, null);
      }
      return null;
    }
    final members = clubMembers[id]!;
    int admins(String without) => members
        .where(
          (m) =>
              m['role'] == 'admin' &&
              m['accepted'] == true &&
              m['user_id'] != without,
        )
        .length;
    if (one.group(3) == null) {
      if (method == 'GET') {
        if (r == null) return err(404, 'club_not_found');
        return SiteResponse(200, [
          for (final m in members)
            if (r == 'admin' || m['accepted'] == true) m,
        ]);
      }
      if (method == 'PUT') {
        if (r != 'admin') return err(403, 'club_admin_required');
        final name = '${b['username']}'.trim().toLowerCase();
        final existing = members
            .where((m) => m['username'] == name)
            .firstOrNull;
        if (existing != null) {
          if (existing['role'] == 'admin' &&
              existing['accepted'] == true &&
              admins('${existing['user_id']}') == 0) {
            return err(409, 'last_admin');
          }
          existing['role'] = b['role'];
          return SiteResponse(200, existing);
        }
        final uid = accounts[name];
        if (uid == null) return err(404, 'user_not_found');
        final m = _member(uid, name, '${b['role']}', accepted: false);
        members.add(m);
        return SiteResponse(201, m);
      }
      return null;
    }
    if (method != 'DELETE') return null;
    final uid = one.group(3)!;
    if (uid != myUserId && r != 'admin') return err(403, 'club_admin_required');
    final m = members.where((x) => x['user_id'] == uid).firstOrNull;
    if (m == null) return err(404, 'member_not_found');
    if (m['role'] == 'admin' && m['accepted'] == true && admins(uid) == 0) {
      return err(409, 'last_admin');
    }
    members.remove(m);
    return const SiteResponse(204, null);
  }

  SiteResponse? _noticeAndHub(
    String method,
    String path,
    Map<String, Object?> b,
  ) {
    SiteResponse err(int status, String detail) =>
        SiteResponse(status, {'detail': detail});
    switch ('$method $path') {
      case 'GET /me':
        return SiteResponse(200, {
          'id': 'u1',
          'username': username,
          if (noticeStatus != null)
            'notice': {
              'status': noticeStatus,
              'version': noticeStatus == 'missing' ? null : noticeShownVersion,
              'current_version': noticeVersion,
              'shown_at': noticeStatus == 'missing'
                  ? null
                  : '2026-10-01T10:00:00+00:00',
              'notice_published': noticeTexts.isNotEmpty,
            },
        });
      case 'POST /me/notice':
        if (changeNoticeOnAck != null) {
          noticeVersion = changeNoticeOnAck!;
          changeNoticeOnAck = null;
        }
        if (b['notice_version'] != noticeVersion) {
          return SiteResponse(409, {
            'detail': 'notice_version_changed',
            'current_version': noticeVersion,
          });
        }
        noticeStatus = 'current';
        noticeShownVersion = noticeVersion;
        return SiteResponse(200, {
          'status': 'current',
          'version': noticeVersion,
          'current_version': noticeVersion,
          'shown_at': '2026-10-29T10:00:00+00:00',
        });
      case 'GET /me/hub-share':
        if (!hosted) return err(404, 'not_hosted');
        return SiteResponse(200, _hub());
      case 'POST /me/hub-share/code':
        if (!hosted) return err(404, 'not_hosted');
        hubLinked = true; // a code makes the person if the account had none
        codesMade++;
        return SiteResponse(201, {
          'code': 'WXYZ-2345-QRST',
          'expires_at': '2026-10-29T10:15:00+00:00',
          'expires_in': 900,
        });
      case 'POST /me/hub-share/link':
        if (!hosted) return err(404, 'not_hosted');
        if (b['code'] != otherFieldCode) return err(400, 'invalid_code');
        if (hubLinked) return err(409, 'already_linked');
        hubLinked = true;
        return SiteResponse(200, _hub());
      case 'DELETE /me/hub-share':
        if (!hosted) return err(404, 'not_hosted');
        if (!hubLinked) return err(404, 'not_linked');
        hubLinked = false;
        hubSharing = false;
        return const SiteResponse(204, null);
    }
    return null;
  }

  // --- uploaded game sessions and tracks (RFC 0000 increment 10; api/personal_sessions.py) ---
  /// The sessions the account holds, by the phone's `local_id`, with the server's id.
  final uploadedSessions = <String, Map<String, Object?>>{};

  /// The tracks, by the server's session id (the body as sent).
  final uploadedTracks = <String, Map<String, Object?>>{};

  /// What `POST /me/sessions` answers for `matched`.
  var sessionMatched = false;

  /// The most a track body may hold, as the server's.
  static const maxTrackPoints = 20000;

  SiteResponse? _sessionRoutes(
    String method,
    String path,
    Object? body,
    String? bearer,
  ) {
    if (!path.startsWith('/me/sessions')) return null;
    if (bearer == null || !_access.contains(bearer)) {
      return SiteResponse(401, {'detail': 'not_authenticated'});
    }
    SiteResponse err(int status, String detail) =>
        SiteResponse(status, {'detail': detail});
    final b = body is Map ? body.cast<String, Object?>() : <String, Object?>{};
    if (method == 'POST' && path == '/me/sessions') {
      final local = b['local_id'];
      if (local is! String || b.containsKey('track') || b['entries'] is! List) {
        return err(422, 'bad_body');
      }
      final had = uploadedSessions[local];
      final row = had ?? {'id': 'srv-${uploadedSessions.length + 1}'};
      uploadedSessions[local] = {...row, 'body': b};
      return SiteResponse(had == null ? 201 : 200, {
        'id': row['id'],
        'local_id': local,
        'matched': sessionMatched,
        'expires_at': '2027-12-10T15:50:00+00:00',
      });
    }
    final track = RegExp(r'^/me/sessions/([^/]+)/track$').firstMatch(path);
    final one = RegExp(r'^/me/sessions/([^/]+)$').firstMatch(path);
    final known = uploadedSessions.values.map((r) => r['id']);
    if (track != null) {
      final id = track.group(1)!;
      if (!known.contains(id)) return err(404, 'session_not_found');
      if (method == 'PUT') {
        final pts = b['points'];
        if (pts is! List || pts.isEmpty || pts.length > maxTrackPoints) {
          return err(422, 'bad_track');
        }
        uploadedTracks[id] = b;
        return SiteResponse(200, {
          'point_count': pts.length,
          'uploaded_at': '2026-12-10T16:00:00+00:00',
        });
      }
      if (method == 'DELETE') {
        uploadedTracks.remove(id);
        return const SiteResponse(204, null);
      }
    }
    if (one != null && method == 'GET') {
      final id = one.group(1)!;
      final row = uploadedSessions.values
          .where((r) => r['id'] == id)
          .firstOrNull;
      if (row == null) return err(404, 'session_not_found');
      return SiteResponse(200, {
        'id': id,
        'matched': sessionMatched,
        'game': sessionMatched
            ? {'id': kudosGameId, 'name': 'Domingo de manhã', 'state': 'ended'}
            : null,
      });
    }
    if (one != null && method == 'DELETE') {
      final id = one.group(1)!;
      if (!known.contains(id)) return err(404, 'session_not_found');
      uploadedSessions.removeWhere((_, r) => r['id'] == id);
      uploadedTracks.remove(id);
      return const SiteResponse(204, null);
    }
    return null;
  }

  /// The catalogue the stand-in serves: id, tier, counter rule (stat, need)
  /// and the name and description in each language (a short copy of the
  /// server's `achievements.py`).
  static const _catalogue =
      <(String, String, String?, int, Map<String, List<String>>)>[
        (
          'first_game',
          'bronze',
          'games_played',
          1,
          {
            'pt': [
              'Primeiro jogo',
              'Um jogo terminado com participação registada.',
            ],
            'en': ['First game', 'A finished game the field recorded you in.'],
            'de': [
              'Erstes Spiel',
              'Ein beendetes Spiel mit erfasster Teilnahme.',
            ],
            'zh-tw': ['第一場遊戲', '完成一場由場地記錄你參與的遊戲。'],
          },
        ),
        (
          'games_10',
          'bronze',
          'games_played',
          10,
          {
            'pt': [
              '10 jogos',
              'Dez jogos terminados com participação registada.',
            ],
            'en': ['10 games', 'Ten finished games with your part recorded.'],
            'de': [
              '10 Spiele',
              'Zehn beendete Spiele mit erfasster Teilnahme.',
            ],
            'zh-tw': ['10 場遊戲', '完成十場有參與記錄的遊戲。'],
          },
        ),
        (
          'no_respawn',
          'silver',
          null,
          0,
          {
            'pt': [
              'Sem reentrar',
              'Um jogo com reentradas terminado sem nenhuma.',
            ],
            'en': [
              'Never respawned',
              'A game with respawns finished without one.',
            ],
            'de': [
              'Ohne Respawn',
              'Ein Spiel mit Respawns ohne einen einzigen.',
            ],
            'zh-tw': ['不曾重生', '在有重生機制的遊戲中一次都沒有重生。'],
          },
        ),
        (
          'ten_hours',
          'silver',
          'time_played_ms',
          36000000,
          {
            'pt': ['Dez horas em jogo', 'Dez horas de jogos terminados.'],
            'en': ['Ten hours in the field', 'Ten hours of finished games.'],
            'de': ['Zehn Stunden im Spiel', 'Zehn Stunden beendeter Spiele.'],
            'zh-tw': ['十小時', '累計十小時已結束的遊戲時間。'],
          },
        ),
      ];

  /// The stats endpoints (api/stats.py), or null for another path.
  SiteResponse? _statsRoutes(
    String method,
    String path,
    Map<String, String> query,
    String? bearer,
  ) {
    if (!path.startsWith('/me/stats') && path != '/me/achievements') {
      return null;
    }
    if (bearer == null || !_access.contains(bearer)) {
      return SiteResponse(401, {'detail': 'not_authenticated'});
    }
    Map<String, Object?> statsJson() => {
      for (final n in const [
        'games_played',
        'wins',
        'losses',
        'draws',
        'time_played_ms',
        'respawns',
        'heals_received',
        'tags_lost',
        'tags_recovered',
        'vip_extractions',
        'money_collected',
        'money_deposited',
        'chrono_passes',
      ])
        n: statsCounters[n] ?? 0,
      'first_game_at': statsFirstGameAt,
      'last_game_at': statsLastGameAt,
      'reset_at': statsResetAt,
    };
    switch ('$method $path') {
      case 'GET /me/stats':
        return SiteResponse(200, statsJson());
      case 'POST /me/stats/reset':
        statsCounters.clear();
        statsFirstGameAt = statsLastGameAt = null;
        statsResetAt = '2026-12-10T12:00:00+00:00';
        return SiteResponse(200, statsJson());
      case 'GET /me/achievements':
        final lang = query['lang'] ?? 'en';
        achievementsLang = lang;
        return SiteResponse(200, {
          'language': lang,
          'achievements': [
            for (final (id, tier, stat, need, texts) in _catalogue)
              {
                'id': id,
                'tier': tier,
                'name': (texts[lang] ?? texts['en']!)[0],
                'description': (texts[lang] ?? texts['en']!)[1],
                'earned': achievementsEarned.containsKey(id),
                'earned_at': achievementsEarned[id],
                'hidden': profileHidden.contains(id),
                'progress': stat == null
                    ? null
                    : {
                        'stat': stat,
                        'have': (statsCounters[stat] ?? 0) < need
                            ? (statsCounters[stat] ?? 0)
                            : need,
                        'need': need,
                      },
              },
          ],
        });
    }
    return SiteResponse(405, {'detail': 'method_not_allowed'});
  }

  // --- kudos, the inbox and leaderboards (RFC 0000 increment 12; api/kudos.py, notifications.py, leaderboards.py) ---
  /// The site's own game of the matched session, and what the candidates call says.
  final kudosGameId = '0192f3a0-0000-7000-8000-0000000000aa';
  var kudosOpen = true;
  var kudosCanGive = true;
  DateTime? kudosWindowEnds = DateTime.utc(2026, 12, 17, 12);

  /// The players the candidates list holds (`user_id`, `call_sign`).
  final kudosCandidates = <Map<String, Object?>>[];

  /// The user ids already given kudos, and the kudos the account received and gave.
  final kudosGivenTo = <String>{};
  final kudosReceived = <Map<String, Object?>>[];
  final kudosGivenList = <Map<String, Object?>>[];

  /// The inbox (`id`, `kind`, `created_at`, `read_at`, `text`).
  final inbox = <Map<String, Object?>>[];
  String? inboxLang;

  /// The field's boards (`id`, `title`, `metrics`, `starts_at`, `ends_at`,
  /// `public`, `frozen`, `published`), the rows of each by id and how many
  /// chose not to appear.
  final boards = <Map<String, Object?>>[];
  final boardRows = <String, List<Map<String, Object?>>>{};
  var boardHidden = 0;

  int get inboxUnread => inbox.where((n) => n['read_at'] == null).length;

  SiteResponse? _socialRoutes(
    String method,
    String path,
    Map<String, String> query,
    Object? body,
    String? bearer,
  ) {
    final games = RegExp(r'^/games/([^/]+)/kudos(?:-candidates|/([^/]+))$')
        .firstMatch(path);
    final isBoards =
        path.startsWith('/leaderboards/') ||
        RegExp(r'^/fields/[^/]+/leaderboards$').hasMatch(path);
    if (games == null &&
        !isBoards &&
        path != '/me/kudos' &&
        !path.startsWith('/me/notifications')) {
      return null;
    }
    if (bearer == null || !_access.contains(bearer)) {
      return SiteResponse(401, {'detail': 'not_authenticated'});
    }
    SiteResponse err(int status, String detail) =>
        SiteResponse(status, {'detail': detail});
    final b = body is Map ? body.cast<String, Object?>() : <String, Object?>{};
    if (games != null) {
      if (games.group(1) != kudosGameId) return err(403, 'not_in_game');
      final target = games.group(2);
      if (target == null && method == 'GET') {
        return SiteResponse(200, {
          'game': kudosGameId,
          'open': kudosOpen,
          'window_ends_at': kudosWindowEnds?.toIso8601String(),
          'can_give': kudosCanGive,
          'candidates': [
            for (final c in kudosCandidates)
              {...c, 'given': kudosGivenTo.contains(c['user_id'])},
          ],
        });
      }
      if (target != null && method == 'POST') {
        if (!kudosCanGive) return err(403, 'kudos_give_off');
        if (!kudosOpen) return err(410, 'kudos_window_closed');
        final c = kudosCandidates
            .where((c) => c['user_id'] == target)
            .firstOrNull;
        if (c == null) return err(403, 'not_in_game');
        if (!kudosGivenTo.add(target)) return err(409, 'kudos_given');
        kudosGivenList.add({
          'id': 'k${kudosGivenList.length + 1}',
          'to_call_sign': c['call_sign'],
          'game': {'id': kudosGameId, 'name': 'Domingo de manhã'},
          'created_at': '2026-12-10T12:00:00+00:00',
        });
        return SiteResponse(201, {
          'id': 'k${kudosGivenList.length}',
          'receiver': target,
          'call_sign': c['call_sign'],
          'created_at': '2026-12-10T12:00:00+00:00',
        });
      }
    }
    switch ('$method $path') {
      case 'GET /me/kudos':
        return SiteResponse(200, {
          'received': kudosReceived,
          'given': kudosGivenList,
        });
      case 'GET /me/notifications':
        inboxLang = query['lang'];
        return SiteResponse(200, {
          'unread': inboxUnread,
          'notifications': inbox,
        });
      case 'POST /me/notifications/read':
        final ids = b['ids'];
        for (final n in inbox) {
          if (ids is! List || ids.isEmpty || ids.contains(n['id'])) {
            n['read_at'] ??= '2026-12-10T12:05:00+00:00';
          }
        }
        return SiteResponse(200, {'unread': inboxUnread});
    }
    if (method == 'GET' &&
        RegExp(r'^/fields/[^/]+/leaderboards$').hasMatch(path)) {
      return SiteResponse(200, {'boards': boards});
    }
    final one = RegExp(r'^/leaderboards/([^/]+)$').firstMatch(path);
    if (one != null && method == 'GET') {
      final board = boards.where((x) => x['id'] == one.group(1)).firstOrNull;
      if (board == null) return err(404, 'leaderboard_not_found');
      return SiteResponse(200, {
        ...board,
        'hidden_count': boardHidden,
        'rows': boardRows[board['id']] ?? const [],
      });
    }
    return SiteResponse(405, {'detail': 'method_not_allowed'});
  }

  /// The profile's endpoints (api/profile.py), or null for another path.
  SiteResponse? _profileRoutes(
    String method,
    String path,
    Object? body,
    String? bearer,
  ) {
    if (!path.startsWith('/me/profile') && !path.startsWith('/profiles/')) {
      return null;
    }
    if (bearer == null || !_access.contains(bearer)) {
      return SiteResponse(401, {'detail': 'not_authenticated'});
    }
    SiteResponse err(int status, String detail) =>
        SiteResponse(status, {'detail': detail});
    final b = body is Map ? body.cast<String, Object?>() : <String, Object?>{};
    switch ('$method $path') {
      case 'GET /me/profile':
        return SiteResponse(200, _profileJson());
      case 'PATCH /me/profile':
        if (b.containsKey('call_sign')) {
          final text = b['call_sign'] as String?;
          if (text == null) {
            profileCallSign = null;
            profileLeaderboard = false;
          } else {
            if (text.length < 2 || text.length > 24 || text.contains('!')) {
              return err(422, 'bad_call_sign');
            }
            if (profileTaken.contains(text.toLowerCase())) {
              return err(409, 'call_sign_taken');
            }
            profileCallSign = text;
            profileClearedAt = null;
          }
        }
        if (b['leaderboard_opt_in'] == true && profileCallSign == null) {
          return err(422, 'call_sign_required');
        }
        if (b['hidden_achievements'] is List) {
          profileHidden
            ..clear()
            ..addAll((b['hidden_achievements']! as List).cast<String>());
        }
        profileKudosReceive =
            b['kudos_receive'] as bool? ?? profileKudosReceive;
        profileKudosGive = b['kudos_give'] as bool? ?? profileKudosGive;
        profileLeaderboard =
            b['leaderboard_opt_in'] as bool? ?? profileLeaderboard;
        return SiteResponse(200, _profileJson());
      case 'PUT /me/profile/photo':
        if (body is! RawBody) return err(422, 'bad_body');
        if (body.bytes.length > 1024 * 1024) return err(413, 'too big');
        if (body.bytes.length < 8) return err(422, 'damaged');
        profilePhoto = body.bytes;
        profilePhotoType = body.contentType;
        return SiteResponse(200, _profileJson()['photo']);
      case 'DELETE /me/profile/photo':
        profilePhoto = null;
        return const SiteResponse(204, null);
    }
    if (method == 'GET' && path.endsWith('/photo') && profilePhoto != null) {
      return SiteResponse(200, null, bytes: profilePhoto);
    }
    return err(404, 'photo_not_found');
  }

  Map<String, Object?> _profileJson() => {
    'user_id': 'u-1',
    'call_sign': profileCallSign,
    'call_sign_cleared_at': profileClearedAt,
    'kudos_receive': profileKudosReceive,
    'kudos_give': profileKudosGive,
    'leaderboard_opt_in': profileLeaderboard,
    'hidden_achievements': profileHidden.toList(),
    'photo': profilePhoto == null
        ? null
        : {
            'content_type': profilePhotoType,
            'width': 128,
            'height': 128,
            'bytes': profilePhoto!.length,
            'uploaded_at': '2026-12-10T10:00:00+00:00',
          },
  };

  Map<String, Object?> _hub() => {
    'linked': hubLinked,
    'linked_at': hubLinked ? '2026-10-20T09:00:00+00:00' : null,
    'sharing': hubLinked && hubSharing,
  };

  /// The account's own login methods (api/login_methods.py, api/me.py,
  /// api/auth.py), or null for any other request.
  SiteResponse? _loginMethods(
    String method,
    String path,
    Map<String, Object?> b,
    String? bearer,
  ) {
    SiteResponse err(int status, String detail) =>
        SiteResponse(status, {'detail': detail});
    // A change with a password sends it; without one it needs a proof.
    SiteResponse? checkConfirm() {
      if (passwordSet) {
        return b['password'] == accountPassword
            ? null
            : err(403, 'invalid_password');
      }
      return confirmed ? null : err(403, 'confirmation_required');
    }

    const ok = SiteResponse(204, null);
    final id = RegExp(r'^/me/passkeys/([^/]+)$').firstMatch(path)?.group(1);
    final provider = RegExp(r'^/me/identities/([a-z]+)$')
        .firstMatch(path)
        ?.group(1);
    switch ('$method $path') {
      case 'GET /me/login-methods':
        return SiteResponse(200, {
          'password': {'set': passwordSet, 'login_enabled': true},
          'identities': identities,
          'passkeys': passkeys,
          'totp_enabled': totpEnabled,
          'available_providers': offers['oidc'],
          'mfa': false,
          'step_up_needed': stepUpGuard && !_steppedUp,
        });
      case 'POST /me/passkeys/options':
        if (stepUpGuard && !_steppedUp) return err(403, 'mfa_required');
        return checkConfirm() ??
            const SiteResponse(200, {
              'options': {'challenge': 'chal-new', 'rpId': 'site.test'},
              'challenge_token': 'tok-add',
            });
      case 'POST /me/passkeys':
        final c = b['credential'];
        if (b['challenge_token'] != 'tok-add' || c is! Map) {
          return err(400, 'passkey_invalid');
        }
        passkeys.add({
          'id': 'k${++_n}',
          'name': b['name'] ?? 'Passkey ${passkeys.length + 1}',
          'backed_up': true,
          'created_at': '2026-10-28T10:00:00+00:00',
          'last_used_at': null,
        });
        return SiteResponse(201, passkeys.last);
      case 'POST /auth/stepup/passkey/options':
        return const SiteResponse(200, {
          'options': {'challenge': 'chal-up', 'rpId': 'site.test'},
          'challenge_token': 'tok-up',
        });
      case 'POST /auth/stepup/passkey':
        confirmed = true;
        _steppedUp = true;
        return const SiteResponse(200, {'mfa': true});
      case 'POST /auth/stepup/totp':
        if (b['code'] != code) return err(401, 'invalid_code');
        confirmed = true;
        _steppedUp = true;
        return const SiteResponse(200, {'mfa': true});
      case 'POST /me/password':
        if (passwordSet && b['password'] != accountPassword) {
          return err(403, 'invalid_password');
        }
        if (!passwordSet && !confirmed) {
          return err(403, 'confirmation_required');
        }
        if ('${b['new_password']}'.length < 10) {
          return err(400, 'password_too_short');
        }
        passwordSet = true;
        accountPassword = '${b['new_password']}';
        return ok;
      case 'DELETE /me/password':
        final bad = checkConfirm();
        if (bad != null) return bad;
        if (identities.isEmpty && passkeys.isEmpty) {
          return err(409, 'last_login_method');
        }
        passwordSet = false;
        return ok;
      case 'POST /auth/totp/enrol':
        final bad = checkConfirm();
        if (bad != null) return bad;
        totpPending = true;
        return const SiteResponse(200, {
          'secret': 'JBSWY3DPEHPK3PXP',
          'otpauth_uri':
              'otpauth://totp/Atalaia:falcao?secret=JBSWY3DPEHPK3PXP',
          'digits': 6,
          'period_s': 30,
        });
      case 'POST /auth/totp/confirm':
        if (!totpPending) return err(409, 'totp_not_pending');
        if (b['code'] != code) return err(401, 'invalid_code');
        totpEnabled = true;
        totpPending = false;
        return ok;
      case 'POST /auth/totp/disable':
        final bad = checkConfirm();
        if (bad != null) return bad;
        if (b['code'] != code) return err(401, 'invalid_code');
        totpEnabled = false;
        return ok;
    }
    if (provider != null && method == 'DELETE') {
      final bad = checkConfirm();
      if (bad != null) return bad;
      final i = identities.indexWhere((x) => x['provider'] == provider);
      if (i < 0) return err(404, 'identity_not_found');
      if (!passwordSet && identities.length + passkeys.length < 2) {
        return err(409, 'last_login_method');
      }
      identities.removeAt(i);
      return ok;
    }
    if (id != null) {
      final i = passkeys.indexWhere((x) => x['id'] == id);
      if (i < 0) return err(404, 'passkey_not_found');
      if (method == 'PATCH') {
        passkeys[i] = {...passkeys[i], 'name': b['name']};
        return SiteResponse(200, passkeys[i]);
      }
      if (method == 'DELETE') {
        final bad = checkConfirm();
        if (bad != null) return bad;
        passkeys.removeAt(i);
        return ok;
      }
    }
    return null;
  }

  SiteHttp http(Uri origin) => _FakeSiteHttp(this);

  SiteResponse handle(
    String method,
    String fullPath,
    Object? body,
    String? bearer,
    String? refresh,
  ) {
    final cut = fullPath.indexOf('?');
    final path = cut < 0 ? fullPath : fullPath.substring(0, cut);
    final query = cut < 0
        ? const <String, String>{}
        : Uri.splitQueryString(fullPath.substring(cut + 1));
    requests.add('$method $path');
    bodies['$method $path'] = body;
    final b = body is Map ? body.cast<String, Object?>() : <String, Object?>{};
    SiteResponse err(int status, String detail) =>
        SiteResponse(status, {'detail': detail});
    final refused = refusals.remove('$method $path');
    if (refused != null) return err(refused.$1, refused.$2);
    final stats = _statsRoutes(method, path, query, bearer);
    if (stats != null) return stats;
    final profile = _profileRoutes(method, path, body, bearer);
    if (profile != null) return profile;
    final social = _socialRoutes(method, path, query, body, bearer);
    if (social != null) return social;
    final sessionsReply = _sessionRoutes(method, path, body, bearer);
    if (sessionsReply != null) return sessionsReply;
    switch ('$method $path') {
      case 'GET /auth/methods':
        return SiteResponse(200, offers);
      case 'GET /privacy-notice':
        // Public: the operator's text in the language asked for, else in the
        // first one it has (CONS-5).
        if (noticeTexts.isEmpty) {
          return err(404, 'privacy_notice_not_published');
        }
        final asked = query['lang'] ?? 'pt';
        noticeLangsAsked.add(asked);
        final lang = noticeTexts.containsKey(asked)
            ? asked
            : noticeTexts.keys.first;
        return SiteResponse(200, {
          'version': noticeVersion,
          'lang': lang,
          'requested_lang': asked,
          'available': noticeTexts.keys.toList(),
          'markdown': noticeTexts[lang],
          'html': '',
          'url': 'https://campo.example.pt/privacy?lang=$lang',
        });
      case 'POST /auth/oidc/google/start':
      case 'POST /auth/oidc/microsoft/start':
        if (b['purpose'] != 'login' &&
            (bearer == null || !_access.contains(bearer))) {
          return err(401, 'not_authenticated');
        }
        if (b['purpose'] == 'link' &&
            passwordSet &&
            b['password'] != accountPassword) {
          return err(403, 'invalid_password');
        }
        if (startValidationError) {
          return SiteResponse(422, {
            'detail': [
              {
                'loc': ['body', 'return_to'],
                'msg': 'String should have at most 400 characters',
                'type': 'string_too_long',
              },
            ],
          });
        }
        // A server before the notice version (or before APP-4) refuses the
        // field (422), naming every one it does not know, as FastAPI does.
        final unknown = [
          if (b.containsKey('notice_version') && !startTakesNoticeVersion)
            'notice_version',
          if (b.containsKey('app_challenge') && !startTakesAppChallenge)
            'app_challenge',
        ];
        if (unknown.isNotEmpty) {
          return SiteResponse(422, {
            'detail': [
              for (final f in unknown)
                {
                  'loc': ['body', f],
                  'msg': 'Extra inputs are not permitted',
                  'type': 'extra_forbidden',
                },
            ],
          });
        }
        if (b.containsKey('notice_version') &&
            b['notice_version'] != noticeVersion) {
          return err(409, 'notice_version_changed');
        }
        lastAppChallenge = b['app_challenge'] as String?;
        lastNoticeVersion = b['notice_version'] as String?;
        lastReturnTo = '${b['return_to']}';
        lastStartPurpose = '${b['purpose']}';
        lastStartNoticeSeen = b['notice_seen'] == true;
        lastStartAge = b['age_confirmed'] == true;
        final p = path.split('/')[3];
        return SiteResponse(200, {
          'authorization_url': 'https://accounts.example/auth?p=$p',
          'browser_url':
              '${Uri.parse('${b['return_to']}').origin}/api/v1/auth/oidc/$p/browser?x=bind&s=state',
        });
      case 'POST /auth/oidc/complete':
        if (b['ticket'] != goodTicket) return err(401, 'invalid_ticket');
        lastVerifier = b['verifier'] as String?;
        final challenge = lastAppChallenge;
        if (challenge != null &&
            (lastVerifier == null ||
                verifierChallenge(lastVerifier!) != challenge)) {
          return err(401, 'invalid_ticket');
        }
        return _session();
      case 'POST /auth/passkey/login/options':
        return const SiteResponse(200, {
          'options': {'challenge': 'chal', 'rpId': 'site.test'},
          'challenge_token': 'tok-login',
        });
      case 'POST /auth/passkey/login':
        final c = b['credential'];
        if (b['challenge_token'] != 'tok-login' ||
            c is! Map ||
            c['id'] != goodCredential) {
          return err(401, 'invalid_passkey');
        }
        return _session();
      case 'POST /auth/register':
        // api/auth.py (LEG-*): 16 or older and the notice shown, the notice
        // version checked, the name free.
        lastRegister = b;
        if (b['age_confirmed'] != true) {
          return err(400, 'age_confirmation_required');
        }
        if (b['notice_seen'] != true) return err(400, 'notice_required');
        if (b.containsKey('notice_version') &&
            b['notice_version'] != noticeVersion) {
          return SiteResponse(409, {
            'detail': 'notice_version_changed',
            'current_version': noticeVersion,
          });
        }
        if (b['username'] == username ||
            registered.containsKey(b['username'])) {
          return err(409, 'username_or_email_taken');
        }
        registered['${b['username']}'] = '${b['password']}';
        return SiteResponse(201, {'id': 'u2', 'username': b['username']});
      case 'POST /auth/login':
        final isNew = registered[b['username']] == b['password'];
        if (!isNew &&
            (b['username'] != username || b['password'] != password)) {
          return err(401, 'invalid_credentials');
        }
        if (totp) {
          return const SiteResponse(200, {
            'totp_required': true,
            'totp_session': 'totp-step',
          });
        }
        return _session();
      case 'POST /auth/login/totp':
        if (b['totp_session'] != 'totp-step') {
          return err(401, 'invalid_totp_session');
        }
        if (b['code'] != code) return err(401, 'invalid_code');
        return _session();
      case 'POST /auth/refresh':
        refreshes++;
        if (refresh == null) return err(401, 'invalid_refresh_token');
        if (_spent.contains(refresh)) {
          // A replay: the whole session ends (api/auth.py).
          sessionEnded = true;
          _live.clear();
          _access.clear();
          return err(401, 'invalid_refresh_token');
        }
        if (!_live.remove(refresh)) return err(401, 'invalid_refresh_token');
        _spent.add(refresh);
        return _session();
      case 'POST /auth/logout':
        _access.remove(bearer);
        _live.clear();
        return const SiteResponse(204, null);
    }
    if (bearer == null || !_access.contains(bearer)) {
      return err(401, 'not_authenticated');
    }
    final login = _loginMethods(method, path, b, bearer);
    if (login != null) return login;
    final own = _noticeAndHub(method, path, b);
    if (own != null) return own;
    final chrono = _chrono(method, path);
    if (chrono != null) return chrono;
    final club = _clubs(method, path, b);
    if (club != null) return club;
    final regPath = RegExp(
      r'^/fields/([0-9a-f-]+)/scheduled-games/([0-9a-f-]+)/registrations$',
    ).firstMatch(path);
    if (method == 'POST' && regPath != null) {
      final gid = regPath.group(2)!;
      final g = games.where((x) => x['id'] == gid).firstOrNull;
      if (g == null) return err(404, 'scheduled_game_not_found');
      if (g['registration_open'] != true) {
        return err(409, 'registration_closed');
      }
      if (regs.values.any(
        (r) => r['scheduled_game_id'] == gid && r['status'] == 'registered',
      )) {
        return err(409, 'already_registered');
      }
      if (g['federation'] == 'required' && b['federation_number'] == null) {
        return err(400, 'federation_number_required');
      }
      final rule = apdRule;
      if (rule != null && rule['register'] == true) {
        final accepted = rule['accepted'] as List?;
        if (b['membership_number'] == null && b['federation_number'] == null) {
          return err(400, 'membership_missing');
        }
        if (accepted != null && !accepted.contains(b['apd_id'])) {
          return err(400, 'apd_not_accepted');
        }
      }
      final id =
          '0192f3a0-0000-7000-8000-0000000a${(++_n).toString().padLeft(4, '0')}';
      final r = <String, Object?>{
        'id': id,
        'scheduled_game_id': gid,
        'player_id': linked[fieldId] ??= 'p-sitemade2345',
        'display_name': b['display_name'],
        'team_preference': b['team_preference'],
        'federation_number': b['membership_number'] ?? b['federation_number'],
        'apd_id': b['apd_id'],
        'membership_expires': b['membership_expires'],
        'status': 'registered',
        'replicas': [
          for (final x in (b['replicas'] as List?) ?? const [])
            {...(x as Map).cast<String, Object?>(), 'state': null},
        ],
      };
      regs[id] = r;
      return SiteResponse(201, _withTicket(r));
    }
    final bind = RegExp(r'^/me/registrations/([0-9a-f-]+)/binding$')
        .firstMatch(path);
    if (bind != null && method == 'PUT') {
      // The registering phone's key (TKB-1); an older site server has no
      // such call ([bindingSupported] false: 404).
      final r = regs[bind.group(1)];
      if (!bindingSupported) return err(404, 'Not Found');
      if (r == null) return err(404, 'registration_not_found');
      r['binding_key'] = b['binding_key'];
      return SiteResponse(200, _regJson(r));
    }
    final mine = RegExp(r'^/me/registrations/([0-9a-f-]+)(/ticket)?$')
        .firstMatch(path);
    if (mine != null) {
      final r = regs[mine.group(1)];
      if (r == null) return err(404, 'registration_not_found');
      if (mine.group(2) != null && method == 'POST') {
        return SiteResponse(200, _withTicket(r));
      }
      if (method == 'PATCH') {
        for (final k in [
          'display_name',
          'team_preference',
          'federation_number',
          'apd_id',
          'membership_expires',
        ]) {
          if (b.containsKey(k)) r[k] = b[k];
        }
        if (b['replicas'] is List) {
          r['replicas'] = [
            for (final x in b['replicas']! as List)
              {...(x as Map).cast<String, Object?>(), 'state': null},
          ];
        }
        return SiteResponse(200, _regJson(r));
      }
      if (method == 'DELETE') {
        r['status'] = 'cancelled';
        return const SiteResponse(204, null);
      }
    }
    switch ('$method $path') {
      case 'GET /fields-by-slug/campo-norte':
        return SiteResponse(200, {'field': _field(), 'games': games});
      case 'GET /me/data':
        // Only the parts the app reads: the player's own game history
        // (services/history.player_history), oldest first, and the consents
        // (withdrawn ones stay, with their withdrawn_at).
        return SiteResponse(200, {
          'game_history': history,
          'consents': consentRecords,
        });
      case 'GET /me/registrations':
        return SiteResponse(200, [for (final r in regs.values) _regJson(r)]);
      case 'GET /me/player-ids':
        return SiteResponse(200, {
          'player_ids': [
            for (final e in linked.entries)
              {'field_id': e.key, 'player_id': e.value, 'linked_at': 'x'},
          ],
          'claims': claims,
        });
      case 'POST /me/player-ids':
        if (linked.containsKey(b['field_id'])) {
          return err(409, 'player_id_exists');
        }
        final c = {
          'id': 'c${++_n}',
          'field_id': b['field_id'],
          'player_id': b['player_id'],
          'status': 'pending',
        };
        claims.add(c);
        return SiteResponse(202, c);
    }
    return err(404, 'Not Found');
  }
}

class _FakeSiteHttp implements SiteHttp {
  _FakeSiteHttp(this.site);
  final FakeSite site;

  @override
  Future<SiteResponse> send(
    String method,
    String path, {
    Object? body,
    String? bearer,
    String? refreshToken,
  }) async {
    if (site.offline) throw SiteException(0, 'offline');
    return site.handle(method, path, body, bearer, refreshToken);
  }
}

/// [site] over real HTTP on 127.0.0.1 (a free port), for the dart:io client:
/// the refresh token as the `__Secure-atalaia_refresh` cookie, as the site
/// server sets and reads it.
Future<HttpServer> serveFakeSite(FakeSite site) async {
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  server.listen((req) async {
    final text = await utf8.decodeStream(req);
    final auth = req.headers.value('authorization');
    String? refresh;
    if (req.headers.value('x-atalaia-refresh') == '1') {
      for (final c in req.cookies) {
        if (c.name == refreshCookie) refresh = c.value;
      }
    }
    final path =
        req.uri.path.replaceFirst('/api/v1', '') +
        (req.uri.query.isEmpty ? '' : '?${req.uri.query}');
    final r = site.handle(
      req.method,
      path,
      text.isEmpty ? null : jsonDecode(text),
      auth != null && auth.startsWith('Bearer ') ? auth.substring(7) : null,
      refresh,
    );
    req.response.statusCode = r.status;
    if (r.refreshToken != null) {
      req.response.headers.add(
        'set-cookie',
        '$refreshCookie=${r.refreshToken}; HttpOnly; Max-Age=2592000; '
            'Path=/api/v1/auth/refresh; SameSite=strict; Secure',
      );
    }
    if (r.body != null) {
      req.response.headers.contentType = ContentType.json;
      req.response.write(jsonEncode(r.body));
    }
    await req.response.close();
  });
  return server;
}
