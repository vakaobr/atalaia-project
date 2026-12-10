// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

/// What the app asks of the phone, as Dart interfaces. On Android each is a
/// small Kotlin plugin in android/app/src/main/kotlin/org/atalaia/app/
/// reached over a platform channel (channels.dart); tests use fakes
/// (test/support/fakes.dart). Where a plugin does not exist (iOS, which has
/// no Kotlin plugins and whose runner is not in the repository yet:
/// decision PD10), the channel implementations answer "not available"
/// instead of throwing, so the roles iOS keeps still work.
library;

import 'dart:typed_data';

/// The phone's own hardware and settings: vibration, sounds, the screen,
/// battery optimisation and where the app may keep its files.
abstract interface class DeviceServices {
  /// The app's private folder (Android's Context.filesDir), or null.
  Future<String?> filesDir();

  /// The maker, as Build.MANUFACTURER says it (lower case), or "".
  Future<String> manufacturer();

  /// What the phone has, for the prop's capabilities (capability_mapper.dart).
  Future<DeviceFeatures> features();

  /// Vibrates: [pattern] alternates off and on times in ms, starting with off.
  Future<void> vibrate(List<int> pattern);

  /// Plays one of the phone's tones (ToneGenerator) for [ms].
  Future<void> tone(DeviceTone tone, int ms);

  /// FLAG_KEEP_SCREEN_ON on the app's window.
  Future<void> keepScreenOn(bool on);

  /// The window's brightness, 0-1, or null for the system's.
  Future<void> setBrightness(double? level);

  /// Whether Android exempts the app from battery optimisation.
  Future<bool> ignoringBatteryOptimizations();

  /// Asks once for the exemption (ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS).
  Future<void> requestIgnoreBatteryOptimizations();

  /// Opens the system's battery optimisation settings.
  Future<void> openBatterySettings();

  /// Asks for a runtime permission (Android's names without the prefix:
  /// CAMERA, POST_NOTIFICATIONS, BLUETOOTH_CONNECT...); true if granted.
  Future<bool> requestPermission(String name);
}

enum DeviceTone { beep, ack, alarm, warning, success }

final class DeviceFeatures {
  const DeviceFeatures({
    this.nfc = false,
    this.nfcEnabled = false,
    this.camera = false,
    this.location = false,
    this.vibrator = false,
    this.accelerometer = false,
    this.bluetoothLe = false,
    this.usbHost = false,
    this.touchscreen = true,
  });

  final bool nfc;
  final bool nfcEnabled;
  final bool camera;
  final bool location;
  final bool vibrator;
  final bool accelerometer;
  final bool bluetoothLe;
  final bool usbHost;
  final bool touchscreen;

  static DeviceFeatures fromMap(Map<Object?, Object?> m) => DeviceFeatures(
    nfc: m['nfc'] == true,
    nfcEnabled: m['nfc_enabled'] == true,
    camera: m['camera'] == true,
    location: m['location'] == true,
    vibrator: m['vibrator'] == true,
    accelerometer: m['accelerometer'] == true,
    bluetoothLe: m['bluetooth_le'] == true,
    usbHost: m['usb_host'] == true,
    touchscreen: m['touchscreen'] != false,
  );
}

/// Kiosk mode (ADR-P3-5, ADR-P3-9): Android's lock task. As device owner the
/// app pins itself silently; otherwise Android asks the user to confirm
/// screen pinning.
abstract interface class KioskService {
  Future<bool> start();
  Future<void> stop();

  /// Whether lock task mode is active now (the tamper check polls this).
  Future<bool> isActive();

  /// Whether the app is the device owner (lock task without confirmation).
  Future<bool> isDeviceOwner();
}

/// The prop's foreground service (ADR-P3-5): keeps the process and the CPU
/// running (partial wake lock, Wi-Fi lock) with a persistent notification
/// while a game runs.
abstract interface class ForegroundService {
  /// [location]: a player sharing their position (the service's location
  /// type, so fixes go on with the screen off; ADR-P3-6).
  Future<bool> start({
    required String title,
    required String text,
    bool location = false,
  });
  Future<void> update({required String title, required String text});
  Future<void> stop();
}

/// A tag the NFC reader saw: its UID and, if it holds one, its NDEF message.
final class NfcRead {
  const NfcRead({required this.uid, this.ndef, this.writable = false});

  final Uint8List uid;

  /// The whole NDEF message (the records), or null.
  final Uint8List? ndef;
  final bool writable;
}

enum NfcState { unavailable, off, ready }

/// NFC in reader mode while a screen that wants tags is open (ADR-P3-10:
/// foreground only).
abstract interface class NfcService {
  Future<NfcState> state();

  /// Tags read while listening.
  Stream<NfcRead> get reads;

  Future<void> startReading();
  Future<void> stopReading();

  /// Writes [ndefMessage] to the next tag held to the phone; resolves to the
  /// tag's UID, or throws [NfcWriteException].
  Future<Uint8List> writeNext(Uint8List ndefMessage);

  /// Stops waiting for a tag to write.
  Future<void> cancelWrite();
}

class NfcWriteException implements Exception {
  NfcWriteException(this.reason);

  /// not_ndef, read_only, too_small, io, cancelled, unavailable
  final String reason;

  @override
  String toString() => 'NfcWriteException($reason)';
}

/// The camera QR scanner (CameraX and ZXing on Android: no Google Play
/// services, decision PD5; AVFoundation on iOS, decision iOS-13).
abstract interface class QrScanner {
  Future<bool> get available;

  /// Scans one QR code; null if the user cancels. [hint] is shown under the
  /// camera picture.
  Future<String?> scan({required String hint, required String cancel});
}

/// One file to share: its plain [name] (no folder) and its [bytes].
final class SharedFile {
  const SharedFile(this.name, this.bytes);
  final String name;
  final Uint8List bytes;
}

/// Hands files the app made (a replica's QR label as a PNG) to the phone's
/// share sheet, which also lists printing (ShareFilePlugin.kt on Android).
/// Not on every platform: [available] says.
abstract interface class FileSharer {
  Future<bool> get available;

  /// Opens the share sheet for [files] (PNG images); false when it could
  /// not be opened.
  Future<bool> sharePng(List<SharedFile> files, {String title = ''});
}

/// The system share sheet for a game's share card (PNG) and its exports (GPX,
/// CSV) (draft RFC "player profile, game session and after-action",
/// increments 7 and 8; decisions PRF-19, PRF-20, SHR-*): SharePlugin.kt (a
/// `FileProvider` on `cache/shares/`) and SharePlugin.swift
/// (`UIActivityViewController`). A file goes to the app's cache, is handed to
/// the sheet and is deleted after sharing (iOS) or at the next share and
/// [clear] (Android, which is not told when the other app is done). Nothing
/// else leaves the phone. Not on every platform: [available] says.
abstract interface class SessionSharer {
  Future<bool> get available;

  /// Opens the share sheet for one [file] of [mime] (`image/png`,
  /// `application/gpx+xml` or `text/csv`, matching the file's extension);
  /// false when it could not be opened or the person closed it without
  /// sharing (iOS tells; Android does not).
  Future<bool> share(SharedFile file, {required String mime, String title});

  /// Deletes what a share left in the cache.
  Future<void> clear();
}

/// A file the user picked: its plain [name] and its [bytes] (at most the
/// limit asked for, plus one byte, so that a file over it can be told).
final class PickedFile {
  const PickedFile(this.name, this.bytes);
  final String name;
  final Uint8List bytes;
}

/// Android's file chooser (FilePickerPlugin.kt: ACTION_OPEN_DOCUMENT, so no
/// storage permission is asked), for the phone controller's registration
/// import (decision PIM-1). Not on every platform: [available] says.
abstract interface class FilePicker {
  Future<bool> get available;

  /// Opens the chooser for files of [mimes]; null when the user cancels or
  /// the file cannot be read. At most [maxBytes] + 1 bytes are read.
  Future<PickedFile?> pick({
    required List<String> mimes,
    required int maxBytes,
  });
}

/// Where a photo can come from on this phone.
final class PhotoSources {
  const PhotoSources({
    this.camera = false,
    this.gallery = false,
    this.cutout = false,
  });
  final bool camera;
  final bool gallery;

  /// Whether the phone can cut the background out of a photo ([PhotoSource.cutout]):
  /// iOS 17 and later with Vision's foreground mask; on Android only in a
  /// build with a model bundled (PhotoPlugin.kt's `CUTOUT_MODEL_BUNDLED`, off
  /// until the model's licence is checked, RFC 0000 PRF-5).
  final bool cutout;
}

/// A replica's photo for the arsenal (decision PRF-6): taken with the
/// camera or picked from the gallery (PhotoPlugin.kt: the camera app through
/// ACTION_IMAGE_CAPTURE, the system's document chooser for the gallery, no
/// Google Play services, decision PD5; PhotoPlugin.swift:
/// UIImagePickerController and PHPickerViewController). The plugin hands back
/// a JPEG it drew again at most [maxSide] pixels on its long side, so the
/// original's metadata (the place it was taken, the camera) is left behind.
/// Not on every platform: [sources] says.
abstract interface class PhotoSource {
  Future<PhotoSources> get sources;

  /// A photo from the camera; null when the person cancels, the camera
  /// permission is refused or there is no camera app.
  Future<Uint8List?> take({required int maxSide});

  /// A photo from the gallery; null when the person cancels.
  Future<Uint8List?> pick({required int maxSide});

  /// [photo] (a JPEG) with its background cut out, as a PNG with a
  /// transparent background drawn at most [maxSide] pixels on its long side;
  /// null when the phone cannot ([PhotoSources.cutout]) or finds no person or
  /// object in it. Done on the phone: nothing leaves it (RFC 0000 PRF-5).
  Future<Uint8List?> cutout(Uint8List photo, {required int maxSide});
}

/// The field's Wi-Fi for a phone that is the field controller (slice S6 of
/// PE24; FieldWifiPlugin.kt): what network the phone is on, its hotspot,
/// Android's settings for both, and a local-only hotspot the app starts
/// itself (a network of its own whose name and password Android chooses,
/// with no internet, gone when the app lets it go).
abstract interface class FieldWifiService {
  Future<FieldWifiInfo> info();

  /// Opens Android's hotspot (tethering) settings; false when it cannot.
  Future<bool> openHotspotSettings();

  /// Opens Android's Wi-Fi settings; false when it cannot.
  Future<bool> openWifiSettings();

  /// Starts a local-only hotspot, or says why Android refused
  /// ([LocalHotspot.error]).
  Future<LocalHotspot> startLocalHotspot();
  Future<void> stopLocalHotspot();
}

enum HotspotState { on, off, unknown }

final class FieldWifiInfo {
  const FieldWifiInfo({
    this.available = false,
    this.wifiEnabled = false,
    this.ssid,
    this.hotspot = HotspotState.unknown,
    this.localHotspot,
  });

  /// The plugin answered (false: iOS, a test without a fake).
  final bool available;
  final bool wifiEnabled;

  /// The network the phone is on, when Android tells (it needs location).
  final String? ssid;
  final HotspotState hotspot;

  /// The local-only hotspot the app holds now, if any.
  final LocalHotspot? localHotspot;

  static FieldWifiInfo fromMap(Map<Object?, Object?> m) {
    final ssid = m['ssid'];
    final local = m['local'];
    return FieldWifiInfo(
      available: m.isNotEmpty,
      wifiEnabled: m['wifi_enabled'] == true,
      ssid: ssid is String && ssid.isNotEmpty ? ssid : null,
      hotspot:
          HotspotState.values.asNameMap()[m['hotspot']] ?? HotspotState.unknown,
      localHotspot: local is Map ? LocalHotspot.fromMap(local) : null,
    );
  }
}

final class LocalHotspot {
  const LocalHotspot({this.ssid, this.passphrase, this.error});

  final String? ssid;
  final String? passphrase;

  /// Why it did not start: permission, location_off, incompatible_mode,
  /// tethering_disallowed, no_channel, generic, unavailable.
  final String? error;

  bool get started => ssid != null && error == null;

  /// The text of a Wi-Fi QR code (the "WIFI:" form phones' cameras read):
  /// players join the network by scanning it.
  String? get qrText {
    final s = ssid;
    if (s == null) return null;
    String esc(String v) {
      final out = StringBuffer();
      for (final c in v.split('')) {
        if (r'\;,:"'.contains(c)) out.write(r'\');
        out.write(c);
      }
      return out.toString();
    }

    final p = passphrase;
    return p == null || p.isEmpty
        ? 'WIFI:T:nopass;S:${esc(s)};;'
        : 'WIFI:T:WPA;S:${esc(s)};P:${esc(p)};;';
  }

  static LocalHotspot fromMap(Map<Object?, Object?> m) => LocalHotspot(
    ssid: m['ssid'] as String?,
    passphrase: m['passphrase'] as String?,
    error: m['error'] as String?,
  );
}

/// The system browser for a social login (decision PKA-1): a Custom Tab on
/// Android. The person signs in at the provider there; the site's redirect
/// to its `/app/oidc` App Link brings the answer back to the app
/// (lib/site/site_auth.dart).
abstract interface class AuthBrowser {
  /// Opens [url] (https only); false when no browser could be opened.
  Future<bool> open(Uri url);
}

/// Why a passkey could not be made or used: `cancelled` (the person closed
/// the sheet), `no_credential` (none for this site on the phone),
/// `unsupported` (no credential provider: Android before 14, or none set
/// up), `failed`.
class PasskeyException implements Exception {
  PasskeyException(this.reason);

  final String reason;

  bool get cancelled => reason == 'cancelled';

  @override
  String toString() => 'PasskeyException($reason)';
}

/// Passkeys through Android's Credential Manager (PasskeyPlugin.kt). The
/// request is the WebAuthn options JSON the site server made, the answer the
/// credential JSON the site server verifies; the app holds no key.
abstract interface class PasskeyService {
  /// Whether this phone can make and use passkeys.
  Future<bool> available();

  /// Registers a passkey: [optionsJson] is `navigator.credentials.create`'s
  /// public-key options as JSON; the answer is the registration response.
  Future<String> create(String optionsJson);

  /// Uses a passkey: [optionsJson] is the request options as JSON; the
  /// answer is the authentication response.
  Future<String> get(String optionsJson);
}
