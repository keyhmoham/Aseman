import 'package:flutter/material.dart';

import '../../app_dependencies.dart';
import '../desk/data/desk_api.dart';
import '../desk/presentation/desk_controller.dart';
import '../messenger/presentation/dm_desk_panel.dart';

/// The desk of an agent thread's room, drawn the way a direct chat draws its own: the pages and Elpian
/// reports the agents showed, the apps they opened, the computer. Kept apart from the chat page so
/// that this stack loads only when a person opens it.
class AgentDesk extends StatefulWidget {
  const AgentDesk({super.key, required this.dependencies, required this.spaceId, required this.roomId, required this.title});
  final AppDependencies dependencies;
  final String spaceId;
  final String roomId;
  final String title;

  @override
  State<AgentDesk> createState() => _AgentDeskState();
}

class _AgentDeskState extends State<AgentDesk> {
  late final DeskController _desk = DeskController(DeskApi.of(widget.dependencies.service))..attach(widget.spaceId, widget.roomId);

  @override
  void dispose() {
    _desk.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => DmDeskPanel(
        dependencies: widget.dependencies,
        controller: _desk,
        spaceId: widget.spaceId,
        roomId: widget.roomId,
        title: widget.title,
      );
}
