import 'package:flutter/material.dart';

import 'conversation_feed.dart';

class GroupsTabView extends StatelessWidget {
  const GroupsTabView({required this.query, super.key});

  final String query;

  @override
  Widget build(BuildContext context) {
    return ConversationFeed(query: query, groupsOnly: true);
  }
}
