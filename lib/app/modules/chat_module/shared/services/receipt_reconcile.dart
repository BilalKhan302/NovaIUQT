import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/session/viewmodels/session_controller.dart';
import '../../features/conversations/apis/chat_repository.dart';
import '../../features/conversations/viewmodels/conversation_list_controller.dart';
import '../../features/messages/individual/models/message_models.dart';
import '../../features/messages/individual/viewmodels/thread_controller.dart';
import 'chat_store.dart';

/// Group live receipts are per member. History is the aggregate status for
/// the sender's own messages, including ids outside one around window.
class ReceiptReconcile {
  static final _timers = <String, Timer>{};
  static final _pending = <String, Set<String>>{};

  static void schedule(
    Ref ref,
    String conversationId,
    List<String> messageIds,
  ) {
    if (conversationId.isEmpty || messageIds.isEmpty) return;
    final bucket = _pending.putIfAbsent(conversationId, () => <String>{});
    for (final id in messageIds) {
      if (id.isNotEmpty) bucket.add(id);
    }
    _timers[conversationId]?.cancel();
    _timers[conversationId] = Timer(const Duration(milliseconds: 350), () {
      _timers.remove(conversationId);
      final ids = _pending.remove(conversationId)?.toList() ?? const [];
      if (ids.isEmpty) return;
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
    final wanted = messageIds.toSet();
    try {
      final latest = await ref.read(chatRepositoryProvider).history(
        conversationId: conversationId,
        limit: 100,
        direction: 'latest',
      );
      if (!_sameAccount(ref, me)) return;
      await _apply(ref, conversationId, me, wanted, latest.items);
      final missing = [
        for (final id in wanted)
          if (!_seen(latest.items, id)) id,
      ];
      for (final id in missing.take(30)) {
        if (!_sameAccount(ref, me)) return;
        final page = await ref.read(chatRepositoryProvider).around(
          conversationId: conversationId,
          messageId: id,
          before: 1,
          after: 1,
        );
        if (!_sameAccount(ref, me)) return;
        await _apply(ref, conversationId, me, wanted, page.items);
      }
      final unresolved = [
        for (final id in missing.skip(30)) id,
      ];
      if (unresolved.isNotEmpty && _sameAccount(ref, me)) {
        schedule(ref, conversationId, unresolved);
      }
    } catch (error) {
      debugPrint('Group receipt reconcile failed: $error');
    }
  }

  static bool _seen(List<HistoryMessage> items, String id) {
    for (final item in items) {
      if (item.messageId == id) return true;
    }
    return false;
  }

  static bool _sameAccount(Ref ref, String userId) {
    return ref.read(sessionProvider).value?.profile?.id == userId;
  }

  static Future<void> _apply(
    Ref ref,
    String conversationId,
    String me,
    Set<String> wanted,
    List<HistoryMessage> items,
  ) async {
    for (final item in items) {
      if (item.senderId != me || !wanted.contains(item.messageId)) continue;
      if (item.status.isEmpty) continue;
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
  }
}
