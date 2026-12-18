import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:iuqt/app/core/storage/storage_providers.dart';
import '../../features/auth/session/viewmodels/session_controller.dart';
import '../../features/conversations/apis/chat_repository.dart';
import '../../features/messages/individual/models/message_models.dart';
import 'chat_socket_service.dart';
import 'chat_store.dart';

/// Confirms delivery only after the message is already in the local database.
/// Rows leave the queue only after the delivery HTTP call succeeds.
class DeliveryReceipts {
  DeliveryReceipts(this._ref);

  final Ref _ref;
  static Future<void> _queue = Future<void>.value();
  static Timer? _retry;
  static var _attempts = 0;
  static var _imported = false;

  Future<void> afterStored(SentMessage message) async {
    final me = _account();
    if (me == null || message.senderId == me) return;
    if (message.id.isEmpty || message.conversationId.isEmpty) return;
    if (message.status.isNotEmpty && message.status != 'sent') return;
    await _enqueue(me, message.conversationId, [message.id]);
    await flush();
  }

  /// Incoming rows still stored as `sent`. Does not acknowledge an id that
  /// is not in the local database.
  Future<void> ackConversation(String conversationId) async {
    final me = _account();
    if (me == null || conversationId.isEmpty) return;
    final store = _ref.read(chatStoreProvider);
    for (var pass = 0; pass < 20; pass++) {
      if (_account() != me) return;
      final ids = await store.pendingIncomingIds(
        conversationId: conversationId,
        userId: me,
      );
      if (ids.isEmpty) break;
      await _enqueue(me, conversationId, ids);
      await flush();
      if (_account() != me) return;
    }
  }

  Future<void> flush() {
    final run = _queue.then((_) => _flushAccount());
    _queue = run.then((_) {}, onError: (_, _) {});
    return run;
  }

  String? _account() {
    final id = _ref.read(sessionProvider).value?.profile?.id;
    if (id == null || id.isEmpty) return null;
    return id;
  }

  Future<void> _flushAccount() async {
    final me = _account();
    if (me == null) return;
    await _importPreferences(me);
    if (_account() != me) return;
    final store = _ref.read(chatStoreProvider);
    final repository = _ref.read(chatRepositoryProvider);
    final socket = _ref.read(chatSocketControllerProvider);
    final pending = await store.deliveryAckBatch(me);
    if (pending.isEmpty) {
      _attempts = 0;
      return;
    }
    var failed = false;
    for (final entry in pending.entries) {
      final ids = entry.value;
      for (var start = 0; start < ids.length; start += 100) {
        if (_account() != me) return;
        final end = start + 100 > ids.length ? ids.length : start + 100;
        final batch = [
          for (final id in ids.sublist(start, end))
            if (isServerMessageId(id)) id,
        ];
        final localOnly = [
          for (final id in ids.sublist(start, end))
            if (!isServerMessageId(id)) id,
        ];
        if (localOnly.isNotEmpty) {
          await store.removeDeliveryAcks(
            userId: me,
            conversationId: entry.key,
            messageIds: localOnly,
          );
        }
        if (batch.isEmpty) continue;
        socket.ackDelivered(entry.key, batch);
        try {
          await repository.ackDelivered(
            conversationId: entry.key,
            messageIds: batch,
          );
        } catch (error) {
          debugPrint('Delivery ACK kept for retry: $error');
          failed = true;
          continue;
        }
        if (_account() != me) return;
        await store.removeDeliveryAcks(
          userId: me,
          conversationId: entry.key,
          messageIds: batch,
        );
        try {
          await store.patchMessageStatus(
            conversationId: entry.key,
            messageIds: batch,
            status: 'delivered',
          );
        } catch (error) {
          debugPrint('Delivery status update kept locally as sent: $error');
        }
      }
    }
    if (_account() != me) return;
    if (!failed) {
      final left = await store.deliveryAckBatch(me, limit: 1);
      if (left.isEmpty) {
        _attempts = 0;
        return;
      }
    }
    _scheduleRetry();
  }

  Future<void> _enqueue(
    String userId,
    String conversationId,
    List<String> ids,
  ) {
    return _ref.read(chatStoreProvider).enqueueDeliveryAcks(
      userId: userId,
      conversationId: conversationId,
      messageIds: ids,
    );
  }

  Future<void> _importPreferences(String userId) async {
    if (_imported) return;
    _imported = true;
    final raw = _ref.read(preferencesServiceProvider).readPendingDeliveryAcks();
    if (raw == null || raw.isEmpty) return;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return;
      for (final user in decoded.entries) {
        final chats = user.value;
        if (chats is! Map) continue;
        for (final chat in chats.entries) {
          final ids = chat.value;
          if (ids is! List) continue;
          await _ref.read(chatStoreProvider).enqueueDeliveryAcks(
            userId: '${user.key}',
            conversationId: '${chat.key}',
            messageIds: [for (final id in ids) '$id'],
          );
        }
      }
      await _ref.read(preferencesServiceProvider).writePendingDeliveryAcks('');
    } catch (error) {
      _imported = false;
      debugPrint('Delivery ACK import kept for retry: $error');
    }
  }

  void _scheduleRetry() {
    if (_attempts >= 6) return;
    _attempts += 1;
    final seconds = [4, 8, 15, 30, 60, 120][_attempts - 1];
    _retry?.cancel();
    _retry = Timer(Duration(seconds: seconds), () {
      unawaited(flush());
    });
  }
}
