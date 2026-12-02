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
    expect(h.loadedIds.toSet(), {'generic', 'whatsapp', 'telegram', 'discord', 'signal', 'slack', 'meta', 'gmessages', 'gvoice', 'twitter', 'linkedin', 'bluesky', 'zulip', 'irc'});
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
    final s = (await h.render(
        message({'body': 'build passed', 'native': {'com.beeper.per_message_profile': {'displayname': 'CI'}, 'fi.mau.discord.webhook_metadata': {'id': '1', 'name': 'CI'}}}),
        chat('discord')))!;
    expect([for (final n in s.above) n['props']['text']], ['Sent as CI', 'Sent by a webhook']);
  });

  test('an edit that changes what a bridge added, but not how many keys, is drawn again', () async {
    final h = await host(realApi());
    if (h == null) return;
    final a = message({'id': r'$same', 'native': {'fi.mau.telegram.dice': {'emoticon': '🎲', 'value': 2}}});
    final b = message({'id': r'$same', 'native': {'fi.mau.telegram.dice': {'emoticon': '🎲', 'value': 6}}});
    expect((await h.render(a, chat('telegram')))!.body!['props']['caption'], 'Dice: 2');
    expect((await h.render(b, chat('telegram')))!.body!['props']['caption'], 'Dice: 6');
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

  test('a network the server has no plugin for is drawn by the generic one', () async {
    final h = await host(realApi());
    if (h == null) return;
    final m = message({'poll': {'question': 'q', 'max_selections': 1, 'disclosed': true, 'answers': [{'id': 'a', 'text': 'A'}]}});
    expect((await h.render(m, chat('somenewnetwork')))!.body!['type'], 'ChatPoll');
  });

  // ── every network's plugin, against the shapes its bridge produces (read from the bridge's source) ──

  List<String> texts(PluginSlots? s) => [for (final n in [...?s?.above, ...?s?.below]) '${n['props']['text']}'];

  group('every network has a plugin, and it draws what its bridge sends', () {
    test('every network the gateway can run is named by a plugin the host loads', () async {
      final h = await host(realApi());
      if (h == null) return;
      const networks = ['whatsapp', 'telegram', 'signal', 'discord', 'slack', 'facebook', 'instagram', 'gmessages', 'gvoice', 'twitter', 'linkedin', 'bluesky', 'zulip', 'irc'];
      for (final n in networks) {
        expect(h.loadedFor(n), isTrue, reason: '$n has a plugin');
        // Its own plugin, not only the generic one.
        final own = realApi().pluginList.where((p) => p.networks.contains(n));
        expect(own, isNotEmpty, reason: '$n is named by a plugin of its own');
      }
    });

    test('calls, disappearing timers and view-once media are drawn on every network (bridgev2\'s shared keys)', () async {
      final h = await host(realApi());
      if (h == null) return;
      for (final n in ['whatsapp', 'signal', 'telegram', 'facebook', 'gvoice']) {
        final call = await h.render(message({'native': {'com.beeper.action_message': {'type': 'call', 'call_type': 'video'}}}), chat(n));
        expect(texts(call), ['Video call'], reason: n);
      }
      final voice = await h.render(message({'native': {'com.beeper.action_message': {'type': 'call', 'call_type': 'voice'}}}), chat('gvoice'));
      expect(texts(voice), ['Voice call']);
      // mautrix-whatsapp's own notice for a changed timer.
      final timer = await h.render(message({'native': {'com.beeper.action_message': {'type': 'disappearing_timer', 'timer': 86400000, 'timer_type': 'after_read'}}}), chat('whatsapp'));
      expect(texts(timer), ['Disappearing messages: 1 day']);
      final off = await h.render(message({'native': {'com.beeper.action_message': {'type': 'disappearing_timer', 'timer': 0}}}), chat('whatsapp'));
      expect(texts(off), ['Disappearing messages are off']);
      final per = await h.render(message({'native': {'com.beeper.disappearing_timer': {'type': 'after_read', 'timer': 7200000}}}), chat('signal'));
      expect(texts(per), ['Disappears 2 hours after it is read']);
      final once = await h.render(message({'native': {'com.beeper.view_limited': {'type': 'count', 'count': 1}}}), chat('signal'));
      expect(texts(once), ['View once']);
      final upgrade = await h.render(message({'native': {'com.beeper.action_message': {'type': 'telegram_supergroup_upgrade'}}}), chat('telegram'));
      expect(texts(upgrade), ['This group was upgraded to a supergroup']);
    });

    test('WhatsApp: an AI response, a sticker pack, a file that could not be fetched, an answer to a business message', () async {
      final h = await host(realApi());
      if (h == null) return;
      final ai = await h.render(message({'native': {'fi.mau.whatsapp.rich_response_id': 'r1', 'fi.mau.whatsapp.rich_message': <String, dynamic>{}}}), chat('whatsapp'));
      expect(texts(ai), ['AI-generated response']);
      final failed = await h.render(message({'kind': 'image', 'native': {'fi.mau.whatsapp.failed_media': <String, dynamic>{}}}), chat('whatsapp'));
      expect(texts(failed), ['This file could not be downloaded from WhatsApp yet']);
      final reply = await h.render(message({'native': {'fi.mau.whatsapp.interactive_response_message': <String, dynamic>{}}}), chat('whatsapp'));
      expect(texts(reply), ['Reply to a business message']);

      final m = message({'native': {'fi.mau.whatsapp.stickerpack': {'id': 'pack 1', 'name': 'Cats', 'publisher': 'Ann', 'description': 'Cute', 'animated': true, 'lottie': false}}});
      final pack = (await h.render(m, chat('whatsapp')))!.body!;
      expect(pack['type'], 'ChatCard');
      expect(pack['props']['title'], 'Cats');
      expect(pack['props']['subtitle'], 'By Ann');
      final acts = await h.act('pack_action', {'id': 'open_pack'}, m, chat('whatsapp'));
      expect((acts.single as PluginOpenUrl).url.toString(), 'https://wa.me/stickerpack/pack%201');
      // The plugin never reacts, replies or sends anything for the person: nothing but a link.
      expect(acts.whereType<PluginReact>(), isEmpty);
    });

    test('Telegram: a sticker pack, a GIF, an image sent as a file', () async {
      final h = await host(realApi());
      if (h == null) return;
      final m = message({'native': {'fi.mau.telegram.stickerpack': {'id': '5', 'short_name': 'Cats_by_x', 'emoji_pack': false}}});
      final pack = (await h.render(m, chat('telegram')))!.body!;
      expect(pack['props']['title'], 'Sticker pack');
      final acts = await h.act('pack_action', {'id': 'open_pack'}, m, chat('telegram'));
      expect((acts.single as PluginOpenUrl).url.toString(), 'https://t.me/addstickers/Cats_by_x');
      final emoji = message({'native': {'fi.mau.telegram.stickerpack': {'id': '6', 'short_name': 'Smile', 'emoji_pack': true}}});
      expect((await h.act('pack_action', {'id': 'open_pack'}, emoji, chat('telegram'))).single, isA<PluginOpenUrl>().having((a) => a.url.path, 'path', '/addemoji/Smile'));
      final gif = await h.render(message({'kind': 'video', 'native': {'info': {'fi.mau.telegram.gif': true}, 'fi.mau.telegram.force_document': true}}), chat('telegram'));
      expect(texts(gif), ['GIF', 'Sent as a file, not compressed']);
      final empty = await h.render(message({'native': {'fi.mau.telegram.unexpected_empty_message': true}}), chat('telegram'));
      expect(texts(empty), ['Telegram sent an empty message']);
    });

    test('Signal: a shared contact, a payment, a gift badge, a sticker pack', () async {
      final h = await host(realApi());
      if (h == null) return;
      final m = message({'native': {'fi.mau.signal.contact': {
        'name': {'givenName': 'Ann', 'familyName': 'Lee'},
        'number': [{'value': '+15551234567'}, {'value': '+15557654321', 'label': 'work'}],
        'email': [{'value': 'ann@example.com'}],
        'organization': 'Acme',
      }}});
      final card = (await h.render(m, chat('signal')))!.body!;
      expect(card['props']['title'], 'Ann Lee');
      expect(card['props']['subtitle'], '+15551234567');
      expect(card['props']['lines'], containsAll(['Acme', 'ann@example.com', '+15557654321']));
      final acts = await h.act('contact_action', {'id': 'copy_phone'}, m, chat('signal'));
      expect((acts.single as PluginCopy).text, '+15551234567');

      final pay = await h.render(message({'native': {'fi.mau.signal.payment': {'Item': {'Notification': {'note': 'lunch'}}}}}), chat('signal'));
      expect(texts(pay), ['Payment: lunch', 'Open Signal to see or answer a payment']);
      final gift = await h.render(message({'native': {'fi.mau.signal.gift_badge': {'receiptCredentialPresentation': 'AAAA'}}}), chat('signal'));
      expect(texts(gift), ['Gift badge', 'Open Signal to see a gift badge']);

      final pk = message({'native': {'fi.mau.signal.stickerpack': {'pack_id': 'ab12', 'pack_key': 'cd34'}}});
      expect((await h.render(pk, chat('signal')))!.body!['props']['title'], 'Sticker pack');
      expect(((await h.act('pack_action', {'id': 'open_pack'}, pk, chat('signal'))).single as PluginOpenUrl).url.toString(), 'https://signal.art/addstickers/#pack_id=ab12&pack_key=cd34');
      // A key that is not hex never becomes a link.
      final bad = message({'native': {'fi.mau.signal.stickerpack': {'pack_id': 'ab12', 'pack_key': 'x&evil=1'}}});
      expect(await h.act('pack_action', {'id': 'open_pack'}, bad, chat('signal')), isEmpty);
    });

    test('Slack: a huddle that ended, a bot, a layout that could not be read', () async {
      final h = await host(realApi());
      if (h == null) return;
      final huddle = await h.render(message({'kind': 'notice', 'body': 'Huddle ended'}), chat('slack'));
      expect(texts(huddle), ['Huddle ended']);
      final bot = await h.render(message({'body': 'deploy done', 'sender': {'id': '@b', 'name': 'Deploybot (bot)', 'me': false}}), chat('slack'));
      expect(texts(bot), ['Bot']);
      final blocks = await h.render(message({'kind': 'notice', 'body': 'Failed to convert Slack message blocks'}), chat('slack'));
      expect(texts(blocks), ['Slack sent a layout that could not be shown here']);
      expect(await h.render(message({'body': 'plain'}), chat('slack')), isNull);
    });

    test('Facebook and Instagram: a shared post, a story reply, a post that was not loaded', () async {
      final h = await host(realApi());
      if (h == null) return;
      for (final n in ['facebook', 'instagram']) {
        final m = message({'native': {
          'external_url': 'https://www.instagram.com/p/abc/',
          'com.beeper.meta.full_post_title': 'Sunset by the sea',
          'com.beeper.meta.caption_body_text': 'caption here',
          'fi.mau.instagram.xma_fetch_status': 'skip',
          'com.beeper.unresolved_media': {'kind': 'permanent'},
        }});
        final s = (await h.render(m, chat(n)))!;
        final card = s.below.firstWhere((x) => x['type'] == 'ChatCard');
        expect(card['props']['title'], 'Sunset by the sea');
        expect(card['props']['subtitle'], 'www.instagram.com');
        expect(card['props']['lines'], ['caption here']);
        expect(texts(s), contains('The shared post is not loaded here. Open it with the link.'));
        final acts = await h.act('post_action', {'id': 'open_post'}, m, chat(n));
        expect((acts.single as PluginOpenUrl).url.toString(), 'https://www.instagram.com/p/abc/');
      }
      final story = await h.render(message({'native': {'com.beeper.relation_preview_type': 'story_reply', 'com.beeper.relation_snippet': 'Replied to your story'}}), chat('instagram'));
      expect(texts(story), ['Reply to a story']);
      // An address that is not http(s) never becomes a card or a link.
      final js = message({'native': {'external_url': 'javascript:alert(1)', 'com.beeper.meta.full_post_title': 'x'}});
      final s = (await h.render(js, chat('instagram')))!;
      expect(s.below.where((x) => x['type'] == 'ChatCard'), isEmpty);
      expect(await h.act('post_action', {'id': 'open_post'}, js, chat('instagram')), isEmpty);
    });

    test('Google Voice, X, Bluesky: the notices their bridges send', () async {
      final h = await host(realApi());
      if (h == null) return;
      expect(texts(await h.render(message({'body': 'Voicemail: call me back'}), chat('gvoice'))), ['Voicemail']);
      expect(texts(await h.render(message({'body': 'Voicemail • 0:42'}), chat('gvoice'))), ['Voicemail']);
      expect(await h.render(message({'body': 'a voicemail is a thing'}), chat('gvoice')), isNull);
      expect(texts(await h.render(message({'kind': 'notice', 'body': 'Failed to convert attachment from Twitter'}), chat('twitter'))), ['An attachment could not be shown here. Open it on X.']);
      expect(texts(await h.render(message({'kind': 'notice', 'body': 'Unsupported message'}), chat('bluesky'))), ['This kind of message is not supported here. Open it on Bluesky.']);
    });

    test('Google Messages, LinkedIn, Zulip and IRC send nothing a plugin can add, and say so by drawing nothing', () async {
      final h = await host(realApi());
      if (h == null) return;
      for (final n in ['gmessages', 'linkedin', 'zulip', 'irc']) {
        expect(await h.render(message({'body': 'hello'}), chat(n)), isNull, reason: n);
      }
      // Link previews, polls and locations still come from the generic plugin on those networks.
      final p = await h.render(message({'native': {'com.beeper.linkpreviews': [{'matched_url': 'https://example.com', 'og:title': 'Example'}]}}), chat('linkedin'));
      expect(p!.below.single['type'], 'ChatLinkPreview');
    });

    test('a plugin asks the host for nothing the manifest did not grant: the WhatsApp plugin cannot copy', () async {
      final h = await host(realApi());
      if (h == null) return;
      final m = message({'native': {'fi.mau.telegram.contact': {'first_name': 'A', 'phone_number': '1'}}});
      // Telegram's plugin may copy; WhatsApp's was never granted it.
      expect(await h.act('contact_action', {'id': 'copy_phone'}, m, chat('telegram')), hasLength(1));
      expect(await h.act('contact_action', {'id': 'copy_phone'}, m, chat('whatsapp')), isEmpty);
    });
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
