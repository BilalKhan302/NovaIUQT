import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/session/viewmodels/session_controller.dart';
import '../../features/conversations/apis/chat_repository.dart';
import '../../features/conversations/viewmodels/conversation_list_controller.dart';
import '../../features/messages/individual/viewmodels/thread_controller.dart';
import 'chat_store.dart';

/// Group live receipts are per member. The history `around` response is the
/// aggregate status for the sender's own messages.
class ReceiptReconcile {
  static final _timers = <String, Timer>{};

  static void schedule(
    Ref ref,
    String conversationId,
    List<String> messageIds,
  ) {
    if (conversationId.isEmpty || messageIds.isEmpty) return;
    _timers[conversationId]?.cancel();
    final ids = List<String>.from(messageIds);
    _timers[conversationId] = Timer(const Duration(milliseconds: 350), () {
      _timers.remove(conversationId);
      unawaited(_pull(ref, conversationId, ids));
    });
  }

  static Future<void> _pull(
    Ref ref,
    String conversationId,
    List<String> messageIds,
  ) async {
    final me = ref.read(sessionProvider).value?.profile?.id;
    if (me == null || me.isEmpty) return;
    try {
      final page = await ref.read(chatRepositoryProvider).around(
        conversationId: conversationId,
        messageId: messageIds.last,
        before: 20,
        after: 5,
      );
      final wanted = messageIds.toSet();
      for (final item in page.items) {
        if (item.senderId != me || !wanted.contains(item.messageId)) continue;
        await ref.read(chatStoreProvider).patchMessageStatus(
          conversationId: conversationId,
          messageIds: [item.messageId],
          status: item.status,
        );
        if (ref.exists(conversationListProvider)) {
          ref.read(conversationListProvider.notifier).applyAuthoritativeStatus(
            conversationId,
            item.messageId,
            item.status,
          );
        }
        if (ref.exists(threadProvider(conversationId))) {
          ref.read(threadProvider(conversationId).notifier).applyAuthoritative(
            item.messageId,
            item.status,
          );
        }
      }
    } catch (error) {
      debugPrint('Group receipt reconcile failed: $error');
    }
  }
}
