// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

/// A replica's photo in the arsenal (decision PRF-6): taken or picked with
/// the phone's own plugins (PhotoSource), kept in the app's private
/// `blobs/` as `replica-<id>` (as the field branding is), shown from there,
/// and removed with the replica. No background removal in this increment
/// (ARS-3). Nothing of it leaves the phone.
library;

import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../app.dart';
import '../checkin/my_replicas.dart';
import '../storage/app_store.dart';

/// The long side the plugins draw the photo at, in pixels.
const replicaPhotoMaxSide = 1280;

/// The largest photo kept, in bytes.
const replicaPhotoMaxBytes = 2 * 1024 * 1024;

/// Whether [bytes] look like a JPEG the plugins made, small enough to keep.
bool isUsablePhoto(Uint8List? bytes) =>
    bytes != null &&
    bytes.length > 3 &&
    bytes.length <= replicaPhotoMaxBytes &&
    bytes[0] == 0xff &&
    bytes[1] == 0xd8 &&
    bytes[2] == 0xff;

/// Keeps [bytes] as [r]'s photo and returns [r] pointing at it; null when
/// the bytes are no usable photo.
Future<MyReplica?> keepReplicaPhoto(
  AppStore store,
  MyReplica r,
  Uint8List? bytes, {
  required String now,
}) async {
  if (!isUsablePhoto(bytes)) return null;
  final name = MyReplica.photoBlobName(r.id);
  await store.saveBlob(name, bytes!);
  return r.copyWith(photoBlob: () => name, updatedAt: now);
}

/// Deletes [r]'s photo and returns [r] without it.
Future<MyReplica> dropReplicaPhoto(
  AppStore store,
  MyReplica r, {
  required String now,
}) async {
  if (r.photoBlob != null) await store.deleteBlob(r.photoBlob!);
  return r.copyWith(photoBlob: () => null, updatedAt: now);
}

/// [replica]'s photo from the app's storage, or [placeholder] without one.
class ReplicaPhoto extends StatefulWidget {
  const ReplicaPhoto({
    required this.replica,
    this.size = 48,
    this.height,
    this.round = true,
    super.key,
  });

  final MyReplica replica;
  final double size;

  /// Taller than [size] (the replica's page); null: square.
  final double? height;
  final bool round;

  @override
  State<ReplicaPhoto> createState() => _ReplicaPhotoState();
}

class _ReplicaPhotoState extends State<ReplicaPhoto> {
  Uint8List? _bytes;
  String? _loaded;

  String? get _version => widget.replica.photoBlob == null
      ? null
      : '${widget.replica.photoBlob}@${widget.replica.updatedAt}';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    unawaited(_load());
  }

  @override
  void didUpdateWidget(ReplicaPhoto old) {
    super.didUpdateWidget(old);
    unawaited(_load());
  }

  Future<void> _load() async {
    final version = _version;
    if (version == _loaded) return;
    _loaded = version;
    final name = widget.replica.photoBlob;
    final bytes = name == null
        ? null
        : await context.services.store.loadBlob(name);
    if (mounted && _loaded == version) setState(() => _bytes = bytes);
  }

  @override
  Widget build(BuildContext context) {
    final h = widget.height ?? widget.size;
    final bytes = _bytes;
    final scheme = Theme.of(context).colorScheme;
    final placeholder = Container(
      width: widget.size,
      height: h,
      color: scheme.surfaceContainerHighest,
      child: Icon(
        Icons.photo_camera_outlined,
        size: (h < widget.size ? h : widget.size) / 2,
        color: scheme.onSurfaceVariant,
      ),
    );
    final child = bytes == null
        ? placeholder
        : Image.memory(
            bytes,
            width: widget.size,
            height: h,
            fit: BoxFit.cover,
            gaplessPlayback: true,
            errorBuilder: (_, _, _) => placeholder,
          );
    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.round ? h / 2 : 12),
      child: child,
    );
  }
}
