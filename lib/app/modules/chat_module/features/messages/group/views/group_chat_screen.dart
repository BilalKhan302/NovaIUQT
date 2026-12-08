import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:iuqt/app/core/errors/failure_message.dart';
import 'package:iuqt/app/core/extensions/context_extensions.dart';
import 'package:iuqt/app/core/routing/app_routes.dart';
import 'package:iuqt/app/modules/chat_module/features/contacts/viewmodels/contacts_controller.dart';
import 'package:iuqt/app/modules/chat_module/features/calling/widgets/call_backdrop.dart';
import '../viewmodels/group_controller.dart';

class GroupChatScreen extends ConsumerStatefulWidget {
  const GroupChatScreen({super.key});

  @override
  ConsumerState<GroupChatScreen> createState() => _GroupChatScreenState();
}

class _GroupChatScreenState extends ConsumerState<GroupChatScreen> {
  final _name = TextEditingController();
  final _description = TextEditingController();
  final _selected = <String>{};

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    final l10n = context.l10n;
    final name = _name.text.trim();
    if (name.isEmpty || name.length > 100) {
      context.showMessage(l10n.chatGroupNameRequired);
      return;
    }
    final group = await ref.read(groupCreateProvider.notifier).create(
      name: name,
      memberIds: _selected.toList(),
      description: _description.text.trim(),
    );
    if (!mounted || group == null) {
      final failure = ref.read(groupCreateProvider).failure;
      if (mounted && failure != null) {
        context.showMessage(failureMessage(context.l10n, failure));
      }
      return;
    }
    context.pushReplacement(
      AppRoutes.conversationLocation(group.id, title: group.name, kind: 'group'),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final form = ref.watch(groupCreateProvider);
    final friends = ref.watch(contactsProvider).value?.friends ?? const [];
    return Scaffold(
      appBar: AppBar(title: Text(l10n.chatGroupCreate)),
      body: CallBackdrop(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const SizedBox(height: 12),
            TextField(
              controller: _name,
              decoration: InputDecoration(labelText: l10n.chatGroupName),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _description,
              decoration: InputDecoration(labelText: l10n.chatGroupDescription),
            ),
            const SizedBox(height: 16),
            Text(l10n.chatGroupPickFriends),
            if (friends.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Text(l10n.contactsEmptyFriends),
              )
            else
              for (final friend in friends)
                CheckboxListTile(
                  value: _selected.contains(friend.id),
                  title: Text(friend.label),
                  onChanged: form.submitting
                      ? null
                      : (checked) {
                          setState(() {
                            if (checked ?? false) {
                              if (_selected.length < 49) _selected.add(friend.id);
                            } else {
                              _selected.remove(friend.id);
                            }
                          });
                        },
                ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: form.submitting ? null : _create,
              child: form.submitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(l10n.chatGroupCreateAction),
            ),
          ],
        ),
      ),
    );
  }
}
