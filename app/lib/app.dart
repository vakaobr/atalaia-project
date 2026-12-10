// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

/// The app's root: the services every screen uses (the phone through the
/// Kotlin plugins, the node runner, storage, the mode catalogue), the
/// settings, the language and the theme.
library;

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'branding/field_branding.dart';
import 'checkin/checkin_client.dart';
import 'checkin/field_route.dart';
import 'checkin/field_trust.dart';
import 'checkin/my_replicas.dart';
import 'controller/controller_isolate.dart';
import 'controller/controller_shell.dart';
import 'controller/prop_link.dart';
import 'core/node_runner.dart';
import 'l10n/strings.dart';
import 'modes/mode_catalog.dart';
import 'modes/prop_mode_fetch.dart';
import 'platform/channels.dart';
import 'platform/beacon_scan.dart';
import 'platform/location.dart';
import 'platform/services.dart';
import 'platform/links.dart';
import 'player/field_feed.dart';
import 'pod/pod_transports.dart';
import 'session/session_model.dart' show GameSession;
import 'session/session_store.dart';
import 'site/site_api.dart';
import 'site/site_auth.dart';
import 'platform/local_notifications.dart';
import 'site/inbox_controller.dart';
import 'site/site_client.dart';
import 'site/site_link.dart';
import 'site/session_history.dart';
import 'site/session_upload.dart';
import 'site/site_screens.dart';
import 'storage/app_store.dart';
import 'ui/home_screen.dart';
import 'ui/theme.dart';

/// Builds the GM console's web view (a test replaces it: no WebView there).
typedef ConsoleViewBuilder = Widget Function(BuildContext context, Uri url);

/// Where a field's branding comes from: its addresses, over its pinned CA
/// when there is one (a check-in or a join payload), else plain HTTP(S).
typedef BrandingSourceFor = BrandingSource Function(
  List<String> urls,
  PinnedField? field,
);

BrandingSource ioBrandingSource(List<String> urls, PinnedField? field) =>
    IoBrandingSource(
      urls,
      field?.client() ??
          (HttpClient()..connectionTimeout = const Duration(seconds: 8)),
    );

class AppServices {
  AppServices({
    required this.runner,
    required this.device,
    required this.kiosk,
    required this.foreground,
    required this.nfc,
    required this.qr,
    required this.store,
    ModeCatalog? modes,
    this.feedConnect = ioConnect,
    this.consoleView,
    this.usbPods,
    this.blePods,
    FieldHttp Function(PinnedField field)? fieldHttp,
    CaFetcher? caFetch,
    this.location,
    this.beacons,
    this.linkConnect,
    BrandingSourceFor? brandingSource,
    SiteHttp Function(Uri origin)? siteHttp,
    this.links,
    this.authBrowser,
    this.passkeys,
    this.share,
    this.sessionShare,
    this.picker,
    this.photos,
    this.wifi,
    this.notifications,
    bool uploadRetryTimer = true,
    this.inboxPolling = true,
    Duration inboxInterval = inboxPollInterval,
    ControllerLauncher? controllerLauncher,
    ControllerAssetsLoader? controllerAssets,
    String? controllerDir,
    FieldRoutes? routes,
    Future<ModeHttp> Function(List<String> urls, Uint8List caSha256)? modeHttp,
  }) : modes = modes ?? ModeCatalog.builtin(),
       controller = ControllerShell(
         device: device,
         foreground: foreground,
         launcher: controllerLauncher,
         assets: controllerAssets,
         directory: controllerDir,
       ),
       brandingSource = brandingSource ?? ioBrandingSource,
       branding = BrandingCache(store),
       routes = routes ?? FieldRoutes(),
       checkins = CheckinStore(store),
       sessions = SessionStore(store),
       sites = SiteSessions(store, siteHttp ?? IoSiteHttp.new),
       tickets = TicketStore(store) {
    uploads = SessionUploads(
      store,
      sessions,
      sites,
      retryTimer: uploadRetryTimer,
    );
    inbox = InboxController(
      store,
      sites,
      notifications,
      interval: inboxInterval,
    );
    this.fieldHttp = fieldHttp ?? ((f) => IoFieldHttp(f, routes: this.routes));
    trust = FieldTrust(store, fetch: caFetch, routes: this.routes);
    // The winning address of a field is kept in its pinned record (check-R3).
    this.routes.persist = trust.remember;
    modeFetcher = PropModeFetcher(
      cache: PropModeCache(store),
      runner: runner,
      open:
          modeHttp ??
          (urls, ca) async => IoModeHttp(await trust.forGame(urls, ca)),
    );
  }

  /// The phone's own plugins, the core from the APK.
  factory AppServices.platform(AppStore store, DeviceServices device) =>
      AppServices(
        runner: createNodeRunner(),
        device: device,
        kiosk: ChannelKioskService(),
        foreground: ChannelForegroundService(),
        nfc: ChannelNfcService(),
        qr: ChannelQrScanner(),
        store: store,
        usbPods: ChannelPodTransport.usb,
        blePods: ChannelPodTransport.ble,
        location: ChannelLocationService(),
        beacons: ChannelBeaconScanService(),
        links: ChannelAppLinks(),
        authBrowser: ChannelAuthBrowser(),
        passkeys: ChannelPasskeyService(),
        share: ChannelFileSharer(),
        sessionShare: ChannelSessionSharer(),
        picker: ChannelFilePicker(),
        photos: ChannelPhotoSource(),
        wifi: ChannelFieldWifi(),
        notifications: ChannelLocalNotifications(device),
      );

  final NodeRunner runner;
  final DeviceServices device;
  final KioskService kiosk;
  final ForegroundService foreground;
  final NfcService nfc;
  final QrScanner qr;
  final AppStore store;
  final ModeCatalog modes;
  final FeedConnect feedConnect;
  final ConsoleViewBuilder? consoleView;
  final ChannelPodTransport? usbPods;
  final ChannelPodTransport? blePods;

  /// Field check-in (ADR-P3-13): the field controller's API over its pinned
  /// CA (tests give a fake controller), the pinned fields, the player's
  /// replicas and check-ins.
  late final FieldHttp Function(PinnedField field) fieldHttp;
  late final FieldTrust trust;

  /// Gets the signed mode packages a joined game needs from its controller
  /// (PKF-1; lib/modes/prop_mode_fetch.dart).
  late final PropModeFetcher modeFetcher;

  /// Which of a field's addresses answered, and the last failures (check-R1
  /// to check-R5): the requests, the feed and the "does not answer" screens
  /// share it.
  final FieldRoutes routes;
  final CheckinStore checkins;

  /// The player's game sessions, kept on the phone (lib/session/).
  final SessionStore sessions;

  /// The queue that uploads a session, and only by the player's choice its
  /// track, to the player's account on a site server (lib/site/session_upload.dart).
  late final SessionUploads uploads;

  /// The site inbox: polled while the app is open, with a local notification
  /// for what is new (lib/site/inbox_controller.dart; no push). [notifications]
  /// is the phone's local notifications (null: none).
  late final InboxController inbox;
  final LocalNotifications? notifications;

  /// Whether the app polls the inbox by itself (tests turn it off and call
  /// `inbox.poll()`).
  final bool inboxPolling;

  /// The phone's location, for position reports (null: not available).
  final LocationService? location;

  /// The iBeacons it hears, for indoor position reports (decisions BLE-1 to
  /// BLE-9; null: none: GPS only).
  final BeaconScanService? beacons;

  /// How a prop links to the controller over Wi-Fi (tests give a fake; null:
  /// wss:// with the CA the join payload names, prop_link.dart).
  final LinkConnect? linkConnect;

  /// Field and team branding (decisions BR1-BR24): what the app keeps per
  /// field, and how it asks a controller for it (tests give a fake).
  final BrandingCache branding;
  final BrandingSourceFor brandingSource;

  /// Online registration on a field's site server (decision S16-13): a
  /// session per site (tests give a fake server), the tickets kept, and the
  /// links that open the app at a field's games (null: none).
  final SiteSessions sites;
  final TicketStore tickets;
  final AppLinks? links;

  /// Logging in without a password (decision PKA-1): the system browser for
  /// a social login, passkeys through the Credential Manager (null: not
  /// available), and the returns from the browser the link handler gives.
  final AuthBrowser? authBrowser;
  final PasskeyService? passkeys;
  final authReturns = AuthReturns();

  /// The login methods of [session]'s site, with this phone's browser and
  /// passkeys.
  SiteAuth authOf(SiteSession session) => SiteAuth(
    session,
    browser: authBrowser,
    passkeys: passkeys,
    returns: authReturns,
  );

  /// The page of the account's history of a session's game, when a site this
  /// phone is signed in to already has it (the after-action view's link).
  Future<WidgetBuilder?> historyLinkFor(GameSession session) =>
      sessionHistoryLink(sites, session);

  /// The signed-in account's call sign for the share card (null: none).
  Future<String?> callSignFor() => accountCallSign(sites);

  /// The share sheet, for a replica's QR label as a PNG (null: none).
  final FileSharer? share;

  /// The share sheet for a game's share card and exports (null: none).
  final SessionSharer? sessionShare;

  /// Android's file chooser, for the phone controller's registration import
  /// (null: none).
  final FilePicker? picker;

  /// The camera and the gallery, for a replica's photo in the arsenal
  /// (null: none).
  final PhotoSource? photos;

  /// The field's Wi-Fi for the controller role (null: not available).
  final FieldWifiService? wifi;

  /// The phone's field controller (slice S6 of PE24): it outlives its
  /// screen, so it lives here (tests give a fake launcher and assets).
  final ControllerShell controller;
}

/// The settings, saved whenever they change.
class AppController extends ChangeNotifier {
  AppController(this.services, this.settings);

  final AppServices services;
  final AppSettings settings;

  Strings get strings => Strings(settings.language);

  Future<void> update(void Function(AppSettings s) change) async {
    change(settings);
    notifyListeners();
    await services.store.saveSettings(settings);
  }
}

class AppScope extends InheritedNotifier<AppController> {
  const AppScope({
    required AppController controller,
    required super.child,
    super.key,
  }) : super(notifier: controller);

  static AppController of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;

  /// Without listening to changes (for callbacks).
  static AppController read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AppScope>()!.notifier!;
}

extension AppContext on BuildContext {
  AppController get app => AppScope.of(this);
  AppServices get services => AppScope.read(this).services;
}

class AtalaiaApp extends StatefulWidget {
  const AtalaiaApp({
    required this.services,
    required this.settings,
    this.home,
    super.key,
  });

  final AppServices services;
  final AppSettings settings;

  /// The first screen (the role selector unless a test says otherwise).
  final Widget? home;

  @override
  State<AtalaiaApp> createState() => _AtalaiaAppState();
}

class _AtalaiaAppState extends State<AtalaiaApp> {
  late final controller = AppController(widget.services, widget.settings);
  final _navigator = GlobalKey<NavigatorState>();
  StreamSubscription<String>? _links;

  @override
  void initState() {
    super.initState();
    unawaited(widget.services.uploads.load()); // queued uploads go on
    if (widget.services.inboxPolling) {
      widget.services.inbox.start(() => controller.strings);
    }
    final links = widget.services.links;
    if (links != null) {
      _links = links.links.listen(_open);
      unawaited(links.initial().then((l) => l == null ? null : _open(l)));
    }
  }

  /// A link to a field's games (`atalaia://register?...`): its screen on
  /// top of whatever is open; anything else is ignored.
  void _open(String text) {
    final back = OidcReturn.parse(text);
    if (back != null) {
      widget.services.authReturns.add(back); // whoever waits for it
      return;
    }
    final link = SiteGameLink.parse(text);
    final nav = _navigator.currentState;
    if (link == null || nav == null) return;
    unawaited(
      nav.push(MaterialPageRoute<void>(builder: (_) => SiteScreen(link: link))),
    );
  }

  @override
  void dispose() {
    unawaited(_links?.cancel());
    widget.services.inbox.stop();
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppScope(
    controller: controller,
    child: ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final strings = controller.strings;
        return StringsScope(
          strings: strings,
          child: MaterialApp(
            navigatorKey: _navigator,
            title: 'Atalaia',
            debugShowCheckedModeBanner: false,
            theme: atalaiaTheme(Brightness.light),
            darkTheme: atalaiaTheme(Brightness.dark),
            themeMode: controller.settings.theme,
            locale: strings.language.locale,
            supportedLocales: [for (final l in AppLanguage.values) l.locale],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            builder: (context, child) =>
                StringsScope(strings: strings, child: child!),
            home: widget.home ?? const HomeScreen(),
          ),
        );
      },
    ),
  );
}
