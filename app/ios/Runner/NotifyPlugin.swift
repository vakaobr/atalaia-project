// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

// Local notifications for the site inbox (lib/platform/local_notifications.dart;
// draft RFC "player profile, game session and after-action", increment 12,
// decision PRF-28): the iOS twin of Android's NotifyPlugin.kt. The app reads
// the inbox itself while it is open and posts one local notification for each
// new item; no push (no APNs) and no server key.
//
//   org.atalaia.app/notify
//     "requestPermission" -> Bool : asks for authorization (alert and sound)
//         once, when the player opens the inbox; true when granted.
//     "enabled" -> Bool : whether a notification would be shown now.
//     "post" {id, title, text} -> Bool : true when scheduled, false when the
//         person has not allowed notifications.

import Flutter
import UserNotifications

@MainActor
final class NotifyPlugin: NSObject, UNUserNotificationCenterDelegate {
  private static var instance: NotifyPlugin?

  /// Called once per engine, from AppDelegate.
  static func register(messenger: FlutterBinaryMessenger) {
    let plugin = NotifyPlugin(messenger: messenger)
    instance = plugin
    // The app polls the inbox while it is open: show the banner then too.
    UNUserNotificationCenter.current().delegate = plugin
  }

  nonisolated func userNotificationCenter(
    _ center: UNUserNotificationCenter, willPresent notification: UNNotification,
    withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
  ) {
    completionHandler([.banner, .sound])
  }

  private let channel: FlutterMethodChannel

  private init(messenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(name: "org.atalaia.app/notify", binaryMessenger: messenger)
    super.init()
    channel.setMethodCallHandler { call, result in
      let args = call.arguments as? [String: Any]
      let center = UNUserNotificationCenter.current()
      switch call.method {
      case "requestPermission":
        center.requestAuthorization(options: [.alert, .sound]) { granted, _ in
          DispatchQueue.main.async { result(granted) }
        }
      case "enabled":
        center.getNotificationSettings { settings in
          let on = settings.authorizationStatus == .authorized
            || settings.authorizationStatus == .provisional
          DispatchQueue.main.async { result(on) }
        }
      case "post":
        guard let id = args?["id"] as? Int, let title = args?["title"] as? String,
          let text = args?["text"] as? String
        else {
          result(false)
          return
        }
        center.getNotificationSettings { settings in
          let on = settings.authorizationStatus == .authorized
            || settings.authorizationStatus == .provisional
          guard on else {
            DispatchQueue.main.async { result(false) }
            return
          }
          let content = UNMutableNotificationContent()
          content.title = title
          content.body = text
          content.sound = .default
          let request = UNNotificationRequest(
            identifier: "atalaia-inbox-\(id & 0xFFFF)", content: content, trigger: nil)
          center.add(request) { error in
            DispatchQueue.main.async { result(error == nil) }
          }
        }
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }
}
