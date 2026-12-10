// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

/// Local notifications for the site inbox (draft RFC "player profile, game
/// session and after-action", increment 12, decision PRF-28): the app reads
/// the inbox itself while it is open and shows one notification per new item.
/// Android's `NotificationManager` (NotifyPlugin.kt) and iOS's
/// `UNUserNotificationCenter` (NotifyPlugin.swift); no push through FCM or
/// APNs, no server key. Channel `org.atalaia.app/notify`.
library;

import 'dart:io' show Platform;

import 'package:flutter/services.dart';

import 'services.dart' show DeviceServices;

abstract interface class LocalNotifications {
  /// Asks the person to allow notifications (Android 13's
  /// POST_NOTIFICATIONS, iOS's authorization); true when allowed.
  Future<bool> requestPermission();

  /// Shows one notification; false when the person has not allowed them or
  /// there is no plugin.
  Future<bool> show({
    required int id,
    required String title,
    required String text,
  });
}

class ChannelLocalNotifications implements LocalNotifications {
  ChannelLocalNotifications(this.device);
  final DeviceServices device;
  static const _ch = MethodChannel('org.atalaia.app/notify');

  @override
  Future<bool> requestPermission() async {
    try {
      if (Platform.isAndroid) {
        return await device.requestPermission('POST_NOTIFICATIONS');
      }
      return (await _ch.invokeMethod<Object?>('requestPermission')) == true;
    } on MissingPluginException {
      return false;
    }
  }

  @override
  Future<bool> show({
    required int id,
    required String title,
    required String text,
  }) async {
    try {
      final r = await _ch.invokeMethod<Object?>('post', {
        'id': id,
        'title': title,
        'text': text,
      });
      return r == true;
    } on MissingPluginException {
      return false;
    }
  }
}
