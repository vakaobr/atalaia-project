// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

// The Dart side of the share sheet's channel (org.atalaia.app/sharesheet;
// SharePlugin.kt and SharePlugin.swift; increments 7 and 8): the contract
// both platforms keep (method names, arguments, results), and what the app
// does when the plugin is missing or refuses. The native sides are not run
// here: this pins what they must answer.

import 'package:atalaia_app/platform/channels.dart';
import 'package:atalaia_app/platform/services.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _channel = MethodChannel('org.atalaia.app/sharesheet');

TestDefaultBinaryMessenger get _messenger =>
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

List<MethodCall> mock(Future<Object?> Function(MethodCall call) answer) {
  final log = <MethodCall>[];
  _messenger.setMockMethodCallHandler(_channel, (call) {
    log.add(call);
    return answer(call);
  });
  addTearDown(() => _messenger.setMockMethodCallHandler(_channel, null));
  return log;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('available, share and clear: names, arguments and results', () async {
    final log = mock((call) async {
      return switch (call.method) {
        'available' => true,
        'share' => true,
        'clear' => null,
        _ => throw MissingPluginException(),
      };
    });
    final sharer = ChannelSessionSharer();
    expect(await sharer.available, isTrue);
    final bytes = Uint8List.fromList([1, 2, 3]);
    expect(
      await sharer.share(
        SharedFile('atalaia-20261210-domingo.gpx', bytes),
        mime: 'application/gpx+xml',
        title: 'Export GPX',
      ),
      isTrue,
    );
    await sharer.clear();
    expect(log.map((c) => c.method), ['available', 'share', 'clear']);
    expect(log[1].arguments, {
      'name': 'atalaia-20261210-domingo.gpx',
      'bytes': bytes,
      'mime': 'application/gpx+xml',
      'title': 'Export GPX',
    });
  });

  test('a refusal (false) and a platform error are "not shared"', () async {
    mock((call) async => false);
    final sharer = ChannelSessionSharer();
    final file = SharedFile('a.png', Uint8List(1));
    expect(await sharer.share(file, mime: 'image/png'), isFalse);

    _messenger.setMockMethodCallHandler(_channel, (call) async {
      throw PlatformException(code: 'boom');
    });
    expect(await sharer.share(file, mime: 'image/png'), isFalse);
    await sharer.clear(); // no error either
  });

  test('a missing plugin is "not available", never a crash', () async {
    final sharer = ChannelSessionSharer();
    expect(await sharer.available, isFalse);
    expect(
      await sharer.share(SharedFile('a.csv', Uint8List(1)), mime: 'text/csv'),
      isFalse,
    );
    await sharer.clear();
  });
}
