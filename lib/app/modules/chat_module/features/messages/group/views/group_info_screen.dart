import 'package:flutter/material.dart';

import 'package:iuqt/app/modules/chat_module/features/messages/individual/views/chat_info_screen.dart';

class GroupInfoScreen extends StatelessWidget {
  const GroupInfoScreen({required this.conversationId, super.key});

  final String conversationId;

  @override
  Widget build(BuildContext context) {
    return ChatInfoScreen(conversationId: conversationId, isGroup: true);
  }
}
