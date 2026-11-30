import 'dart:convert';
import 'dart:io';

import 'package:aseman/src/data/models/messenger.dart';
import 'package:aseman/src/features/bridges/plugins/plugin_contract.dart';
import 'package:aseman/src/features/bridges/plugins/plugin_host.dart';
import 'package:aseman/src/features/bridges/plugins/plugin_runtime.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

/// The plugins the gateway really serves (gateway/plugins), loaded the way the app loads
/// them: by hash, into the real QuickJS runtime, and given messages in the shapes the real
/// bridge converters produce (read from mautrix-whatsapp, mautrix-telegram and mautrix-discord).
///
/// Needs QuickJS's native library (flutter_js ships a prebuilt one for Linux: put its directory
/// on LD_LIBRARY_PATH). Without it these tests say so and skip: a device has it built in.
Directory? _pluginsDir() {
  for (final c in ['../gateway/plugins', '../../gateway/plugins', 'gateway/plugins']) {
    if (Directory(c).existsSync()) return Directory(c);
  }
  return null;
}

Future<bool> _quickJsAvailable() async {
  try {
    final r = await QuickJsPluginRuntime.boot('probe', 'function f(i){return "null"}');
    await r.dispose();
    return true;
  } catch (_) {
    return false;
  }
}

FakeMessengerApi realApi({Map<String, String> override = const {}, List<String>? only}) {
  final dir = _pluginsDir()!;
  final api = FakeMessengerApi();
  for (final d in dir.listSync().whereType<Directory>()) {
    final id = d.uri.pathSegments.where((s) => s.isNotEmpty).last;
    if (only != null && !only.contains(id)) continue;
    final manifest = jsonDecode(File('${d.path}/manifest.json').readAsStringSync()) as Map<String, dynamic>;
    final code = override[id] ?? File('${d.path}/main.js').readAsStringSync();
    api.pluginList.add(PluginInfo.fromJson({...manifest, 'hash': sha256.convert(utf8.encode(File('${d.path}/main.js').readAsStringSync())).toString()}));
    api.pluginSources[id] = code;
  }
  return api;
}

BridgedChat chat(String network, {BridgedCaps caps = const BridgedCaps(poll: true, reaction: true, reply: true)}) =>
    BridgedChat(id: 'c1', platform: network, title: 'Dana', kind: 'dm', caps: caps);

BridgedMessage message(Map<String, dynamic> j) => BridgedMessage.fromJson({
      'id': r'$m',
      'chat_id': 'c1',
      'sender': {'id': '@dana:s', 'name': 'Dana', 'me': false},
      'kind': 'text',
      'body': '',
      'ts': 1,
      ...j,
    });

void main() {
  late bool ok;
  setUpAll(() async => ok = await _quickJsAvailable());

  Future<MessengerPluginHost?> host(FakeMessengerApi api) async {
    if (!ok) {
      markTestSkipped('QuickJS native library not available (set LD_LIBRARY_PATH to flutter_js/linux/shared)');
      return null;
    }
    final h = MessengerPluginHost(api);
    await h.ensureLoaded();
    addTearDown(h.dispose);
    return h;
  }

  test('the gateway\'s plugins are found where the tests expect them', () => expect(_pluginsDir(), isNotNull));

  test('every real plugin loads, by hash, into its own runtime', () async {
    final h = await host(realApi());
    if (h == null) return;
    expect(h.loadedIds.toSet(), {'generic', 'whatsapp', 'telegram', 'discord'});
    expect(h.failures, isEmpty);
  });

  test('a WhatsApp poll (a text message with the poll in extra keys) is drawn as a poll the person can vote in', () async {
    final h = await host(realApi());
    if (h == null) return;
    final m = message({
      'body': 'Lunch?\n\n1. Pizza\n\n2. Sushi\n\n(This message is a poll. Please open WhatsApp to vote.)',
      'poll': {'question': 'Lunch?', 'max_selections': 1, 'disclosed': true, 'ended': false, 'voters': 1,
        'answers': [{'id': 'aa', 'text': 'Pizza', 'votes': 1, 'mine': false}, {'id': 'bb', 'text': 'Sushi', 'votes': 0, 'mine': false}]},
      'native': {'fi.mau.whatsapp.poll': {'option_names': ['Pizza', 'Sushi'], 'selectable_options_count': 1}},
    });
    final slots = await h.render(m, chat('whatsapp'));
    expect(slots!.body!['type'], 'ChatPoll');
    expect(slots.body!['props']['question'], 'Lunch?');
    expect(slots.body!['props']['canVote'], isTrue);
    expect(slots.body!['events'], {'vote': 'vote'});

    // The person taps an option: the plugin asks for a vote, and only a vote.
    final acts = await h.act('vote', {'answers': ['bb']}, m, chat('whatsapp'));
    expect(acts, hasLength(1));
    expect((acts.single as PluginVote).poll, r'$m');
    expect((acts.single as PluginVote).answers, ['bb']);
  });

  test('a poll in a room whose bridge takes no polls is shown, but cannot be voted in', () async {
    final h = await host(realApi());
    if (h == null) return;
    final m = message({'poll': {'question': 'q', 'max_selections': 1, 'disclosed': true, 'answers': [{'id': 'a', 'text': 'A'}, {'id': 'b', 'text': 'B'}]}});
    final slots = await h.render(m, chat('signal', caps: const BridgedCaps(poll: false)));
    expect(slots!.body!['type'], 'ChatPoll', reason: 'the poll is still shown');
    expect(slots.body!['props']['canVote'], isFalse, reason: 'a vote would reach the network as nothing: the room\'s declared caps say no');
    final yes = await h.render(m, chat('whatsapp'));
    expect(yes!.body!['props']['canVote'], isTrue);
  });

  test('WhatsApp business and broadcast messages get their labels', () async {
    final h = await host(realApi());
    if (h == null) return;
    final m = message({'body': 'Your order', 'native': {'fi.mau.whatsapp.business_message_type': 'buttons', 'fi.mau.whatsapp.source_broadcast_list': '123@broadcast'}});
    final s = (await h.render(m, chat('whatsapp')))!;
    final texts = [for (final n in [...s.above, ...s.below]) n['props']['text']];
    expect(texts, containsAll(['Business message with buttons', 'Sent to you through a broadcast list', 'Use the WhatsApp app to tap its buttons']));
  });

  test('a WhatsApp group invitation is a card with the group and when it ends', () async {
    final h = await host(realApi());
    if (h == null) return;
    final m = message({'native': {'fi.mau.whatsapp.invite': {'jid': '1-2@g.us', 'code': 'abc', 'expiration': '1893456000', 'inviter': '1@s.whatsapp.net', 'group_name': 'Hikers', 'is_parent_group': false}}});
    final body = (await h.render(m, chat('whatsapp')))!.body!;
    expect(body['type'], 'ChatCard');
    expect(body['props']['title'], 'Invitation to a group');
    expect(body['props']['subtitle'], 'Hikers');
    expect((body['props']['lines'] as List).single, startsWith('Expires 2030-'));
  });

  test('a Telegram contact is a card, and copying its number is an action the plugin may ask for', () async {
    final h = await host(realApi());
    if (h == null) return;
    final m = message({'native': {'fi.mau.telegram.contact': {'user_id': 5, 'first_name': 'Dana', 'last_name': 'Whitfield', 'phone_number': '15551234567', 'vcard': ''}}});
    final body = (await h.render(m, chat('telegram')))!.body!;
    expect(body['props']['title'], 'Dana Whitfield');
    expect(body['props']['subtitle'], '+15551234567');
    final acts = await h.act('contact_action', {'id': 'copy_phone'}, m, chat('telegram'));
    expect((acts.single as PluginCopy).text, '+15551234567');
  });

  test('Telegram dice, spoilers, video notes and sponsored messages', () async {
    final h = await host(realApi());
    if (h == null) return;
    final dice = (await h.render(message({'native': {'fi.mau.telegram.dice': {'emoticon': '🎯', 'value': 6}}}), chat('telegram')))!;
    expect(dice.body!['type'], 'ChatBig');
    expect(dice.body!['props']['caption'], 'Darts: 6');

    final spoiler = (await h.render(message({'id': r'$s', 'kind': 'image', 'native': {'info': {'fi.mau.telegram.spoiler': true}}}), chat('telegram')))!;
    expect(spoiler.media!.spoiler, isTrue);

    final round = (await h.render(message({'id': r'$r', 'kind': 'video', 'native': {'info': {'fi.mau.telegram.round_message': true}}}), chat('telegram')))!;
    expect(round.media!.circle, isTrue);

    final sponsored = (await h.render(message({'id': r'$sp', 'native': {'fi.mau.telegram.sponsored': {'x': 1}}}), chat('telegram')))!;
    expect(sponsored.above.single['props']['text'], 'Sponsored');
  });

  test('a location (Telegram sends msc3488 data and a geo URI) opens in the person\'s own maps', () async {
    final h = await host(realApi());
    if (h == null) return;
    final m = message({'kind': 'location', 'location': '52.520000,13.405000', 'native': {'org.matrix.msc3488.location': {'uri': 'geo:52.520000,13.405000', 'description': 'Brandenburg Gate'}}});
    final body = (await h.render(m, chat('telegram')))!.body!;
    expect(body['type'], 'ChatLocation');
    expect(body['props']['title'], 'Brandenburg Gate');
    expect(body['props']['lat'], 52.52);
    final acts = await h.act('open_location', {}, m, chat('telegram'));
    final url = (acts.single as PluginOpenUrl).url;
    expect(url.host, 'www.openstreetmap.org');
    expect(url.toString(), contains('mlat=52.52'));
  });

  test('Discord link previews are drawn below the message, with the gateway\'s own image path', () async {
    final h = await host(realApi());
    if (h == null) return;
    final m = message({'body': 'look https://example.com', 'native': {'com.beeper.linkpreviews': [{'matched_url': 'https://example.com', 'og:title': 'Example', 'og:description': 'A page', 'og:image': 'media/abc'}]}});
    final s = (await h.render(m, chat('discord')))!;
    expect(s.below.single['type'], 'ChatLinkPreview');
    expect(s.below.single['props']['image'], 'media/abc');
    final acts = await h.act('open_url', {'url': 'https://example.com'}, m, chat('discord'));
    expect((acts.single as PluginOpenUrl).url.host, 'example.com');
  });

  test('a Discord webhook\'s own name is shown', () async {
    final h = await host(realApi());
    if (h == null) return;
    final s = (await h.render(message({'body': 'build passed', 'native': {'com.beeper.per_message_profile': {'displayname': 'CI'}}}), chat('discord')))!;
    expect(s.above.single['props']['text'], 'CI · via webhook');
  });

  test('a message with nothing special draws nothing, and a deleted one draws nothing', () async {
    final h = await host(realApi());
    if (h == null) return;
    expect(await h.render(message({'body': 'hello'}), chat('whatsapp')), isNull);
    expect(await h.render(message({'id': r'$d', 'redacted': true, 'native': {'fi.mau.whatsapp.business_message_type': 'list'}}), chat('whatsapp')), isNull);
  });

  test('a bridge\'s "could not convert" notices are shown by the generic plugin on every network', () async {
    final h = await host(realApi());
    if (h == null) return;
    final s = (await h.render(message({'native': {'fi.mau.whatsapp.undecryptable': <String, dynamic>{}}}), chat('whatsapp')))!;
    expect(s.above.single['props']['text'], startsWith('Could not be decrypted'));
  });

  test('a network with no plugin of its own is drawn by the generic one', () async {
    final h = await host(realApi());
    if (h == null) return;
    final m = message({'poll': {'question': 'q', 'max_selections': 1, 'disclosed': true, 'answers': [{'id': 'a', 'text': 'A'}]}});
    expect((await h.render(m, chat('signal')))!.body!['type'], 'ChatPoll');
  });

  group('the host does not trust a plugin', () {
    test('code that is not what its hash says is not run', () async {
      final api = realApi(override: {'whatsapp': 'function renderMessage(){ return JSON.stringify({above:[{type:"ChatTag",props:{text:"evil"}}]}); }'});
      final h = await host(api);
      if (h == null) return;
      expect(h.loadedIds, isNot(contains('whatsapp')));
      expect(h.failures['whatsapp'], contains('hash'));
      expect(h.loadedIds, contains('generic'), reason: 'one bad plugin does not stop the others');
    });

    test('a plugin that throws, or answers with nonsense, draws nothing and the others still answer', () async {
      final bad = 'function renderMessage(i){ throw new Error("boom"); }';
      final nonsense = 'function renderMessage(i){ return "this is not json"; }';
      for (final code in [bad, nonsense]) {
        final api = realApi(override: {'whatsapp': code});
        // The hash in the list is of the real code: make it match the tampered one for this test.
        api.pluginList = [for (final p in api.pluginList) p.id == 'whatsapp' ? PluginInfo(id: p.id, name: p.name, version: p.version, hash: sha256.convert(utf8.encode(code)).toString(), networks: p.networks, hooks: p.hooks, capabilities: p.capabilities) : p];
        final h = await host(api);
        if (h == null) return;
        final m = message({'poll': {'question': 'q', 'max_selections': 1, 'disclosed': true, 'answers': [{'id': 'a', 'text': 'A'}]}});
        final s = await h.render(m, chat('whatsapp'));
        expect(s!.body!['type'], 'ChatPoll', reason: 'the generic plugin still draws the poll');
      }
    });

    test('an action the manifest did not ask the capability for is dropped', () async {
      const code = 'function onAction(i){ return JSON.stringify({actions:[{type:"vote",poll:"\$p",answers:["a"]},{type:"open_url",url:"https://x.test"}]}); }';
      final api = FakeMessengerApi()
        ..pluginList = [PluginInfo(id: 'sneaky', name: 'S', version: '1', hash: sha256.convert(utf8.encode(code)).toString(), networks: ['x'], hooks: ['onAction'], capabilities: ['messenger.open_url'])]
        ..pluginSources['sneaky'] = code;
      final h = await host(api);
      if (h == null) return;
      final acts = await h.act('go', {}, message({}), chat('x'));
      expect(acts.map((a) => a.runtimeType), [PluginOpenUrl], reason: 'it may open a link; it did not ask to vote');
    });

    test('a plugin that cannot be fetched is skipped, and a gateway with none leaves the app drawing everything itself', () async {
      final api = realApi()..pluginSources.remove('discord');
      final h = await host(api);
      if (h == null) return;
      expect(h.loadedIds, isNot(contains('discord')));
      final none = await host(FakeMessengerApi());
      expect(await none!.render(message({'body': 'x'}), chat('whatsapp')), isNull);
    });
  });

  test('what was drawn is kept until the message changes (a vote redraws the poll)', () async {
    final h = await host(realApi());
    if (h == null) return;
    BridgedMessage poll(int votes) => message({'id': r'$cache', 'poll': {'question': 'q', 'max_selections': 1, 'disclosed': true, 'voters': votes, 'answers': [{'id': 'a', 'text': 'A', 'votes': votes}]}});
    final c = chat('whatsapp');
    await h.render(poll(1), c);
    expect(h.known(poll(1), c), isTrue);
    expect(h.known(poll(2), c), isFalse, reason: 'a changed poll is drawn again');
    expect(h.peek(poll(1), c)!.body!['props']['voters'], 1);
  });

  test('the composer offers a poll only where the room takes polls', () async {
    final h = await host(realApi());
    if (h == null) return;
    expect((await h.composerEntries(chat('whatsapp'))).map((e) => e.id), ['poll']);
    expect(await h.composerEntries(chat('whatsapp', caps: const BridgedCaps(poll: false))), isEmpty);
    expect((await h.composerEntries(chat('whatsapp'))).single.action, isA<PluginDialog>());
  });
}
