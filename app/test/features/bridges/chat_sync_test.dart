import 'package:aseman/src/data/models/messenger.dart';
import 'package:aseman/src/data/repositories/messenger_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

/// Every network the gateway runs a bridge for.
const _networks = ['whatsapp', 'telegram', 'signal', 'discord', 'slack', 'facebook', 'instagram', 'gmessages', 'gvoice', 'twitter', 'linkedin', 'bluesky', 'zulip', 'irc'];

MessengerPlatform platformOf(String id, {bool connected = true}) => MessengerPlatform(
      id: id,
      name: id,
      state: 'up',
      support: 'supported',
      logins: connected ? [MessengerLogin(id: '$id-1', name: 'Me', state: 'CONNECTED', platform: id)] : const [],
    );

class FakePlugins extends ChangeNotifier implements ChatSyncPlugins {
  FakePlugins([Set<String> loaded = const {}]) : loaded = {...loaded};
  final Set<String> loaded;
  int started = 0;

  @override
  Listenable get changes => this;

  @override
  Future<void> ensureLoaded() async => started++;

  @override
  bool loadedFor(String network) => loaded.contains('*') || loaded.contains(network);

  void load(String network) {
    loaded.add(network);
    notifyListeners();
  }
}

void main() {
  group('chat list synchronization', () {
    late FakeMessengerApi api;
    late MessengerRepository repo;

    setUp(() {
      api = FakeMessengerApi();
      repo = MessengerRepository(api, syncEvery: Duration.zero, syncTries: 10);
    });
    tearDown(() => repo.dispose());

    Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 30));

    test('every connected network, WhatsApp included, has its chats read in when the app opens', () async {
      api.platformList = [for (final n in _networks) platformOf(n)];
      api.chatList = [for (final n in _networks) chatOf(id: 'c-$n', platform: n, title: n)];
      await repo.init();
      await settle();
      expect(api.syncCalls.toSet(), _networks.toSet(), reason: 'each network is asked to sync its chat list');
      expect(repo.chats.map((c) => c.platform).toSet(), _networks.toSet(), reason: 'all of them are in the one mixed list');
      for (final n in _networks) {
        expect(repo.isSyncing(n), isFalse);
        expect(repo.syncState[n]?.chats, 1);
      }
    });

    test('a network that is not connected is not synced', () async {
      api.platformList = [platformOf('whatsapp'), platformOf('telegram', connected: false)];
      await repo.init();
      await settle();
      expect(api.syncCalls, ['whatsapp']);
    });

    test('a network whose chats are still arriving is asked again until it settles, and the list grows meanwhile', () async {
      api.platformList = [platformOf('whatsapp')];
      api.syncScript['whatsapp'] = [
        const PlatformSync(platform: 'whatsapp', chats: 2, syncing: true),
        const PlatformSync(platform: 'whatsapp', chats: 5, syncing: true),
        const PlatformSync(platform: 'whatsapp', chats: 7),
      ];
      api.chatList = [chatOf(id: 'a', platform: 'whatsapp')];
      await repo.init();
      await settle();
      expect(api.syncCalls.where((c) => c == 'whatsapp').length, 3);
      expect(repo.syncState['whatsapp']!.chats, 7);
      expect(repo.isSyncing('whatsapp'), isFalse);
      expect(repo.anySyncing, isFalse);
    });

    test('a plugin loading reads its network\'s chats again, and only its network\'s', () async {
      final plugins = FakePlugins();
      repo.attachPlugins(plugins);
      api.platformList = [platformOf('whatsapp'), platformOf('telegram')];
      await repo.init();
      await settle();
      expect(plugins.started, 1, reason: 'the repository starts the plugins, so a chat need not be opened first');
      api.syncCalls.clear();

      plugins.load('whatsapp');
      await settle();
      expect(api.syncCalls, ['whatsapp']);

      plugins.load('*'); // the generic plugin draws every network
      await settle();
      expect(api.syncCalls.toSet(), {'whatsapp', 'telegram'});
    });

    test('a plugin loading for a network that is not connected syncs nothing', () async {
      final plugins = FakePlugins();
      repo.attachPlugins(plugins);
      api.platformList = [platformOf('whatsapp', connected: false)];
      await repo.init();
      await settle();
      plugins.load('whatsapp');
      await settle();
      expect(api.syncCalls, isEmpty);
    });

    test('a login that finishes is read in once, and connecting again after a logout reads it again', () async {
      api.platformList = [platformOf('signal', connected: false)];
      await repo.init();
      await settle();
      expect(api.syncCalls, isEmpty);

      api.platformList = [platformOf('signal')];
      await repo.refreshPlatforms();
      await settle();
      expect(api.syncCalls, ['signal']);

      await repo.refreshPlatforms(); // the settings page refreshing is not a reason to sync again
      await settle();
      expect(api.syncCalls, ['signal']);

      api.platformList = [platformOf('signal', connected: false)];
      await repo.refreshPlatforms();
      api.platformList = [platformOf('signal')];
      await repo.refreshPlatforms();
      await settle();
      expect(api.syncCalls, ['signal', 'signal']);
    });

    test('one network failing does not stop the others, and says why', () async {
      api.platformList = [platformOf('whatsapp'), platformOf('telegram')];
      api.syncFails.add('whatsapp');
      api.chatList = [chatOf(id: 't', platform: 'telegram')];
      await repo.init();
      await settle();
      expect(api.syncCalls.toSet(), {'whatsapp', 'telegram'});
      expect(repo.chats.map((c) => c.id), ['t']);
      expect(repo.isSyncing('whatsapp'), isFalse);
    });

    test('the stream tells which network is syncing, and a settled list is read once more', () async {
      api.chatList = [chatOf(id: 'a', platform: 'whatsapp')];
      await repo.init();
      repo.applyEvent(const GatewayEvent('sync', platform: 'whatsapp', state: 'syncing', count: 3));
      expect(repo.isSyncing('whatsapp'), isTrue);
      expect(repo.syncState['whatsapp']!.chats, 3);
      expect(repo.anySyncing, isTrue);

      api.chatList = [chatOf(id: 'a', platform: 'whatsapp'), chatOf(id: 'b', platform: 'whatsapp', activity: 5)];
      repo.applyEvent(const GatewayEvent('sync', platform: 'whatsapp', state: 'idle', count: 2));
      await settle();
      expect(repo.isSyncing('whatsapp'), isFalse);
      expect(repo.chats.map((c) => c.id).toSet(), {'a', 'b'});
    });

    test('a sync event parses from the gateway\'s JSON', () {
      final e = GatewayEvent.parse('sync', {'type': 'sync', 'platform': 'whatsapp', 'state': 'syncing', 'count': 12});
      expect([e.type, e.platform, e.state, e.count], ['sync', 'whatsapp', 'syncing', 12]);
      final s = PlatformSync.fromJson({'platform': 'telegram', 'chats': 4, 'syncing': true, 'joined': 1});
      expect([s.platform, s.chats, s.syncing, s.joined], ['telegram', 4, true, 1]);
    });

    test('syncing never sends a message', () async {
      api.platformList = [platformOf('whatsapp')];
      await repo.init();
      await settle();
      expect(api.sent, isEmpty);
    });
  });
}
