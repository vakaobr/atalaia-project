// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

// A replica's photo for the arsenal: the same channel and contract as
// Android's PhotoPlugin.kt (decision PRF-6).
//
//   org.atalaia.app/photo
//     "available" -> {camera: Bool, gallery: Bool}
//     "take" {max_side: Int} -> FlutterStandardTypedData? : a photo from the
//         camera (UIImagePickerController); null when the person cancels,
//         when the camera permission is refused (or restricted), or when
//         there is no camera.
//     "pick" {max_side: Int} -> FlutterStandardTypedData? : a photo from the
//         library (PHPickerViewController, which runs outside the app and
//         needs no photo-library permission); null when the person cancels.
//
// Either way the picture is drawn again upright, at most max_side pixels on
// its long side, as a JPEG (quality 0.85): the original's metadata (the
// place, the camera) is left behind. Never an error: Dart reads null as
// "no photo".

import AVFoundation
import Flutter
import PhotosUI
import UIKit

@MainActor
final class PhotoPlugin: NSObject, UIImagePickerControllerDelegate,
  UINavigationControllerDelegate, PHPickerViewControllerDelegate
{
  private static var instance: PhotoPlugin?

  /// Called once per engine, from AppDelegate.
  static func register(messenger: FlutterBinaryMessenger) {
    instance = PhotoPlugin(messenger: messenger)
  }

  private let channel: FlutterMethodChannel
  private var pending: FlutterResult?
  private var maxSide = 1280

  private init(messenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(name: "org.atalaia.app/photo", binaryMessenger: messenger)
    super.init()
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self = self else {
        result(FlutterMethodNotImplemented)
        return
      }
      self.handle(call, result)
    }
  }

  private func handle(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) {
    switch call.method {
    case "available":
      result([
        "camera": UIImagePickerController.isSourceTypeAvailable(.camera),
        "gallery": true,
      ])
    case "take", "pick":
      // A second call ends the first as cancelled (as Android).
      finish(nil)
      pending = result
      let args = call.arguments as? [String: Any]
      maxSide = min(max((args?["max_side"] as? Int) ?? 1280, 256), 2048)
      if call.method == "pick" {
        pick()
      } else {
        take()
      }
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func take() {
    guard UIImagePickerController.isSourceTypeAvailable(.camera) else {
      finish(nil)
      return
    }
    switch AVCaptureDevice.authorizationStatus(for: .video) {
    case .authorized:
      presentCamera()
    case .notDetermined:
      AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
        DispatchQueue.main.async { [weak self] in
          guard let self = self, self.pending != nil else { return }
          if granted {
            self.presentCamera()
          } else {
            self.finish(nil)
          }
        }
      }
    default:  // denied, restricted
      finish(nil)
    }
  }

  private func presentCamera() {
    guard let top = PhotoPlugin.topViewController() else {
      finish(nil)
      return
    }
    let picker = UIImagePickerController()
    picker.sourceType = .camera
    picker.cameraCaptureMode = .photo
    picker.delegate = self
    top.present(picker, animated: true)
  }

  private func pick() {
    guard let top = PhotoPlugin.topViewController() else {
      finish(nil)
      return
    }
    var configuration = PHPickerConfiguration()
    configuration.filter = .images
    configuration.selectionLimit = 1
    let picker = PHPickerViewController(configuration: configuration)
    picker.delegate = self
    top.present(picker, animated: true)
  }

  func imagePickerController(
    _ picker: UIImagePickerController,
    didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
  ) {
    let image = info[.originalImage] as? UIImage
    let side = maxSide
    picker.dismiss(animated: true)
    finish(image.flatMap { PhotoPlugin.redraw($0, maxSide: side) })
  }

  func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
    picker.dismiss(animated: true)
    finish(nil)
  }

  func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
    picker.dismiss(animated: true)
    guard let provider = results.first?.itemProvider,
      provider.canLoadObject(ofClass: UIImage.self)
    else {
      finish(nil)
      return
    }
    let side = maxSide
    provider.loadObject(ofClass: UIImage.self) { [weak self] object, _ in
      let data = (object as? UIImage).flatMap { PhotoPlugin.redraw($0, maxSide: side) }
      DispatchQueue.main.async { [weak self] in
        self?.finish(data)
      }
    }
  }

  /// Answers the waiting call once.
  private func finish(_ data: Data?) {
    let result = pending
    pending = nil
    result?(data.map { FlutterStandardTypedData(bytes: $0) })
  }

  /// [image] upright, at most [maxSide] pixels on its long side, as a JPEG
  /// without the original's metadata.
  nonisolated private static func redraw(_ image: UIImage, maxSide: Int) -> Data? {
    let width = image.size.width * image.scale
    let height = image.size.height * image.scale
    guard width > 0, height > 0 else { return nil }
    let factor = min(1, CGFloat(maxSide) / max(width, height))
    let target = CGSize(
      width: max(1, (width * factor).rounded()), height: max(1, (height * factor).rounded()))
    let format = UIGraphicsImageRendererFormat()
    format.scale = 1
    format.opaque = true
    let drawn = UIGraphicsImageRenderer(size: target, format: format).image { _ in
      image.draw(in: CGRect(origin: .zero, size: target))
    }
    return drawn.jpegData(compressionQuality: 0.85)
  }

  private static func topViewController() -> UIViewController? {
    let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
    let scene = scenes.first { $0.activationState == .foregroundActive } ?? scenes.first
    let window = scene?.windows.first { $0.isKeyWindow } ?? scene?.windows.first
    var top = window?.rootViewController
    while let presented = top?.presentedViewController {
      top = presented
    }
    return top
  }
}
