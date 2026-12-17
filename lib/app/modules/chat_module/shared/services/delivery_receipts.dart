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
/// The HTTP response, including an empty id list, is what clears the queue.
class DeliveryReceipts {
  DeliveryReceipts(this._ref);

  final Ref _ref;
  static var _flushing = false;
  static Timer? _retry;
  static var _attempts = 0;

  Future<void> afterStored(SentMessage message) async {
    final me = _ref.read(sessionProvider).value?.profile?.id;
    if (me == null || me.isEmpty || message.senderId == me) return;
    if (message.id.isEmpty || message.conversationId.isEmpty) return;
    if (message.status.isNotEmpty && message.status != 'sent') return;
    await _remember(me, message.conversationId, [message.id]);
    await flush();
  }

  /// Incoming rows still stored as `sent`. Does not acknowledge an id that
  /// is not in the local database.
  Future<void> ackConversation(String conversationId) async {
    final me = _ref.read(sessionProvider).value?.profile?.id;
    if (me == null || me.isEmpty || conversationId.isEmpty) return;
    final store = _ref.read(chatStoreProvider);
    for (var pass = 0; pass < 20; pass++) {
      final ids = await store.pendingIncomingIds(
        conversationId: conversationId,
        userId: me,
      );
      if (ids.isEmpty) break;
      final before = _queued(me, conversationId);
      await _remember(me, conversationId, ids);
      await flush();
      if (_queued(me, conversationId) >= before && _queued(me, conversationId) > 0) {
        return;
      }
    }
    await flush();
  }

  Future<void> flush() async {
    if (_flushing) return;
    final me = _ref.read(sessionProvider).value?.profile?.id;
    if (me == null || me.isEmpty) return;
    _flushing = true;
    try {
      final pending = _read();
      final mine = pending[me];
      if (mine == null || mine.isEmpty) {
        _attempts = 0;
        return;
      }
      final socket = _ref.read(chatSocketControllerProvider);
      final repository = _ref.read(chatRepositoryProvider);
      final next = <String, List<String>>{};
      for (final entry in mine.entries) {
        final ids = entry.value;
        final left = <String>[];
        for (var start = 0; start < ids.length; start += 100) {
          final end = start + 100 > ids.length ? ids.length : start + 100;
          final batch = ids.sublist(start, end);
          socket.ackDelivered(entry.key, batch);
          try {
            await repository.ackDelivered(
              conversationId: entry.key,
              messageIds: batch,
            );
            await _ref.read(chatStoreProvider).patchMessageStatus(
              conversationId: entry.key,
              messageIds: batch,
              status: 'delivered',
            );
          } catch (error) {
            debugPrint('Delivery ACK kept for retry: $error');
            left.addAll(batch);
          }
        }
        if (left.isNotEmpty) next[entry.key] = left;
      }
      pending[me] = next;
      await _write(pending);
      if (next.isEmpty) {
        _attempts = 0;
        return;
      }
      _scheduleRetry();
    } finally {
      _flushing = false;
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

  int _queued(String userId, String conversationId) {
    return _read()[userId]?[conversationId]?.length ?? 0;
  }

  Future<void> _remember(
    String userId,
    String conversationId,
    List<String> ids,
  ) async {
    final pending = _read();
    final mine = pending.putIfAbsent(userId, () => {});
    final current = mine[conversationId] ?? <String>[];
    for (final id in ids) {
      if (id.isEmpty || current.contains(id)) continue;
      current.add(id);
    }
    if (current.length > 500) {
      mine[conversationId] = current.sublist(0, 500);
    } else {
      mine[conversationId] = current;
    }
    await _write(pending);
  }

  Map<String, Map<String, List<String>>> _read() {
    final raw = _ref.read(preferencesServiceProvider).readPendingDeliveryAcks();
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return {};
      final out = <String, Map<String, List<String>>>{};
      for (final user in decoded.entries) {
        final chats = user.value;
        if (chats is! Map) continue;
        final mapped = <String, List<String>>{};
        for (final chat in chats.entries) {
          final ids = chat.value;
          if (ids is! List) continue;
          mapped['${chat.key}'] = [
            for (final id in ids)
              if ('$id'.isNotEmpty) '$id',
          ];
        }
        out['${user.key}'] = mapped;
      }
      return out;
    } catch (_) {
      return {};
    }
  }

  Future<void> _write(Map<String, Map<String, List<String>>> pending) {
    return _ref.read(preferencesServiceProvider).writePendingDeliveryAcks(
      jsonEncode(pending),
    );
  }
}
