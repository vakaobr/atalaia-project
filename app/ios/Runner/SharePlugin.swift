// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

// A game's share card (PNG) and exports (GPX, CSV) for the system share
// sheet: the same channel and contract as Android's SharePlugin.kt (draft RFC
// "player profile, game session and after-action", increments 7 and 8;
// decisions PRF-19, PRF-20, SHR-*).
//
//   org.atalaia.app/sharesheet
//     "available" -> true
//     "share" {name, bytes, mime, title} -> Bool : true when the person
//         shared (or saved) the file through the sheet, false when the sheet
//         was closed without it or when the call is refused: a name that is
//         not a plain file name ending in the extension of its mime (.png
//         image/png, .gpx application/gpx+xml, .csv text/csv), no bytes, more
//         than 8 MB.
//     "clear" -> null : deletes what a share left.
//
// The file is written under the temporary folder (`atalaia-share/`), handed
// to a UIActivityViewController and deleted when the sheet is done.

import Flutter
import UIKit

@MainActor
final class SharePlugin: NSObject {
  private static var instance: SharePlugin?

  /// Called once per engine, from AppDelegate.
  static func register(messenger: FlutterBinaryMessenger) {
    instance = SharePlugin(messenger: messenger)
  }

  nonisolated private static let extensions = [
    "image/png": "png",
    "application/gpx+xml": "gpx",
    "text/csv": "csv",
  ]
  nonisolated private static let maxBytes = 8 * 1024 * 1024

  private let channel: FlutterMethodChannel
  private var pending: FlutterResult?

  private init(messenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(name: "org.atalaia.app/sharesheet", binaryMessenger: messenger)
    super.init()
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self = self else {
        result(FlutterMethodNotImplemented)
        return
      }
      self.handle(call, result)
    }
  }

  nonisolated private static var folder: URL {
    URL(fileURLWithPath: NSTemporaryDirectory(), isDirectory: true)
      .appendingPathComponent("atalaia-share", isDirectory: true)
  }

  private func handle(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) {
    switch call.method {
    case "available":
      result(true)
    case "clear":
      try? FileManager.default.removeItem(at: SharePlugin.folder)
      result(nil)
    case "share":
      let args = call.arguments as? [String: Any]
      share(
        name: args?["name"] as? String,
        bytes: (args?["bytes"] as? FlutterStandardTypedData)?.data,
        mime: args?["mime"] as? String,
        result)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  /// Whether [name] is a plain file name with the extension of [mime].
  nonisolated static func accepts(name: String?, mime: String?, size: Int?) -> Bool {
    guard let name = name, let mime = mime, let size = size else { return false }
    guard !name.isEmpty, !name.hasPrefix("."), name == (name as NSString).lastPathComponent
    else { return false }
    guard extensions[mime] == (name as NSString).pathExtension else { return false }
    return size > 0 && size <= maxBytes
  }

  private func share(name: String?, bytes: Data?, mime: String?, _ result: @escaping FlutterResult) {
    guard SharePlugin.accepts(name: name, mime: mime, size: bytes?.count),
      let name = name, let bytes = bytes
    else {
      result(false)
      return
    }
    // A second call ends the first.
    pending?(false)
    pending = nil
    try? FileManager.default.removeItem(at: SharePlugin.folder)
    guard let top = SharePlugin.topViewController() else {
      result(false)
      return
    }
    do {
      try FileManager.default.createDirectory(
        at: SharePlugin.folder, withIntermediateDirectories: true)
      let url = SharePlugin.folder.appendingPathComponent(name)
      try bytes.write(to: url, options: .atomic)
      let sheet = UIActivityViewController(activityItems: [url], applicationActivities: nil)
      // iPad: a popover needs an anchor; the middle of the screen.
      if let popover = sheet.popoverPresentationController {
        popover.sourceView = top.view
        popover.sourceRect = CGRect(
          x: top.view.bounds.midX, y: top.view.bounds.midY, width: 0, height: 0)
        popover.permittedArrowDirections = []
      }
      pending = result
      sheet.completionWithItemsHandler = { [weak self] _, completed, _, _ in
        try? FileManager.default.removeItem(at: SharePlugin.folder)
        Task { @MainActor in
          self?.finish(completed)
        }
      }
      top.present(sheet, animated: true)
    } catch {
      result(false)
    }
  }

  private func finish(_ completed: Bool) {
    let r = pending
    pending = nil
    r?(completed)
  }

  private static func topViewController() -> UIViewController? {
    let scene = UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }
      .first { $0.activationState == .foregroundActive }
    var top = scene?.windows.first { $0.isKeyWindow }?.rootViewController
    while let presented = top?.presentedViewController {
      top = presented
    }
    return top
  }
}
