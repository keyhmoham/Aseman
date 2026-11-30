import 'package:aseman/src/app_dependencies.dart';
import 'package:aseman/src/core/network/session_controller.dart';
import 'package:aseman/src/core/network/session_store.dart';
import 'package:aseman/src/core/settings/app_settings.dart';
import 'package:aseman/src/core/theme/app_theme.dart';
import 'package:aseman/src/core/theme/default_theme_packs.dart';
import 'package:aseman/src/core/theme/theme_pack.dart';
import 'package:aseman/src/core/theme/theme_pack_controller.dart';
import 'package:aseman/src/data/repositories/market_repository.dart';
import 'package:aseman/src/data/repositories/messenger_repository.dart';
import 'package:aseman/src/data/repositories/room_repository.dart';
import 'package:flutter/material.dart';

import '../../fake_aseman_service.dart';
import 'fakes.dart';

/// The app's real theme around [child], as `theme_matrix_audit_test` builds it:
/// a plain MaterialApp has a transparent bottom-sheet theme the app never uses
/// bare, so a test with one cannot see a sheet that forgot the app's chrome.
Widget themedHost(ThemePack pack, bool dark, Widget child) {
  final settings = AppSettingsController()..themeMode = dark ? ThemeMode.dark : ThemeMode.light;
  final packs = ThemePackController()..pack = pack;
  settings.syncPaletteToPack(pack);
  return AppSettingsScope(
    controller: settings,
    child: ThemePackScope(
      controller: packs,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightWith(settings.accent, pack: pack, paletteId: settings.paletteId),
        darkTheme: AppTheme.darkWith(settings.accent, pack: pack, paletteId: settings.paletteId),
        themeMode: settings.themeMode,
        home: child is Scaffold ? child : Scaffold(body: child),
      ),
    ),
  );
}

List<ThemePack> get themePacks => DefaultThemePacks.all;

/// The app's dependencies with a fake Decillion service and a fake messenger gateway.
AppDependencies fakeDeps({FakeMessengerApi? messenger, FakeAgentApi? agents}) {
  final service = FakeAsemanService();
  final api = messenger ?? FakeMessengerApi();
  final d = AppDependencies(
    sessionController: SessionController(service),
    service: service,
    marketRepository: MarketRepository(service),
    roomRepository: RoomRepository(service),
    messengerApi: api,
    messengers: MessengerRepository(api, pollEvery: const Duration(hours: 1), messagePollEvery: const Duration(hours: 1)),
    agentApi: agents ?? FakeAgentApi(),
  );
  d.sessionController.setSession(const Session(
    accountId: '00000000000000010000000000000001',
    handle: 'test',
    token: 'x',
    privateKey: '',
    publicKey: '',
    homeSpaceId: FakeAsemanService.homeId,
  ));
  return d;
}
