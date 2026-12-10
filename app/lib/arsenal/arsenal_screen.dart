// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

/// "My replicas", the player's arsenal (draft RFC "player profile, game
/// session and after-action", increment 1; decisions PRF-6 to PRF-8,
/// ARS-*): the replicas the phone keeps for check-in (my_replicas.dart),
/// each with a nickname, notes, a photo, the usual BB weight, its own weight
/// and named loadouts, and an energy estimate per loadout that says it is
/// not a chrono reading.
///
/// Everything here stays on the phone. A declaration at a field and a site
/// registration still carry only the type, the class and the make and model
/// (PRF-2, PRF-6). The arsenal does not talk to a replica's electronics
/// (PRF-8): these are records.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../app.dart';
import '../checkin/checkin_screen.dart' show replicaLabel;
import '../checkin/declare_replicas_screen.dart' show NewReplicaDialog;
import '../checkin/my_replicas.dart';
import '../chrono/chrono_ui.dart' show loadLimitTemplates;
import '../chrono/energy.dart';
import '../chrono/limit_template.dart';
import '../chrono/reading.dart' show formatTimestamp, newUuid;
import '../l10n/strings.dart';
import '../platform/services.dart';
import '../site/account_screen.dart' show accountError;
import '../site/site_api.dart';
import '../site/site_client.dart';
import '../site/site_screens.dart' show siteMoment;
import '../ui/widgets.dart';
import 'energy_estimate.dart';
import 'replica_photo.dart';

/// The BB weights the arsenal offers, in grams (0.12-0.50).
const arsenalBbWeights = [
  0.12,
  0.20,
  0.23,
  0.25,
  0.28,
  0.30,
  0.32,
  0.36,
  0.40,
  0.43,
  0.45,
  0.48,
  0.50,
];

String _now() => formatTimestamp(DateTime.now());

/// The name a replica is shown by: its nickname, else its type and make.
String arsenalName(Strings s, MyReplica r) =>
    r.nickname ?? replicaLabel(s, r.type, r.makeModel);

/// [text] as a number (a decimal comma or point), null when empty; throws
/// [FormatException] when it is not a number from [min] to [max].
double? _parse(String text, double min, double max) {
  final t = text.trim().replaceAll(',', '.');
  if (t.isEmpty) return null;
  final v = double.tryParse(t);
  if (v == null || !v.isFinite || v < min || v > max) {
    throw const FormatException();
  }
  return v;
}

class ArsenalScreen extends StatefulWidget {
  const ArsenalScreen({this.templates, super.key});

  /// The limit templates (tests give them; null: the built-in ones).
  final List<LimitTemplate>? templates;

  @override
  State<ArsenalScreen> createState() => _ArsenalScreenState();
}

class _ArsenalScreenState extends State<ArsenalScreen> {
  late final CheckinStore store = context.services.checkins;
  late List<LimitTemplate> _templates = widget.templates ?? const [];

  @override
  void initState() {
    super.initState();
    unawaited(store.load());
    if (widget.templates == null) unawaited(_loadTemplates());
  }

  Future<void> _loadTemplates() async {
    final t = await loadLimitTemplates();
    if (mounted) setState(() => _templates = t);
  }

  /// The classes a replica may have here: every class of the limit
  /// templates (a field may name others; its check-in offers those).
  List<String> get _classes {
    final out = <String>{for (final t in _templates) ...t.classes.keys};
    return out.isEmpty ? const ['rifle'] : (out.toList()..sort());
  }

  Future<void> _add() async {
    final r = await showDialog<MyReplica>(
      context: context,
      builder: (_) => NewReplicaDialog(classes: _classes),
    );
    if (r == null || !mounted) return;
    if (!await store.saveReplica(r)) return;
    if (mounted) await _open(r);
  }

  Future<void> _open(MyReplica r) => Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (_) => ReplicaScreen(replicaId: r.id, templates: _templates),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Scaffold(
      appBar: AppBar(title: Text(s.t('arsenal.title'))),
      floatingActionButton: ListenableBuilder(
        listenable: store,
        builder: (context, _) => FloatingActionButton.extended(
          key: const Key('arsenal-add'),
          icon: const Icon(Icons.add),
          label: Text(s.t('declare.add')),
          onPressed: store.canAddReplica ? _add : null,
        ),
      ),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
          children: [
            Text(s.t('arsenal.intro')),
            const SizedBox(height: 8),
            if (!store.canAddReplica)
              Notice(
                s.t('arsenal.full', {'max': maxMyReplicas}),
                kind: NoticeKind.warning,
                key: const Key('arsenal-full'),
              ),
            if (store.replicas.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Text(s.t('arsenal.none')),
              ),
            for (final r in store.replicas)
              Card(
                child: ListTile(
                  key: Key('arsenal-${r.id}'),
                  leading: ReplicaPhoto(replica: r),
                  title: Text(arsenalName(s, r)),
                  subtitle: Text(
                    [
                      if (r.nickname != null)
                        replicaLabel(s, r.type, r.makeModel),
                      s.replicaClass(r.replicaClass),
                      if (r.loadouts.isNotEmpty)
                        s.t('arsenal.loadouts_count', {'n': r.loadouts.length}),
                    ].join(' · '),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _open(r),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// One replica of the arsenal: its photo, details, loadouts and the energy
/// estimate.
class ReplicaScreen extends StatefulWidget {
  const ReplicaScreen({
    required this.replicaId,
    required this.templates,
    super.key,
  });

  final String replicaId;
  final List<LimitTemplate> templates;

  @override
  State<ReplicaScreen> createState() => _ReplicaScreenState();
}

class _ReplicaScreenState extends State<ReplicaScreen> {
  late final CheckinStore store = context.services.checkins;
  final _speed = TextEditingController();
  bool _fps = true;
  KnownSpeed? _fetched;
  String? _photoError;
  String? _fetchNote;
  bool _fetching = false;
  bool _canFetch = false;
  PhotoSources _sources = const PhotoSources();
  LimitTemplate? _template;

  MyReplica? get _r =>
      store.replicas.where((x) => x.id == widget.replicaId).firstOrNull;

  @override
  void initState() {
    super.initState();
    _template = widget.templates.firstOrNull;
    unawaited(_probe());
  }

  @override
  void dispose() {
    _speed.dispose();
    super.dispose();
  }

  Future<void> _probe() async {
    final services = context.services;
    final sources = await services.photos?.sources ?? const PhotoSources();
    final sites = await services.sites.accounts.loggedIn();
    if (!mounted) return;
    setState(() {
      _sources = sources;
      _canFetch = sites.isNotEmpty;
    });
  }

  Future<void> _save(MyReplica r) async {
    await store.saveReplica(r);
  }

  Future<void> _edit(MyReplica r) async {
    final out = await showDialog<MyReplica>(
      context: context,
      builder: (_) => ReplicaDetailsDialog(replica: r),
    );
    if (out != null) await _save(out.copyWith(updatedAt: _now()));
  }

  Future<void> _photo(MyReplica r, {required bool camera}) async {
    final photos = context.services.photos;
    if (photos == null) return;
    setState(() => _photoError = null);
    final bytes = camera
        ? await photos.take(maxSide: replicaPhotoMaxSide)
        : await photos.pick(maxSide: replicaPhotoMaxSide);
    if (bytes == null || !mounted) return; // cancelled
    final kept = await keepReplicaPhoto(
      context.services.store,
      r,
      bytes,
      now: _now(),
    );
    if (kept == null) {
      if (mounted) setState(() => _photoError = 'arsenal.photo_failed');
      return;
    }
    await _save(kept);
  }

  Future<void> _dropPhoto(MyReplica r) async {
    await _save(await dropReplicaPhoto(context.services.store, r, now: _now()));
  }

  Future<void> _delete(MyReplica r) async {
    final s = context.s;
    final ok = await confirm(
      context,
      title: s.t('arsenal.delete_title'),
      body: s.t('arsenal.delete_text'),
      yes: s.t('arsenal.delete_yes'),
    );
    if (!ok || !mounted) return;
    await store.removeReplica(r.id);
    if (mounted) Navigator.pop(context);
  }

  Future<void> _loadout(MyReplica r, [Loadout? old]) async {
    final out = await showDialog<Loadout>(
      context: context,
      builder: (_) => LoadoutDialog(loadout: old),
    );
    if (out == null) return;
    final list = [...r.loadouts];
    final at = list.indexWhere((l) => l.id == out.id);
    if (at >= 0) {
      list[at] = out;
    } else if (list.length < maxLoadouts) {
      list.add(out);
    }
    await _save(r.copyWith(loadouts: list, updatedAt: _now()));
  }

  Future<void> _dropLoadout(MyReplica r, Loadout l) async {
    await _save(
      r.copyWith(
        loadouts: [
          for (final x in r.loadouts)
            if (x.id != l.id) x,
        ],
        updatedAt: _now(),
      ),
    );
  }

  /// The latest reading of this replica at any field, from each site server
  /// this phone is logged in to (`GET /me/chrono`). Kept on the screen only,
  /// as the chrono screens keep nothing.
  Future<void> _fetch(MyReplica r) async {
    final s = context.s;
    final services = context.services;
    setState(() {
      _fetching = true;
      _fetchNote = null;
    });
    final fields = <MyChronoField>[];
    String? failed;
    for (final site in await services.sites.accounts.loggedIn()) {
      final origin = Uri.tryParse(site);
      if (origin == null) continue;
      try {
        fields.addAll(await SiteApi(services.sites.of(origin)).myChrono());
      } on SiteException catch (e) {
        failed = accountError(s, e);
      }
    }
    if (!mounted) return;
    final speed = latestFieldSpeed(r.replicaIds.values, fields);
    setState(() {
      _fetching = false;
      if (speed != null) {
        _fetched = speed;
        _speed.text = s.number(
          _fps ? mpsToFps(speed.velocityMps) : speed.velocityMps,
          _fps ? 0 : 1,
        );
      } else {
        _fetchNote = failed != null && fields.isEmpty
            ? failed
            : s.t('estimate.fetch_none');
      }
    });
  }

  /// The speed in the field, in m/s; null when empty or not a number.
  KnownSpeed? get _known {
    final t = _speed.text.trim().replaceAll(',', '.');
    final v = double.tryParse(t);
    if (v == null || !v.isFinite || v <= 0) return null;
    final mps = _fps ? fpsToMps(v) : v;
    final f = _fetched;
    // The fetched reading while the figure is still the one it gave.
    if (f != null && (f.velocityMps - mps).abs() < (_fps ? 0.31 : 0.051)) {
      return f;
    }
    return KnownSpeed(velocityMps: mps, source: SpeedSource.typed);
  }

  void _setUnit(bool fps) {
    final k = _known;
    setState(() {
      _fps = fps;
      if (k != null) {
        _speed.text = context.s.number(
          fps ? mpsToFps(k.velocityMps) : k.velocityMps,
          fps ? 0 : 1,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final r = _r;
        if (r == null) {
          return Scaffold(appBar: AppBar(), body: const SizedBox.shrink());
        }
        return Scaffold(
          appBar: AppBar(
            title: Text(arsenalName(s, r)),
            actions: [
              IconButton(
                key: const Key('replica-edit'),
                tooltip: s.t('arsenal.edit'),
                icon: const Icon(Icons.edit),
                onPressed: () => _edit(r),
              ),
              IconButton(
                key: const Key('replica-delete'),
                tooltip: s.t('arsenal.delete'),
                icon: const Icon(Icons.delete_outline),
                onPressed: () => _delete(r),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              ..._photoPart(s, r),
              ..._detailsPart(s, r),
              ..._loadoutsPart(s, r),
              ..._estimatePart(s, r),
            ],
          ),
        );
      },
    );
  }

  List<Widget> _photoPart(Strings s, MyReplica r) => [
    Center(
      child: ReplicaPhoto(
        key: const Key('replica-photo'),
        replica: r,
        size: 320,
        height: 200,
        round: false,
      ),
    ),
    const SizedBox(height: 8),
    if (_photoError != null) Notice(s.t(_photoError!), kind: NoticeKind.error),
    Wrap(
      alignment: WrapAlignment.center,
      spacing: 8,
      children: [
        if (_sources.camera)
          TextButton.icon(
            key: const Key('photo-take'),
            icon: const Icon(Icons.photo_camera),
            label: Text(s.t('arsenal.photo_take')),
            onPressed: () => _photo(r, camera: true),
          ),
        if (_sources.gallery)
          TextButton.icon(
            key: const Key('photo-pick'),
            icon: const Icon(Icons.photo_library),
            label: Text(s.t('arsenal.photo_pick')),
            onPressed: () => _photo(r, camera: false),
          ),
        if (r.photoBlob != null)
          TextButton.icon(
            key: const Key('photo-remove'),
            icon: const Icon(Icons.hide_image_outlined),
            label: Text(s.t('arsenal.photo_remove')),
            onPressed: () => _dropPhoto(r),
          ),
      ],
    ),
    Text(
      s.t(
        _sources.camera || _sources.gallery
            ? 'arsenal.photo_note'
            : 'arsenal.photo_unavailable',
      ),
      style: Theme.of(context).textTheme.bodySmall,
      textAlign: TextAlign.center,
    ),
  ];

  List<Widget> _detailsPart(Strings s, MyReplica r) => [
    SectionTitle(s.t('arsenal.details')),
    ListTile(
      key: const Key('replica-declared'),
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.how_to_reg),
      title: Text(
        '${replicaLabel(s, r.type, r.makeModel)} · '
        '${s.replicaClass(r.replicaClass)}',
      ),
      subtitle: Text(s.t('arsenal.declared_as')),
    ),
    if (r.nickname != null)
      ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.label_outline),
        title: Text(r.nickname!),
        subtitle: Text(s.t('arsenal.nickname')),
      ),
    ListTile(
      key: const Key('replica-weights'),
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.scale_outlined),
      title: Text(
        [
          r.bbWeightG == null
              ? s.t('arsenal.bb_none')
              : s.t('arsenal.bb_value', {'g': s.number(r.bbWeightG!, 2)}),
          if (r.weightKg != null)
            s.t('arsenal.weight_value', {'kg': s.number(r.weightKg!, 2)}),
        ].join(' · '),
      ),
      subtitle: Text(s.t('arsenal.bb_weight')),
    ),
    if (r.notes != null)
      ListTile(
        key: const Key('replica-notes'),
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.notes),
        title: Text(r.notes!),
      ),
  ];

  List<Widget> _loadoutsPart(Strings s, MyReplica r) => [
    SectionTitle(s.t('arsenal.loadouts')),
    if (r.loadouts.isEmpty) Text(s.t('arsenal.loadout_none')),
    for (final l in r.loadouts)
      Card(
        child: ListTile(
          key: Key('loadout-${l.id}'),
          title: Text(l.name),
          subtitle: Text(_loadoutLine(s, r, l)),
          onTap: () => _loadout(r, l),
          trailing: IconButton(
            key: Key('loadout-delete-${l.id}'),
            tooltip: s.t('arsenal.loadout_delete'),
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _dropLoadout(r, l),
          ),
        ),
      ),
    if (r.loadouts.length >= maxLoadouts)
      Text(s.t('arsenal.loadout_full', {'max': maxLoadouts})),
    Align(
      alignment: Alignment.centerLeft,
      child: TextButton.icon(
        key: const Key('loadout-add'),
        icon: const Icon(Icons.add),
        label: Text(s.t('arsenal.loadout_add')),
        onPressed: r.loadouts.length < maxLoadouts ? () => _loadout(r) : null,
      ),
    ),
  ];

  String _loadoutLine(Strings s, MyReplica r, Loadout l) => [
    s.t('arsenal.context_${l.context}'),
    if (l.bbWeightG != null)
      s.t('arsenal.bb_value', {'g': s.number(l.bbWeightG!, 2)}),
    if (l.magazines != null) s.t('arsenal.mags_value', {'n': l.magazines}),
    if (l.extraKg != null)
      s.t('arsenal.carried_value', {
        'kg': s.number(l.extraKg! + (r.weightKg ?? 0), 2),
      }),
    ?l.notes,
  ].join(' · ');

  List<Widget> _estimatePart(Strings s, MyReplica r) {
    final known = _known;
    final template = _template;
    final rows = <(String, String, double)>[
      ('usual', s.t('estimate.usual'), estimateBbWeight(replica: r.bbWeightG)),
      for (final l in r.loadouts)
        (
          l.id,
          l.name,
          estimateBbWeight(loadout: l.bbWeightG, replica: r.bbWeightG),
        ),
    ];
    final limit = template?.limitFor(r.replicaClass);
    return [
      SectionTitle(s.t('estimate.title')),
      Row(
        children: [
          Expanded(
            child: TextField(
              key: const Key('estimate-speed'),
              controller: _speed,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(labelText: s.t('estimate.speed')),
              onChanged: (_) => setState(() {}),
            ),
          ),
          const SizedBox(width: 8),
          SegmentedButton<bool>(
            key: const Key('estimate-unit'),
            segments: [
              ButtonSegment(value: true, label: Text(s.t('estimate.fps'))),
              ButtonSegment(value: false, label: Text(s.t('estimate.mps'))),
            ],
            selected: {_fps},
            onSelectionChanged: (v) => _setUnit(v.first),
          ),
        ],
      ),
      if (_canFetch)
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            key: const Key('estimate-fetch'),
            icon: _fetching
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.speed),
            label: Text(s.t('estimate.fetch')),
            onPressed: _fetching ? null : () => _fetch(r),
          ),
        ),
      if (_fetchNote != null)
        Text(_fetchNote!, key: const Key('estimate-fetch-note')),
      if (known != null)
        Text(
          _sourceLine(s, known),
          key: const Key('estimate-source'),
          style: Theme.of(context).textTheme.bodySmall,
        ),
      const SizedBox(height: 8),
      if (widget.templates.isNotEmpty)
        DropdownButtonFormField<LimitTemplate>(
          key: const Key('estimate-template'),
          initialValue: template,
          isExpanded: true,
          decoration: InputDecoration(labelText: s.t('estimate.template')),
          items: [
            for (final t in widget.templates)
              DropdownMenuItem(
                value: t,
                child: Text(s.limitsName(t.id, t.name)),
              ),
          ],
          onChanged: (t) => setState(() => _template = t),
        ),
      if (template != null && !template.verified)
        Notice(
          s.t('chrono.unverified', {
            'name': s.limitsName(template.id, template.name),
          }),
          kind: NoticeKind.warning,
        ),
      if (template != null)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(
            limit == null
                ? s.t('estimate.no_limit', {
                    'class': s.replicaClass(r.replicaClass),
                  })
                : s.t('estimate.limit', {
                    'class': s.replicaClass(r.replicaClass),
                    'j': s.number(limit.maxEnergyJ, 2),
                  }),
            key: const Key('estimate-limit'),
          ),
        ),
      // Next to the figures, whatever is scrolled into view.
      Notice(
        s.t('estimate.label'),
        kind: NoticeKind.warning,
        key: const Key('estimate-label'),
      ),
      if (known == null)
        Text(s.t('estimate.need_speed'), key: const Key('estimate-none'))
      else ...[
        for (final row in rows)
          if (estimateEnergy(
                bbWeightG: row.$3,
                speed: known,
                replicaClass: r.replicaClass,
                template: template,
              )
              case final e?)
            _EstimateRow(id: row.$1, name: row.$2, estimate: e),
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(
            s.t('estimate.heavier'),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      ],
    ];
  }

  String _sourceLine(Strings s, KnownSpeed k) =>
      k.source == SpeedSource.fieldReading
      ? s.t('estimate.from_field', {
          'field': k.field ?? '',
          'date': k.at == null ? '' : siteMoment(k.at!),
          'g': k.bbWeightG == null ? '?' : s.number(k.bbWeightG!, 2),
          'mps': s.number(k.velocityMps, 1),
        })
      : s.t('estimate.typed');
}

class _EstimateRow extends StatelessWidget {
  const _EstimateRow({
    required this.id,
    required this.name,
    required this.estimate,
  });

  final String id;
  final String name;
  final EnergyEstimate estimate;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final scheme = Theme.of(context).colorScheme;
    final level = estimate.level;
    final (icon, color) = switch (level) {
      EstimateLevel.over => (Icons.error_outline, scheme.error),
      EstimateLevel.near => (Icons.warning_amber, Colors.orange.shade800),
      EstimateLevel.below => (
        Icons.check_circle_outline,
        Colors.green.shade700,
      ),
      EstimateLevel.unknown => (Icons.help_outline, scheme.onSurfaceVariant),
    };
    return ListTile(
      key: Key('estimate-row-$id'),
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: color),
      title: Text(
        s.t('estimate.row', {
          'name': name,
          'g': s.number(estimate.bbWeightG, 2),
          'mps': s.number(estimate.speed.velocityMps, 1),
          'j': s.number(estimate.energyJ, 2),
        }),
      ),
      subtitle: level == EstimateLevel.unknown
          ? null
          : Text(
              s.t('estimate.level_${level.name}'),
              style: TextStyle(color: color),
            ),
    );
  }
}

/// A BB weight to pick, or none.
Widget _bbField(
  Strings s, {
  required Key key,
  required double? value,
  required String label,
  required ValueChanged<double?> onChanged,
}) {
  final options = {...arsenalBbWeights, ?value}.toList()..sort();
  return DropdownButtonFormField<double?>(
    key: key,
    initialValue: value,
    decoration: InputDecoration(labelText: label),
    items: [
      DropdownMenuItem<double?>(child: Text(s.t('arsenal.bb_none'))),
      for (final g in options)
        DropdownMenuItem<double?>(
          value: g,
          child: Text(s.t('arsenal.bb_value', {'g': s.number(g, 2)})),
        ),
    ],
    onChanged: onChanged,
  );
}

/// The arsenal's details of a replica: nickname, notes, the usual BB weight
/// and its own weight. Type, class and make and model are what a field
/// knows, and are not changed here.
class ReplicaDetailsDialog extends StatefulWidget {
  const ReplicaDetailsDialog({required this.replica, super.key});
  final MyReplica replica;

  @override
  State<ReplicaDetailsDialog> createState() => _ReplicaDetailsDialogState();
}

class _ReplicaDetailsDialogState extends State<ReplicaDetailsDialog> {
  late final _nickname = TextEditingController(text: widget.replica.nickname);
  late final _notes = TextEditingController(text: widget.replica.notes);
  late final _weight = TextEditingController(
    text: widget.replica.weightKg == null
        ? ''
        : context.s.number(widget.replica.weightKg!, 2),
  );
  late double? _bb = widget.replica.bbWeightG;
  String? _weightError;

  @override
  void dispose() {
    _nickname.dispose();
    _notes.dispose();
    _weight.dispose();
    super.dispose();
  }

  void _save() {
    final s = context.s;
    double? kg;
    try {
      kg = _parse(_weight.text, 0.01, maxReplicaWeightKg);
    } on FormatException {
      setState(
        () => _weightError = s.t('arsenal.bad_number', {
          'min': s.number(0.01, 2),
          'max': s.number(maxReplicaWeightKg, 0),
        }),
      );
      return;
    }
    Navigator.pop(
      context,
      widget.replica.copyWith(
        nickname: () => textOrNull(_nickname.text, maxNicknameLength),
        notes: () => textOrNull(_notes.text, maxNotesLength),
        bbWeightG: () => _bb,
        weightKg: () => kgOrNull(kg, maxReplicaWeightKg),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return AlertDialog(
      title: Text(s.t('arsenal.edit')),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              key: const Key('arsenal-nickname'),
              controller: _nickname,
              maxLength: maxNicknameLength,
              decoration: InputDecoration(labelText: s.t('arsenal.nickname')),
            ),
            TextField(
              key: const Key('arsenal-notes'),
              controller: _notes,
              maxLength: maxNotesLength,
              minLines: 1,
              maxLines: 4,
              decoration: InputDecoration(labelText: s.t('arsenal.notes')),
            ),
            _bbField(
              s,
              key: const Key('arsenal-bb'),
              value: _bb,
              label: s.t('arsenal.bb_weight'),
              onChanged: (v) => setState(() => _bb = v),
            ),
            const SizedBox(height: 16),
            TextField(
              key: const Key('arsenal-weight'),
              controller: _weight,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: s.t('arsenal.weight'),
                errorText: _weightError,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(s.t('common.cancel')),
        ),
        FilledButton(
          key: const Key('arsenal-save'),
          onPressed: _save,
          child: Text(s.t('common.save')),
        ),
      ],
    );
  }
}

/// A loadout of a replica, new ([loadout] null) or changed.
class LoadoutDialog extends StatefulWidget {
  const LoadoutDialog({this.loadout, super.key});
  final Loadout? loadout;

  @override
  State<LoadoutDialog> createState() => _LoadoutDialogState();
}

class _LoadoutDialogState extends State<LoadoutDialog> {
  late final _name = TextEditingController(text: widget.loadout?.name);
  late final _notes = TextEditingController(text: widget.loadout?.notes);
  late final _mags = TextEditingController(
    text: widget.loadout?.magazines?.toString() ?? '',
  );
  late final _extra = TextEditingController(
    text: widget.loadout?.extraKg == null
        ? ''
        : context.s.number(widget.loadout!.extraKg!, 2),
  );
  late String _context = widget.loadout?.context ?? 'outdoor';
  late double? _bb = widget.loadout?.bbWeightG;
  String? _nameError;
  String? _magsError;
  String? _extraError;

  @override
  void dispose() {
    _name.dispose();
    _notes.dispose();
    _mags.dispose();
    _extra.dispose();
    super.dispose();
  }

  void _save() {
    final s = context.s;
    final name = textOrNull(_name.text, maxLoadoutNameLength);
    double? mags;
    double? extra;
    String? magsError;
    String? extraError;
    try {
      mags = _parse(_mags.text, 0, maxMagazines.toDouble());
      if (mags != null && mags != mags.roundToDouble()) {
        throw const FormatException();
      }
    } on FormatException {
      magsError = s.t('arsenal.bad_number', {'min': 0, 'max': maxMagazines});
    }
    try {
      extra = _parse(_extra.text, 0.01, maxExtraKg);
    } on FormatException {
      extraError = s.t('arsenal.bad_number', {
        'min': s.number(0.01, 2),
        'max': s.number(maxExtraKg, 0),
      });
    }
    if (name == null || magsError != null || extraError != null) {
      setState(() {
        _nameError = name == null ? s.t('arsenal.need_name') : null;
        _magsError = magsError;
        _extraError = extraError;
      });
      return;
    }
    Navigator.pop(
      context,
      Loadout(
        id: widget.loadout?.id ?? newUuid(),
        name: name,
        context: _context,
        bbWeightG: _bb,
        magazines: mags?.round(),
        notes: textOrNull(_notes.text, maxNotesLength),
        extraKg: kgOrNull(extra, maxExtraKg),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return AlertDialog(
      title: Text(
        s.t(
          widget.loadout == null
              ? 'arsenal.loadout_add'
              : 'arsenal.loadout_edit',
        ),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              key: const Key('loadout-name'),
              controller: _name,
              maxLength: maxLoadoutNameLength,
              decoration: InputDecoration(
                labelText: s.t('arsenal.loadout_name'),
                errorText: _nameError,
              ),
            ),
            DropdownButtonFormField<String>(
              key: const Key('loadout-context'),
              initialValue: _context,
              decoration: InputDecoration(
                labelText: s.t('arsenal.loadout_context'),
              ),
              items: [
                for (final c in loadoutContexts)
                  DropdownMenuItem(
                    value: c,
                    child: Text(s.t('arsenal.context_$c')),
                  ),
              ],
              onChanged: (v) => setState(() => _context = v ?? _context),
            ),
            const SizedBox(height: 16),
            _bbField(
              s,
              key: const Key('loadout-bb'),
              value: _bb,
              label: s.t('arsenal.bb_weight'),
              onChanged: (v) => setState(() => _bb = v),
            ),
            const SizedBox(height: 16),
            TextField(
              key: const Key('loadout-mags'),
              controller: _mags,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: s.t('arsenal.loadout_mags'),
                errorText: _magsError,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              key: const Key('loadout-extra'),
              controller: _extra,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: s.t('arsenal.loadout_extra'),
                errorText: _extraError,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              key: const Key('loadout-notes'),
              controller: _notes,
              maxLength: maxNotesLength,
              minLines: 1,
              maxLines: 3,
              decoration: InputDecoration(labelText: s.t('arsenal.notes')),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(s.t('common.cancel')),
        ),
        FilledButton(
          key: const Key('loadout-save'),
          onPressed: _save,
          child: Text(s.t('common.save')),
        ),
      ],
    );
  }
}
