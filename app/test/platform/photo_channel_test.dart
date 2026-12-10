// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

// The photo channel's contract (PhotoPlugin.kt, PhotoPlugin.swift) as the
// player's profile uses it (RFC 0000 increment 9, PRO-10): `available` says
// whether the phone can cut a background out, `cutout` takes the photo's bytes
// and answers a PNG or null, and a phone without the plugin, or one that
// refuses, is "no cut-out", never a crash. The Swift and the Kotlin are not run
// here: this pins the contract they must meet.


import 'package:atalaia_app/platform/channels.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

TestDefaultBinaryMessenger get messenger =>
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

void mock(Future<Object?> Function(MethodCall call) answer) {
  const channel = MethodChannel('org.atalaia.app/photo');
  messenger.setMockMethodCallHandler(channel, answer);
  addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('available says whether the phone can cut a background out', () async {
    mock((_) async => {'camera': true, 'gallery': true, 'cutout': true});
    final sources = await ChannelPhotoSource().sources;
    expect(
      (sources.camera, sources.gallery, sources.cutout),
      (true, true, true),
    );
    // Android today, and an older plugin that does not say: no cut-out.
    mock((_) async => {'camera': true, 'gallery': true, 'cutout': false});
    expect((await ChannelPhotoSource().sources).cutout, isFalse);
    mock((_) async => {'camera': true, 'gallery': true});
    expect((await ChannelPhotoSource().sources).cutout, isFalse);
  });

  test('cutout sends the bytes and the side, and gives back the PNG', () async {
    final seen = <MethodCall>[];
    final png = Uint8List.fromList([0x89, 0x50, 0x4e, 0x47]);
    mock((call) async {
      seen.add(call);
      return png;
    });
    final out = await ChannelPhotoSource().cutout(
      Uint8List.fromList([0xff, 0xd8, 0xff]),
      maxSide: 640,
    );
    expect(out, png);
    expect(seen.single.method, 'cutout');
    final args = seen.single.arguments as Map;
    expect(args['max_side'], 640);
    expect(args['bytes'], Uint8List.fromList([0xff, 0xd8, 0xff]));
  });

  test('no person found, an error or no plugin: no cut-out', () async {
    final photo = Uint8List.fromList([0xff, 0xd8, 0xff]);
    mock((_) async => null);
    expect(await ChannelPhotoSource().cutout(photo, maxSide: 640), isNull);
    mock((_) async => throw PlatformException(code: 'failed'));
    expect(await ChannelPhotoSource().cutout(photo, maxSide: 640), isNull);
    messenger.setMockMethodCallHandler(
      const MethodChannel('org.atalaia.app/photo'),
      null,
    );
    expect(await ChannelPhotoSource().cutout(photo, maxSide: 640), isNull);
  });
}
