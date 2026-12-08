import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:iuqt/app/core/errors/app_failure.dart';
import 'package:iuqt/app/modules/auth_module/features/session/viewmodels/session_controller.dart';
import 'package:iuqt/app/modules/chat_module/features/conversations/apis/chat_repository.dart';
import 'package:iuqt/app/modules/chat_module/features/messages/individual/models/message_models.dart';
import 'package:iuqt/app/modules/chat_module/shared/chat_debug_log.dart';
import 'package:iuqt/app/modules/chat_module/shared/chat_limits.dart';
import 'package:iuqt/app/modules/chat_module/shared/models/chat_message_item.dart';
import 'package:iuqt/app/modules/chat_module/shared/models/ws_events.dart';
import 'package:iuqt/app/modules/chat_module/shared/services/chat_socket_service.dart';
import 'package:iuqt/app/modules/chat_module/shared/services/chat_store.dart';
import 'package:iuqt/app/modules/chat_module/shared/media/chat_media_repository.dart';

class ThreadState {
  const ThreadState({
    required this.messages,
    required this.canMessage,
    required this.hasMore,
    this.nextCursor,
    this.peerOnline,
    this.peerUserId,
    this.isGroup = false,
    this.lastSeenAt,
    this.loadingMore = false,
    this.failure,
  });

  final List<ChatMessageItem> messages;
  final bool canMessage;
  final bool hasMore;
  final String? nextCursor;
  final bool? peerOnline;
  final String? peerUserId;
  final bool isGroup;
  final DateTime? lastSeenAt;
  final bool loadingMore;
  final AppFailure? failure;

  ThreadState copyWith({
    List<ChatMessageItem>? messages,
    bool? canMessage,
    bool? hasMore,
    String? nextCursor,
    bool? peerOnline,
    String? peerUserId,
    bool? isGroup,
    DateTime? lastSeenAt,
    bool? loadingMore,
    AppFailure? failure,
    bool clearFailure = false,
    bool clearCursor = false,
  }) {
    return ThreadState(
      messages: messages ?? this.messages,
      canMessage: canMessage ?? this.canMessage,
      hasMore: hasMore ?? this.hasMore,
      nextCursor: clearCursor ? null : (nextCursor ?? this.nextCursor),
      peerOnline: peerOnline ?? this.peerOnline,
      peerUserId: peerUserId ?? this.peerUserId,
      isGroup: isGroup ?? this.isGroup,
      lastSeenAt: lastSeenAt ?? this.lastSeenAt,
      loadingMore: loadingMore ?? this.loadingMore,
      failure: clearFailure ? null : (failure ?? this.failure),
    );
  }
}

final threadProvider = AsyncNotifierProvider.autoDispose
    .family<ThreadController, ThreadState, String>(ThreadController.new);

class ThreadController extends AsyncNotifier<ThreadState> {
  ThreadController(this.conversationId);

  final String conversationId;
  CancelToken? _cancel;

  @override
  Future<ThreadState> build() async {
    _cancel = CancelToken();
    ref.onDispose(() => _cancel?.cancel());
    final socket = ref.watch(chatSocketControllerProvider);
    final subscription = socket.events.listen(_onSocket);
    ref.onDispose(subscription.cancel);

    final store = ref.read(chatStoreProvider);
    final cached = await store.latestMessages(
      conversationId,
      ChatLimits.messagePage,
    );
    final pending = await store.outbox(conversationId);
    final savedCursor = await store.readCursor(conversationId);
    final savedConversation = await store.conversation(conversationId);
    final localCount = cached.length;
    final olderExists =
        localCount == ChatLimits.messagePage &&
        (await store.messagesOlderThan(
          conversationId,
          cached.first.createdAt ?? DateTime.now(),
          1,
        )).isNotEmpty;

    if (cached.isNotEmpty || pending.isNotEmpty) {
      chatDebug(
        'SHOW local db conversation=$conversationId '
        'messages=${cached.length} pending=${pending.length} '
        'types=${chatTypeSummary(cached.map((item) => item.messageType))}',
      );
      final initial = _compose(
        history: cached,
        pending: pending,
        canMessage: savedConversation?.canMessage ?? true,
        hasMore: olderExists || (savedCursor?.hasMore ?? false),
        nextCursor: savedCursor?.nextCursor,
        isGroup: savedConversation?.isGroup ?? false,
        peerUserId: savedConversation?.participant?.userId,
        peerOnline: savedConversation?.participant?.online,
        lastSeenAt: savedConversation?.participant?.lastSeenAt,
      );
      unawaited(_syncLatest());
      return initial;
    }

    chatDebug(
      'SHOW server conversation=$conversationId local db empty, fetching history',
    );
    final page = await _fetchPage();
    return _stateFromPage(page, pending: pending);
  }

  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || !current.hasMore || current.loadingMore) return;
    state = AsyncData(current.copyWith(loadingMore: true, clearFailure: true));
    try {
      final store = ref.read(chatStoreProvider);
      final oldestItem = _oldestServerMessage(current.messages);
      if (oldestItem?.createdAt != null) {
        final older = await store.messagesOlderThan(
          conversationId,
          oldestItem!.createdAt!,
          ChatLimits.messagePage,
          messageId: oldestItem.id,
        );
        if (older.isNotEmpty) {
          chatDebug(
            'LOAD MORE local db conversation=$conversationId '
            'count=${older.length} '
            'types=${chatTypeSummary(older.map((item) => item.messageType))}',
          );
          final cursor = await store.readCursor(conversationId);
          final merged = _sorted([
            ...current.messages,
            for (final item in older) ChatMessageItem.fromHistory(item),
          ]);
          final stillLocal = older.length == ChatLimits.messagePage;
          if (!ref.mounted) return;
          state = AsyncData(
            current.copyWith(
              messages: merged,
              loadingMore: false,
              hasMore: stillLocal || (cursor?.hasMore ?? current.hasMore),
              nextCursor: cursor?.nextCursor ?? current.nextCursor,
            ),
          );
          return;
        }
      }
      final cursor = current.nextCursor;
      if (cursor == null || cursor.isEmpty) {
        if (!ref.mounted) return;
        state = AsyncData(
          current.copyWith(loadingMore: false, hasMore: false, clearCursor: true),
        );
        return;
      }
      chatDebug(
        'LOAD MORE server conversation=$conversationId cursor=$cursor',
      );
      final page = await _fetchPage(cursor: cursor);
      chatDebug(
        'LOAD MORE server conversation=$conversationId '
        'count=${page.items.length} '
        'types=${chatTypeSummary(page.items.map((item) => item.messageType))}',
      );
      await _persistPage(page, replaceCursor: true);
      if (!ref.mounted) return;
      state = AsyncData(
        current.copyWith(
          messages: _sorted([
            ...current.messages,
            for (final item in page.items) ChatMessageItem.fromHistory(item),
          ]),
          hasMore: page.hasMore,
          nextCursor: page.nextCursor,
          clearCursor: page.nextCursor == null,
          loadingMore: false,
          canMessage: page.canMessage,
          peerOnline: page.online ?? current.peerOnline,
          lastSeenAt: page.lastSeenAt ?? current.lastSeenAt,
        ),
      );
    } on AppFailure catch (failure) {
      if (!ref.mounted) return;
      state = AsyncData(current.copyWith(loadingMore: false, failure: failure));
    }
  }

  Future<void> rememberCall(ChatMessageItem item) async {
    if (item.conversationId != conversationId || item.id.isEmpty) return;
    await ref.read(chatStoreProvider).saveMessages([item.toHistory()]);
    final current = state.value;
    if (!ref.mounted || current == null) return;
    if (current.messages.any((message) => message.id == item.id)) return;
    state = AsyncData(
      current.copyWith(messages: _sorted([...current.messages, item])),
    );
  }

  Future<AppFailure?> sendText(String content) async {
    final me = ref.read(sessionProvider).value?.profile?.id ?? '';
    final local = ChatMessageItem(
      id: 'local-${DateTime.now().microsecondsSinceEpoch}',
      conversationId: conversationId,
      senderId: me,
      messageType: 'text',
      status: 'sending',
      content: content,
      createdAt: DateTime.now().toUtc(),
    );
    await _addLocal(local);
    final socket = ref.read(chatSocketControllerProvider);
    if (socket.isConnected) {
      socket.sendText(conversationId, content);
      return null;
    }
    try {
      final sent = await ref
          .read(chatRepositoryProvider)
          .sendText(conversationId: conversationId, content: content);
      await _acceptServer(local.id, ChatMessageItem.fromSent(sent));
      return null;
    } on AppFailure catch (failure) {
      await _markLocal(local.id, status: 'failed');
      return failure;
    }
  }

  Future<AppFailure?> sendAttachment({
    required String filePath,
    required String filename,
    required String type,
    int? durationSeconds,
  }) async {
    final me = ref.read(sessionProvider).value?.profile?.id ?? '';
    final local = ChatMessageItem(
      id: 'local-${DateTime.now().microsecondsSinceEpoch}',
      conversationId: conversationId,
      senderId: me,
      messageType: type,
      status: 'uploading',
      content: filename,
      createdAt: DateTime.now().toUtc(),
      localPath: filePath,
      uploadProgress: 0,
      durationSeconds: durationSeconds,
    );
    await _addLocal(local);
    try {
      final uploaded = await ref
          .read(chatMediaRepositoryProvider)
          .upload(
            filePath,
            filename,
            onProgress: (sent, total) {
              final progress = total <= 0 ? 0 : ((sent / total) * 100).round();
              _patchLocal(local.id, uploadProgress: progress.clamp(0, 100));
            },
          );
      await _patchLocal(
        local.id,
        status: 'sending',
        mediaId: uploaded.mediaId,
        url: uploaded.url,
        uploadProgress: 100,
      );
      final socket = ref.read(chatSocketControllerProvider);
      if (socket.isConnected) {
        switch (type) {
          case 'image':
            socket.sendImage(conversationId, uploaded.mediaId);
          case 'video':
            socket.sendVideo(conversationId, uploaded.mediaId);
          default:
            socket.sendAudio(conversationId, uploaded.mediaId, durationSeconds);
        }
        return null;
      }
      final sent = await ref
          .read(chatRepositoryProvider)
          .sendMedia(
            conversationId: conversationId,
            mediaId: uploaded.mediaId,
            type: type,
            durationSeconds: durationSeconds,
          );
      await _acceptServer(local.id, ChatMessageItem.fromSent(sent));
      return null;
    } on AppFailure catch (failure) {
      await _markLocal(local.id, status: 'failed');
      return failure;
    }
  }

  Future<void> _syncLatest() async {
    try {
      chatDebug('REFRESH server conversation=$conversationId latest page');
      final page = await _fetchPage();
      chatDebug(
        'REFRESH server conversation=$conversationId '
        'count=${page.items.length} '
        'types=${chatTypeSummary(page.items.map((item) => item.messageType))}',
      );
      await _persistPage(page, replaceCursor: false);
      final current = state.value;
      if (!ref.mounted || current == null) return;
      final saved = await ref.read(chatStoreProvider).readCursor(conversationId);
      state = AsyncData(
        current.copyWith(
          messages: _sorted([
            ...current.messages.where((item) => item.isLocal),
            ...current.messages.where((item) => !item.isLocal),
            for (final item in page.items) ChatMessageItem.fromHistory(item),
          ]),
          canMessage: page.canMessage,
          peerOnline: page.online ?? current.peerOnline,
          lastSeenAt: page.lastSeenAt ?? current.lastSeenAt,
          hasMore: current.hasMore || page.hasMore,
          nextCursor: saved?.nextCursor ?? page.nextCursor,
        ),
      );
      await _markRead(state.value?.messages ?? const []);
    } on AppFailure catch (failure) {
      final current = state.value;
      if (!ref.mounted || current == null) return;
      state = AsyncData(current.copyWith(failure: failure));
    }
  }

  Future<MessageHistoryPage> _fetchPage({String? cursor}) {
    return ref
        .read(chatRepositoryProvider)
        .history(
          conversationId: conversationId,
          limit: ChatLimits.messagePage,
          cursor: cursor,
          cancelToken: _cancel,
        );
  }

  Future<void> _persistPage(
    MessageHistoryPage page, {
    required bool replaceCursor,
  }) async {
    final store = ref.read(chatStoreProvider);
    await store.saveMessages(page.items);
    final existing = await store.readCursor(conversationId);
    if (replaceCursor || existing == null) {
      await store.saveCursor(
        conversationId,
        nextCursor: page.nextCursor,
        hasMore: page.hasMore,
      );
    }
  }

  ThreadState _stateFromPage(
    MessageHistoryPage page, {
    required List<ChatMessageItem> pending,
  }) {
    final messages = _sorted([
      for (final item in page.items) ChatMessageItem.fromHistory(item),
      ...pending,
    ]);
    chatDebug(
      'SHOW server conversation=$conversationId '
      'count=${page.items.length} '
      'types=${chatTypeSummary(page.items.map((item) => item.messageType))}',
    );
    unawaited(_persistPage(page, replaceCursor: false));
    unawaited(_markRead(messages));
    return ThreadState(
      messages: messages,
      canMessage: page.canMessage,
      hasMore: page.hasMore,
      nextCursor: page.nextCursor,
      peerOnline: page.online,
      lastSeenAt: page.lastSeenAt,
    );
  }

  ThreadState _compose({
    required List<HistoryMessage> history,
    required List<ChatMessageItem> pending,
    required bool canMessage,
    required bool hasMore,
    required String? nextCursor,
    required bool isGroup,
    required String? peerUserId,
    required bool? peerOnline,
    required DateTime? lastSeenAt,
  }) {
    return ThreadState(
      messages: _sorted([
        for (final item in history) ChatMessageItem.fromHistory(item),
        ...pending,
      ]),
      canMessage: canMessage,
      hasMore: hasMore,
      nextCursor: nextCursor,
      isGroup: isGroup,
      peerUserId: peerUserId,
      peerOnline: peerOnline,
      lastSeenAt: lastSeenAt,
    );
  }

  void _onSocket(ServerWsEvent event) {
    switch (event) {
      case MessageSentEvent(:final message)
          when message.conversationId == conversationId:
      case MessageNewEvent(:final message)
          when message.conversationId == conversationId:
        unawaited(_acceptMatching(ChatMessageItem.fromSent(message)));
        if (event is MessageNewEvent) {
          final me = ref.read(sessionProvider).value?.profile?.id;
          if (message.senderId != me) {
            unawaited(_markRead([ChatMessageItem.fromSent(message)]));
          }
        }
      case MessageDeliveredEvent(:final messageId, :final conversationId)
          when conversationId == this.conversationId:
        unawaited(_updateStatus(messageId, 'delivered'));
      case MessageReadEvent(:final messageIds, :final conversationId)
          when conversationId == this.conversationId:
        unawaited(_markIdsRead(messageIds));
      case PresenceUpdateEvent(:final userId, :final online, :final lastSeenAt):
        final current = state.value;
        if (current == null || current.isGroup) return;
        if (current.peerUserId != null && current.peerUserId != userId) return;
        state = AsyncData(
          current.copyWith(peerOnline: online, lastSeenAt: lastSeenAt),
        );
      case WsErrorEvent(:final message):
        unawaited(_failLatestLocal(message));
      default:
        break;
    }
  }

  Future<void> _addLocal(ChatMessageItem item) async {
    await ref.read(chatStoreProvider).saveOutbox(item);
    final current = state.value;
    if (current == null) return;
    state = AsyncData(
      current.copyWith(
        messages: _sorted([...current.messages, item]),
        clearFailure: true,
      ),
    );
  }

  Future<void> _patchLocal(
    String id, {
    String? status,
    String? mediaId,
    String? url,
    int? uploadProgress,
  }) async {
    final current = state.value;
    if (current == null) return;
    ChatMessageItem? updated;
    final messages = [
      for (final item in current.messages)
        if (item.id == id)
          updated = item.copyWith(
            status: status,
            mediaId: mediaId,
            url: url,
            uploadProgress: uploadProgress,
          )
        else
          item,
    ];
    state = AsyncData(current.copyWith(messages: messages));
    if (updated != null) {
      await ref.read(chatStoreProvider).saveOutbox(updated);
    }
  }

  Future<void> _markLocal(String id, {required String status}) {
    return _patchLocal(id, status: status);
  }

  Future<void> _acceptServer(String localId, ChatMessageItem message) async {
    final current = state.value;
    String? localPath;
    for (final item in current?.messages ?? const <ChatMessageItem>[]) {
      if (item.id == localId) {
        localPath = item.localPath;
        break;
      }
    }
    final persisted = localPath == null
        ? message
        : message.copyWith(localPath: localPath);
    await ref.read(chatStoreProvider).removeOutbox(localId);
    await ref.read(chatStoreProvider).saveMessages([persisted.toHistory()]);
    if (current == null) return;
    final kept = current.messages.where((item) => item.id != localId);
    state = AsyncData(
      current.copyWith(messages: _sorted([...kept, persisted]), clearFailure: true),
    );
  }

  Future<void> _acceptMatching(ChatMessageItem message) async {
    final current = state.value;
    final localPath = _matchingLocalPath(current?.messages ?? const [], message);
    final persisted = localPath == null
        ? message
        : message.copyWith(localPath: localPath);
    await ref.read(chatStoreProvider).saveMessages([persisted.toHistory()]);
    if (current == null) return;
    final store = ref.read(chatStoreProvider);
    final removed = <String>[];
    final kept = <ChatMessageItem>[];
    var replaced = false;
    for (final item in current.messages) {
      final sameMedia =
          item.isLocal &&
          item.mediaId != null &&
          item.mediaId == message.mediaId;
      final sameText =
          item.isLocal &&
          item.messageType == 'text' &&
          message.messageType == 'text' &&
          item.content == message.content &&
          item.senderId == message.senderId;
      if (!replaced && (sameMedia || sameText)) {
        replaced = true;
        removed.add(item.id);
        continue;
      }
      if (item.id == message.id) continue;
      kept.add(item);
    }
    for (final id in removed) {
      await store.removeOutbox(id);
    }
    state = AsyncData(
      current.copyWith(messages: _sorted([...kept, persisted]), clearFailure: true),
    );
  }

  Future<void> _updateStatus(String messageId, String status) async {
    final current = state.value;
    if (current == null) return;
    ChatMessageItem? updated;
    state = AsyncData(
      current.copyWith(
        messages: [
          for (final item in current.messages)
            if (item.id == messageId)
              updated = item.copyWith(status: status)
            else
              item,
        ],
      ),
    );
    if (updated != null && !updated.isLocal) {
      await ref.read(chatStoreProvider).saveMessages([updated.toHistory()]);
    }
  }

  Future<void> _markIdsRead(List<String> messageIds) async {
    final current = state.value;
    if (current == null) return;
    final ids = messageIds.toSet();
    final changed = <HistoryMessage>[];
    final messages = [
      for (final item in current.messages)
        if (ids.contains(item.id))
          item.copyWith(status: 'read')
        else
          item,
    ];
    for (final item in messages) {
      if (ids.contains(item.id) && !item.isLocal) changed.add(item.toHistory());
    }
    state = AsyncData(current.copyWith(messages: messages));
    await ref.read(chatStoreProvider).saveMessages(changed);
  }

  Future<void> _failLatestLocal(String? message) async {
    final current = state.value;
    if (current == null) return;
    final index = current.messages.lastIndexWhere(
      (item) => item.isLocal && item.status != 'failed',
    );
    if (index >= 0) {
      await _markLocal(current.messages[index].id, status: 'failed');
    }
    final latest = state.value;
    if (latest == null || !ref.mounted) return;
    state = AsyncData(
      latest.copyWith(
        failure: AppFailure(code: FailureCode.validation, serverMessage: message),
      ),
    );
  }

  Future<void> _markRead(List<ChatMessageItem> messages) async {
    final me = ref.read(sessionProvider).value?.profile?.id;
    final ids = [
      for (final message in messages)
        if (!message.isLocal &&
            message.senderId != me &&
            message.status != 'read' &&
            message.id.isNotEmpty)
          message.id,
    ];
    if (ids.isEmpty) return;
    final limited = ids.length > 100 ? ids.sublist(0, 100) : ids;
    final socket = ref.read(chatSocketControllerProvider);
    if (socket.isConnected) {
      socket.markRead(conversationId, limited);
      return;
    }
    try {
      await ref
          .read(chatRepositoryProvider)
          .markRead(conversationId: conversationId, messageIds: limited);
    } catch (_) {}
  }

  List<ChatMessageItem> _sorted(List<ChatMessageItem> messages) {
    final byId = <String, ChatMessageItem>{};
    for (final message in messages) {
      if (message.id.isEmpty) continue;
      final existing = byId[message.id];
      if (existing == null) {
        byId[message.id] = message;
        continue;
      }
      byId[message.id] = existing.copyWith(
        status: mergeMessageStatus(existing.status, message.status),
        localPath: message.localPath ?? existing.localPath,
        url: message.url ?? existing.url,
        mediaId: message.mediaId ?? existing.mediaId,
      );
    }
    final items = byId.values.toList()
      ..sort((a, b) {
        final left = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final right = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final byTime = left.compareTo(right);
        if (byTime != 0) return byTime;
        return a.id.compareTo(b.id);
      });
    return items;
  }
}

ChatMessageItem? _oldestServerMessage(List<ChatMessageItem> messages) {
  ChatMessageItem? oldest;
  for (final item in messages) {
    if (item.isLocal || item.createdAt == null) continue;
    if (oldest == null) {
      oldest = item;
      continue;
    }
    final earlier = item.createdAt!.isBefore(oldest.createdAt!);
    final sameTime =
        item.createdAt == oldest.createdAt && item.id.compareTo(oldest.id) < 0;
    if (earlier || sameTime) oldest = item;
  }
  return oldest;
}

String? _matchingLocalPath(List<ChatMessageItem> messages, ChatMessageItem incoming) {
  for (final item in messages) {
    final sameMedia =
        item.isLocal && item.mediaId != null && item.mediaId == incoming.mediaId;
    final sameText =
        item.isLocal &&
        item.messageType == 'text' &&
        incoming.messageType == 'text' &&
        item.content == incoming.content &&
        item.senderId == incoming.senderId;
    if (sameMedia || sameText) return item.localPath;
  }
  return null;
}
