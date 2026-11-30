import 'package:flutter/material.dart';

import '../../app_dependencies.dart';
import '../../data/models/space.dart';
import 'bridged_chat_page.dart';
import 'network_mark.dart';

/// Opens a bridged chat on top of the current page (a phone) from a row of the
/// Chats list.
Future<void> showBridgedChat(BuildContext context, AppDependencies deps, ChatSummary chat) {
  return Navigator.of(context).push(MaterialPageRoute<void>(
    builder: (_) => BridgedChatView(dependencies: deps, chat: chat),
  ));
}

/// A bridged chat's page, for a row of the Chats list. [embedded] puts it in the
/// detail pane beside the list (no back button of its own).
class BridgedChatView extends StatelessWidget {
  const BridgedChatView({super.key, required this.dependencies, required this.chat, this.embedded = false});
  final AppDependencies dependencies;
  final ChatSummary chat;
  final bool embedded;

  @override
  Widget build(BuildContext context) {
    final repo = dependencies.messengers;
    final api = dependencies.messengerApi;
    if (repo == null || api == null) {
      return const Scaffold(body: Center(child: Text('Messengers are not available on this server.')));
    }
    return BridgedChatPage(
      repo: repo,
      api: api,
      chatId: chat.roomId,
      agents: dependencies.agentApi,
      platformName: networkName(chat.network),
      plugins: dependencies.messengerPlugins,
    );
  }
}
