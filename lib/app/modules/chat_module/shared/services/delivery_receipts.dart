import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/session/viewmodels/session_controller.dart';
import '../../features/conversations/apis/chat_repository.dart';
import '../../features/messages/individual/models/message_models.dart';
import 'chat_socket_service.dart';
import 'chat_store.dart';

/// Tells the server this phone has the message, so the sender's tick can
/// become the grey double check. Safe to repeat.
///
/// Without JPush VIP 送达, this ACK is required after kill/offline catch-up.
class DeliveryReceipts {
  DeliveryReceipts(this._ref);

  final Ref _ref;

  /// Cap local scan so huge threads do not block the UI; catch-up path
  /// should prefer [ackCatchUp] with the synced rows.
  static const _localScanLimit = 500;

  Future<void> ackLive(SentMessage message) async {
    final me = _ref.read(sessionProvider).value?.profile?.id;
    if (me == null || me.isEmpty || message.senderId == me) return;
    if (message.status.isNotEmpty && message.status != 'sent') return;
    await _confirm(message.conversationId, [message.id]);
  }

  /// ACK every incoming message returned by catch-up (non-VIP kill→open path).
  Future<void> ackCatchUp(
    String conversationId,
    List<HistoryMessage> added, {
    String? extraMessageId,
  }) async {
    final me = _ref.read(sessionProvider).value?.profile?.id;
    if (me == null || me.isEmpty || conversationId.isEmpty) return;
    final ids = <String>[
      for (final message in added)
        if (message.messageId.isNotEmpty &&
            message.senderId != me &&
            (message.status.isEmpty || message.status == 'sent'))
          message.messageId,
    ];
    final extra = extraMessageId;
    if (extra != null && extra.isNotEmpty && !ids.contains(extra)) {
      final mine = added.any(
        (message) => message.messageId == extra && message.senderId == me,
      );
      if (!mine) ids.add(extra);
    }
    if (ids.isEmpty) {
      await ackConversation(conversationId, extraMessageId: extraMessageId);
      return;
    }
    await _confirm(conversationId, ids);
  }

  /// Messages still marked `sent` for which this account is the recipient.
  Future<void> ackConversation(
    String conversationId, {
    String? extraMessageId,
  }) async {
    final me = _ref.read(sessionProvider).value?.profile?.id;
    if (me == null || me.isEmpty) return;
    final recent = await _ref.read(chatStoreProvider).latestMessages(
      conversationId,
      _localScanLimit,
    );
    final ids = <String>[
      for (final message in recent)
        if (message.messageId.isNotEmpty &&
            message.senderId != me &&
            message.status == 'sent')
          message.messageId,
    ];
    final extra = extraMessageId;
    if (extra != null && extra.isNotEmpty && !ids.contains(extra)) {
      final mine = recent.any(
        (message) => message.messageId == extra && message.senderId == me,
      );
      if (!mine) ids.add(extra);
    }
    await _confirm(conversationId, ids);
  }

  Future<void> _confirm(String conversationId, List<String> ids) async {
    if (conversationId.isEmpty || ids.isEmpty) return;
    final socket = _ref.read(chatSocketControllerProvider);
    final repository = _ref.read(chatRepositoryProvider);
    final store = _ref.read(chatStoreProvider);
    final acked = <String>[];
    for (var start = 0; start < ids.length; start += 100) {
      final end = start + 100 > ids.length ? ids.length : start + 100;
      final batch = ids.sublist(start, end);
      socket.ackDelivered(conversationId, batch);
      try {
        await repository.ackDelivered(
          conversationId: conversationId,
          messageIds: batch,
        );
        acked.addAll(batch);
      } catch (_) {
        // WS may still have delivered; local patch only after HTTP success.
      }
    }
    if (acked.isEmpty) return;
    try {
      await store.patchMessageStatus(
        conversationId: conversationId,
        messageIds: acked,
        status: 'delivered',
      );
    } catch (_) {}
  }
}
