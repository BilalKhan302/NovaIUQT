import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/errors/app_failure.dart';
import '../../../../auth_module/features/session/viewmodels/session_controller.dart';
import '../../../shared/models/ws_events.dart';
import '../../../shared/services/chat_socket_service.dart';
import '../../../shared/services/chat_store.dart';
import '../../../shared/models/chat_message_item.dart';
import '../../messages/individual/models/message_models.dart';
import '../apis/chat_repository.dart';
import '../models/conversation_models.dart';

class ConversationListState {
  const ConversationListState({
    required this.items,
    required this.total,
    required this.offset,
    required this.totalUnread,
    this.loadingMore = false,
    this.failure,
  });

  final List<ConversationSummary> items;
  final int total;
  final int offset;
  final int totalUnread;
  final bool loadingMore;
  final AppFailure? failure;

  bool get hasMore => items.length < total;

  ConversationListState copyWith({
    List<ConversationSummary>? items,
    int? total,
    int? offset,
    int? totalUnread,
    bool? loadingMore,
    AppFailure? failure,
    bool clearFailure = false,
  }) {
    return ConversationListState(
      items: items ?? this.items,
      total: total ?? this.total,
      offset: offset ?? this.offset,
      totalUnread: totalUnread ?? this.totalUnread,
      loadingMore: loadingMore ?? this.loadingMore,
      failure: clearFailure ? null : (failure ?? this.failure),
    );
  }
}

final conversationListProvider =
    AsyncNotifierProvider.autoDispose<
      ConversationListController,
      ConversationListState
    >(ConversationListController.new);

class ConversationListController extends AsyncNotifier<ConversationListState> {
  static const _pageSize = 20;

  @override
  Future<ConversationListState> build() async {
    final socket = ref.watch(chatSocketControllerProvider);
    final subscription = socket.events.listen(_onSocket);
    final resumes = socket.resumed.listen((_) {
      unawaited(refresh());
    });
    ref.onDispose(subscription.cancel);
    ref.onDispose(resumes.cancel);
    final cached = await ref.read(chatStoreProvider).conversations();
    if (cached.isNotEmpty) {
      final unread = cached.fold<int>(0, (sum, item) => sum + item.unreadCount);
      if (socket.isConnected) unawaited(refresh());
      return ConversationListState(
        items: cached,
        total: cached.length,
        offset: 0,
        totalUnread: unread,
      );
    }
    return _load();
  }

  Future<ConversationListState> _load() async {
    final page = await ref
        .read(chatRepositoryProvider)
        .listConversations(limit: _pageSize);
    final store = ref.read(chatStoreProvider);
    await store.saveConversations(page.items);
    final stored = await store.conversations();
    final byId = {for (final item in stored) item.conversationId: item};
    final unread = await ref.read(chatRepositoryProvider).unreadCount();
    return ConversationListState(
      items: [
        for (final item in page.items) byId[item.conversationId] ?? item,
      ],
      total: page.total,
      offset: page.offset,
      totalUnread: unread.totalUnread,
    );
  }

  void applyCallPreview(ChatMessageItem item) {
    final current = state.value;
    if (current == null) return;
    final preview = LastMessagePreview(
      messageId: item.id,
      messageType: item.messageType,
      senderId: item.senderId,
      content: item.content,
      createdAt: item.createdAt,
      durationSeconds: item.durationSeconds,
      status: item.status,
    );
    final items = [
      for (final entry in current.items)
        if (entry.conversationId == item.conversationId)
          entry.copyWith(lastMessage: preview)
        else
          entry,
    ];
    items.sort((a, b) {
      final left = a.lastMessage?.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final right = b.lastMessage?.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      return right.compareTo(left);
    });
    state = AsyncData(current.copyWith(items: items));
  }

  Future<void> refresh() async {
    final previous = state.value;
    try {
      final loaded = await _load();
      if (!ref.mounted) return;
      state = AsyncData(loaded);
    } on AppFailure catch (failure) {
      if (!ref.mounted) return;
      if (previous == null) {
        state = AsyncError(failure, StackTrace.current);
      } else {
        state = AsyncData(previous.copyWith(failure: failure));
      }
    }
  }

  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || !current.hasMore || current.loadingMore) return;
    state = AsyncData(current.copyWith(loadingMore: true, clearFailure: true));
    try {
      final page = await ref
          .read(chatRepositoryProvider)
          .listConversations(limit: _pageSize, offset: current.items.length);
      final merged = [...current.items];
      for (final item in page.items) {
        if (merged.every(
          (existing) => existing.conversationId != item.conversationId,
        )) {
          merged.add(item);
        }
      }
      await ref.read(chatStoreProvider).saveConversations(page.items);
      if (!ref.mounted) return;
      state = AsyncData(
        current.copyWith(
          items: merged,
          total: page.total,
          offset: page.offset,
          loadingMore: false,
        ),
      );
    } on AppFailure catch (failure) {
      if (!ref.mounted) return;
      state = AsyncData(current.copyWith(loadingMore: false, failure: failure));
    }
  }

  void _onSocket(ServerWsEvent event) {
    final current = state.value;
    if (current == null) return;
    switch (event) {
      case MessageNewEvent(:final message):
        _upsertMessage(current, message, incoming: true);
      case MessageSentEvent(:final message):
        _upsertMessage(current, message, incoming: false);
      case MessageReadEvent(
        :final conversationId,
        :final unreadCount,
        :final messageIds,
      ):
        final items = [
          for (final item in current.items)
            if (item.conversationId == conversationId)
              item.copyWith(
                unreadCount: unreadCount,
                lastMessage: _readPreview(item.lastMessage, messageIds),
              )
            else
              item,
        ];
        state = AsyncData(
          current.copyWith(
            items: items,
            totalUnread: items.fold<int>(0, (sum, item) => sum + item.unreadCount),
          ),
        );
        final changed = items.where(
          (item) => item.conversationId == conversationId,
        );
        unawaited(
          ref.read(chatStoreProvider).saveConversations(changed.toList()),
        );
      case PresenceUpdateEvent(:final userId, :final online, :final lastSeenAt):
        state = AsyncData(
          current.copyWith(
            items: [
              for (final item in current.items)
                if (item.participant?.userId == userId)
                  item.copyWith(
                    participant: item.participant!.copyWith(
                      online: online,
                      lastSeenAt: lastSeenAt,
                      clearLastSeen: online,
                    ),
                  )
                else
                  item,
            ],
          ),
        );
      case ConnectionReadyEvent():
        unawaited(_reloadQuietly());
      case GroupChangedEvent(:final group):
        if (group != null) {
          unawaited(ref.read(chatStoreProvider).saveGroup(group));
        }
        unawaited(_reloadQuietly());
      default:
        break;
    }
  }

  void _upsertMessage(
    ConversationListState current,
    SentMessage message, {
    required bool incoming,
  }) {
    final preview = LastMessagePreview(
      messageId: message.id,
      content: message.content,
      messageType: message.messageType,
      senderId: message.senderId,
      sender: message.sender,
      createdAt: message.createdAt,
      mediaId: message.mediaId,
      durationSeconds: message.durationSeconds,
      status: message.status,
    );
    final index = current.items.indexWhere(
      (item) => item.conversationId == message.conversationId,
    );
    if (index < 0) {
      unawaited(_reloadQuietly());
      return;
    }
    final existing = current.items[index];
    final unread =
        message.unreadCount ??
        (incoming ? existing.unreadCount + 1 : existing.unreadCount);
    final updated = existing.copyWith(
      lastMessage: preview,
      unreadCount: unread,
    );
    final items = [...current.items]..[index] = updated;
    items.sort((a, b) {
      final left =
          a.lastMessage?.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final right =
          b.lastMessage?.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      return right.compareTo(left);
    });
    state = AsyncData(current.copyWith(items: items));
    unawaited(ref.read(chatStoreProvider).saveConversations([updated]));
  }

  LastMessagePreview? _readPreview(
    LastMessagePreview? preview,
    List<String> messageIds,
  ) {
    if (preview == null || !messageIds.contains(preview.messageId)) return preview;
    final me = ref.read(sessionProvider).value?.profile?.id;
    if (me == null || preview.senderId != me) return preview;
    return preview.copyWith(status: 'read');
  }

  Future<void> _reloadQuietly() async {
    try {
      final loaded = await _load();
      if (!ref.mounted) return;
      state = AsyncData(loaded);
    } catch (_) {}
  }
}
