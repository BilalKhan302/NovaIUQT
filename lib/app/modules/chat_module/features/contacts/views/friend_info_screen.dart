import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:iuqt/app/core/errors/app_failure.dart';
import 'package:iuqt/app/core/errors/failure_message.dart';
import 'package:iuqt/app/core/extensions/context_extensions.dart';
import 'package:iuqt/app/core/routing/app_routes.dart';
import 'package:iuqt/app/modules/chat_module/features/calling/widgets/call_backdrop.dart';
import 'package:iuqt/app/modules/chat_module/features/conversations/apis/chat_repository.dart';
import 'package:iuqt/app/modules/chat_module/features/scan/views/qr_widgets.dart';
import '../viewmodels/contacts_controller.dart';

class FriendInfoScreen extends ConsumerWidget {
  const FriendInfoScreen({
    required this.userId,
    required this.title,
    this.username,
    this.imageUrl,
    super.key,
  });

  final String userId;
  final String title;
  final String? username;
  final String? imageUrl;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.friendInfoTitle)),
      body: CallBackdrop(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(28, 36, 28, 28),
          child: Column(
            children: [
              ScanAvatar(name: title, imageUrl: imageUrl ?? '', radius: 56),
              const SizedBox(height: 18),
              Text(title, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w600)),
              if (username != null && username!.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text('@$username', style: const TextStyle(color: Color(0xFF5C6775))),
              ],
              const Spacer(),
              FilledButton(
                onPressed: () async {
                  try {
                    final created = await ref.read(chatRepositoryProvider).createConversation(userId);
                    if (!context.mounted) return;
                    context.push(
                      AppRoutes.conversationLocation(
                        created.id,
                        title: title,
                        peerId: userId,
                        image: imageUrl,
                      ),
                    );
                  } on AppFailure catch (failure) {
                    if (!context.mounted) return;
                    context.showMessage(failureMessage(l10n, failure));
                  }
                },
                child: Text(l10n.contactsMessage),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () async {
                  final confirmed = await showDialog<bool>(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: Text(l10n.contactsUnfriendTitle),
                      content: Text(l10n.contactsUnfriendBody),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context, false),
                          child: Text(l10n.commonCancel),
                        ),
                        FilledButton(
                          onPressed: () => Navigator.pop(context, true),
                          child: Text(l10n.contactsUnfriend),
                        ),
                      ],
                    ),
                  );
                  if (confirmed != true || !context.mounted) return;
                  final failure = await ref.read(contactsProvider.notifier).remove(userId);
                  if (!context.mounted) return;
                  if (failure != null) {
                    context.showMessage(failureMessage(l10n, failure));
                    return;
                  }
                  context.pop();
                },
                child: Text(l10n.contactsUnfriend),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
