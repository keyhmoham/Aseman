import 'package:flutter/foundation.dart' show kIsWeb;

import 'core/network/api_client.dart';
import 'core/network/messenger_gateway.dart';
import 'core/network/session_controller.dart';
import 'data/repositories/agent_overlay_repository.dart';
import 'data/repositories/market_repository.dart';
import 'data/repositories/messenger_repository.dart';
import 'data/repositories/room_repository.dart';
import 'data/services/buddy_service.dart';
import 'features/bridges/plugins/plugin_host.dart';
import 'shared/widgets/avatar.dart';

/// Base URL of the Buddy gateway. Override at build time with
/// `--dart-define=API_BASE_URL=...` (web/mobile) or edit here. The special
/// value `same-origin` makes a web build call the server it is served from
/// (the docker compose setup serves the app and proxies the API on one origin).
const String kApiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://10.0.2.2:8080',
);

/// Where the messenger gateway (`/_buddy/v1`) lives, when it is not on the same
/// server as the Decillion API. The web build is served by the Buddy container, so
/// its gateway is on the page's own origin and this stays empty. A native build
/// (Android, iOS, desktop) talks to the Decillion node for the API, and that node
/// has no `/_buddy/` route: set this to the Buddy container's address
/// (`--dart-define=MESSENGER_BASE_URL=https://...`) or the messengers cannot connect.
/// Empty (or `same-origin`) means the gateway is beside the API.
const String kMessengerBaseUrl = String.fromEnvironment('MESSENGER_BASE_URL');

/// The effective API base URL (resolves `same-origin` on the web).
String resolveApiBaseUrl() {
  if (kApiBaseUrl == 'same-origin' || kApiBaseUrl.isEmpty) {
    return kIsWeb ? Uri.base.origin : 'http://10.0.2.2:8080';
  }
  return kApiBaseUrl;
}

/// The effective messenger gateway base URL: [kMessengerBaseUrl] when set, else the
/// API's own ([apiBase]). `same-origin` means the page's origin on the web.
String resolveMessengerBaseUrl(String apiBase, {String configured = kMessengerBaseUrl}) {
  final raw = configured.trim();
  if (raw.isEmpty) return apiBase;
  if (raw == 'same-origin') return kIsWeb ? Uri.base.origin : apiBase;
  return raw.replaceAll(RegExp(r'/+$'), '');
}

/// App-level composition root. Provides the signed API client, the server
/// service and the repositories consumed by the UI.
class AppDependencies {
  AppDependencies({
    required this.sessionController,
    required this.service,
    required this.marketRepository,
    required this.roomRepository,
    this.messengerApi,
    this.messengers,
    this.agentApi,
    this.messengerPlugins,
  }) {
    // Avatars anywhere in the app show their pictures through this service.
    Avatars.resolve = service.avatarImage;
  }

  factory AppDependencies.create({String? baseUrl, String? messengerBaseUrl}) {
    final client = BuddyApiClient(baseUrl: baseUrl ?? resolveApiBaseUrl());
    final service = BuddyService(client);
    final sessionController = SessionController(service);
    // The messenger gateway lives beside the API on the same origin unless
    // MESSENGER_BASE_URL says otherwise (native builds: the API is a Decillion
    // node, the gateway is the Buddy container). A server without one answers
    // 404 and the messenger features simply do not appear.
    final gateway = MessengerGateway(
      baseUrl: messengerBaseUrl ?? resolveMessengerBaseUrl(client.baseUrl),
      session: () => client.session,
    );
    sessionController.addListener(() {
      if (!sessionController.isLoggedIn) gateway.reset();
    });
    // A messenger's chats are read into the Chats tab when its plugin loads.
    final plugins = MessengerPluginHost(gateway);
    final messengers = MessengerRepository(gateway)..attachPlugins(plugins);
    return AppDependencies(
      sessionController: sessionController,
      service: service,
      marketRepository: MarketRepository(service),
      roomRepository: RoomRepository(service),
      messengerApi: gateway,
      messengers: messengers,
      agentApi: DecillionAgentApi(service),
      messengerPlugins: plugins,
    );
  }

  /// Wiring with a pre-built service (used by tests with a fake service).
  factory AppDependencies.withService(BuddyService service) {
    final sessionController = SessionController(service);
    return AppDependencies(
      sessionController: sessionController,
      service: service,
      marketRepository: MarketRepository(service),
      roomRepository: RoomRepository(service),
    );
  }

  final SessionController sessionController;
  final BuddyService service;
  final MarketRepository marketRepository;
  final RoomRepository roomRepository;

  /// The messenger gateway and what is built on it; null where there is none
  /// (tests, or a build that does not include messengers).
  final MessengerApi? messengerApi;
  final MessengerRepository? messengers;
  final AgentApi? agentApi;

  /// The messenger plugins the server offers (they draw messages and add composer entries).
  final MessengerPluginHost? messengerPlugins;
}
