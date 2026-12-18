import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:iuqt/app/core/errors/app_failure.dart';
import 'package:iuqt/app/core/utils/json_parse.dart';
import 'package:iuqt/app/modules/chat_module/features/auth/session/viewmodels/session_controller.dart';
import 'package:iuqt/app/modules/chat_module/features/contacts/apis/contact_repositories.dart';
import 'package:iuqt/app/modules/chat_module/features/conversations/apis/chat_repository.dart';
import 'package:iuqt/app/modules/chat_module/features/conversations/models/conversation_models.dart';
import 'package:iuqt/app/modules/chat_module/features/conversations/viewmodels/conversation_list_controller.dart';
import 'package:iuqt/app/modules/chat_module/features/messages/individual/models/chat_feature_models.dart';
import 'package:iuqt/app/modules/chat_module/features/messages/individual/models/message_models.dart';
import 'package:iuqt/app/modules/chat_module/features/messages/group/group_event.dart';
import 'package:iuqt/app/modules/chat_module/features/messages/group/models/group_models.dart';
import 'package:iuqt/app/modules/chat_module/features/messages/group/viewmodels/group_controller.dart';
import 'package:iuqt/app/modules/chat_module/shared/chat_debug_log.dart';
import 'package:iuqt/app/modules/chat_module/shared/chat_limits.dart';
import 'package:iuqt/app/modules/chat_module/shared/models/chat_message_item.dart';
import 'package:iuqt/app/modules/chat_module/shared/models/ws_events.dart';
import 'package:iuqt/app/modules/chat_module/shared/services/chat_socket_service.dart';
import 'package:iuqt/app/modules/chat_module/shared/services/chat_live_events.dart';
import 'package:iuqt/app/modules/chat_module/shared/services/chat_store.dart';
import 'package:iuqt/app/modules/chat_module/shared/services/chat_sync.dart';
import 'package:iuqt/app/modules/chat_module/shared/services/delivery_receipts.dart';
import 'package:iuqt/app/modules/chat_module/shared/services/receipt_reconcile.dart';
import 'package:iuqt/app/modules/chat_module/shared/media/chat_media_repository.dart';

bool privateCanMessage({
  required String relation,
  required bool? serverAllowed,
  required bool current,
}) {
  return switch (relation) {
    'friends' => serverAllowed ?? true,
    'blocked' ||
    'blocked_by' ||
    'none' ||
    'request_sent' ||
    'request_received' => false,
    _ => serverAllowed ?? current,
  };
}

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
    this.closed = false,
    this.pins = const [],
    this.highlightId,
    this.hasMoreAfter = false,
    this.afterCursor,
    this.peerRelation = '',
    this.peerRequestId,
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
  final bool closed;
  final List<PinnedMessage> pins;
  final String? highlightId;
  final bool hasMoreAfter;
  final String? afterCursor;

  /// friends, none, blocked (I blocked them), blocked_by (they blocked me).
  final String peerRelation;
  final String? peerRequestId;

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
    bool? closed,
    bool clearFailure = false,
    bool clearCursor = false,
    List<PinnedMessage>? pins,
    String? highlightId,
    bool? hasMoreAfter,
    String? afterCursor,
    bool clearHighlight = false,
    String? peerRelation,
    String? peerRequestId,
    bool clearRequest = false,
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
      closed: closed ?? this.closed,
      pins: pins ?? this.pins,
      highlightId: clearHighlight ? null : (highlightId ?? this.highlightId),
      hasMoreAfter: hasMoreAfter ?? this.hasMoreAfter,
      afterCursor: afterCursor ?? this.afterCursor,
      peerRelation: peerRelation ?? this.peerRelation,
      peerRequestId: clearRequest ? null : (peerRequestId ?? this.peerRequestId),
    );
  }
}

final threadProvider = AsyncNotifierProvider.autoDispose
    .family<ThreadController, ThreadState, String>(ThreadController.new);

class ThreadController extends AsyncNotifier<ThreadState> {
  ThreadController(this.conversationId);

  final String conversationId;
  CancelToken? _cancel;
  var _syncing = false;
  var _paging = 0;

  @override
  Future<ThreadState> build() async {
    ref.keepAlive();
    _cancel = CancelToken();
    ref.onDispose(() => _cancel?.cancel());
    final socket = ref.watch(chatSocketControllerProvider);
    final subscription = socket.events.listen(_onSocket);
    final resumes = socket.resumed.listen((_) {
      unawaited(_syncLatest());
    });
    final background = socket.backgrounded.listen((_) {
      unawaited(_syncLatest());
    });
    ref.onDispose(subscription.cancel);
    ref.onDispose(resumes.cancel);
    ref.onDispose(background.cancel);
    ref.listen(conversationListProvider, (previous, next) {
      final current = state.value;
      if (current == null || current.isGroup) return;
      final items = next.value?.items;
      if (items == null) return;
      for (final item in items) {
        if (item.conversationId != conversationId) continue;
        final allow = privateCanMessage(
          relation: current.peerRelation,
          serverAllowed: item.canMessage,
          current: current.canMessage,
        );
        if (item.canMessage && !allow) {
          unawaited(_loadRelation(current.peerUserId));
        }
        if (allow == current.canMessage) return;
        state = AsyncData(current.copyWith(canMessage: allow));
        if (!allow) unawaited(_loadRelation(current.peerUserId));
        return;
      }
    });
    ref.listen(sessionProvider, (previous, next) {
      final before = previous?.value?.profile?.id;
      final after = next.value?.profile?.id;
      if (before != null && before != after) ref.invalidateSelf();
    });

    final store = ref.read(chatStoreProvider);
    await store.ready;
    final cached = await store.latestMessages(
      conversationId,
      ChatLimits.messagePage,
    );
    final pending = await store.outbox(conversationId);
    final savedCursor = await store.readCursor(conversationId);
    final savedConversation = await store.conversation(conversationId);
    final olderExists =
        cached.isNotEmpty &&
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
        pins: savedConversation?.serverPins ?? const [],
      );
      unawaited(_syncLatest());
      unawaited(_refreshPins());
      unawaited(_markRead(initial.messages));
      unawaited(_loadRelation(initial.peerUserId));
      return initial;
    }

    chatDebug(
      'SHOW server conversation=$conversationId local db empty, fetching history',
    );
    final page = await _fetchPage();
    await _persistPage(page, replaceCursor: true);
    if (!ref.mounted) {
      return _stateFromPage(page, pending: pending);
    }
    final opened = await ref.read(chatStoreProvider).conversation(conversationId);
    final window = await _window(
      pending: pending,
      canMessage: page.canMessage,
      pageHasMore: _historyContinues(page, opened?.localClearedAt),
      nextCursor: page.nextCursor,
      isGroup: savedConversation?.isGroup ?? false,
      peerUserId: savedConversation?.participant?.userId,
      peerOnline: page.online,
      lastSeenAt: page.lastSeenAt ?? savedConversation?.participant?.lastSeenAt,
    );
    unawaited(_markRead(window.messages));
    unawaited(_loadRelation(window.peerUserId));
    return window;
  }

  Future<void> showLatest() async {
    final current = state.value;
    if (current == null) return;
    final serverCount = current.messages.where((item) => !item.isLocal).length;
    if (serverCount <= ChatLimits.messagePage) return;
    final window = await _window(
      pending: [for (final item in current.messages) if (item.isLocal) item],
      canMessage: current.canMessage,
      pageHasMore: current.hasMore,
      nextCursor: current.nextCursor,
      isGroup: current.isGroup,
      peerUserId: current.peerUserId,
      peerOnline: current.peerOnline,
      lastSeenAt: current.lastSeenAt,
      peerRelation: current.peerRelation,
      peerRequestId: current.peerRequestId,
    );
    if (!ref.mounted) return;
    final latest = state.value;
    if (latest == null || latest.loadingMore) return;
    if (latest.messages.length > current.messages.length) return;
    state = AsyncData(window);
  }

  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || !current.hasMore || current.loadingMore) return;
    final paging = ++_paging;
    state = AsyncData(current.copyWith(loadingMore: true, clearFailure: true));
    final started = DateTime.now();
    try {
      await _paintLoader();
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
          final known = current.messages.map((item) => item.id).toSet();
          final fresh = [
            for (final item in older)
              if (!known.contains(item.messageId)) item,
          ];
          if (fresh.isNotEmpty) {
            chatDebug(
              'LOAD MORE local db conversation=$conversationId '
              'count=${fresh.length} '
              'types=${chatTypeSummary(fresh.map((item) => item.messageType))}',
            );
            final cursor = await store.readCursor(conversationId);
            final merged = _sorted([
              ...current.messages,
              for (final item in fresh) ChatMessageItem.fromHistory(item),
            ]);
            final stillLocal = fresh.length == ChatLimits.messagePage;
            if (!ref.mounted || paging != _paging) return;
            await _keepLoaderVisible(started);
            if (!ref.mounted || paging != _paging) return;
            state = AsyncData(
              current.copyWith(
                messages: merged,
                loadingMore: false,
                hasMore: stillLocal || (cursor?.hasMore ?? false),
                nextCursor: cursor?.nextCursor ?? current.nextCursor,
              ),
            );
            return;
          }
        }
      }
      final cursor = oldestItem?.cursor ?? current.nextCursor;
      if (cursor == null || cursor.isEmpty) {
        if (!ref.mounted || paging != _paging) return;
        await _keepLoaderVisible(started);
        if (!ref.mounted || paging != _paging) return;
        state = AsyncData(
          current.copyWith(loadingMore: false, hasMore: false, clearCursor: true),
        );
        return;
      }
      chatDebug(
        'LOAD MORE server conversation=$conversationId cursor=$cursor direction=before',
      );
      final page = await _fetchPage(cursor: cursor, direction: 'before');
      final gate = await ref.read(chatStoreProvider).conversation(conversationId);
      final cutoff = gate?.localClearedAt;
      final hidden = gate?.localHiddenMessageIds.toSet() ?? const <String>{};
      chatDebug(
        'LOAD MORE server conversation=$conversationId '
        'count=${page.items.length} '
        'types=${chatTypeSummary(page.items.map((item) => item.messageType))}',
      );
      await _persistPage(page, replaceCursor: true);
      if (!ref.mounted) return;
      final oldest = _oldestServerMessage(current.messages);
      final known = current.messages.map((item) => item.id).toSet();
      final fresh = _nextOlder(
        [
          for (final item in page.items)
            if (!known.contains(item.messageId) &&
                _visibleOnPhone(item, cutoff, hidden))
              item,
        ],
        oldest?.createdAt,
        oldest?.id,
      );
      final saved = await ref.read(chatStoreProvider).readCursor(conversationId);
      final moreLocal = fresh.isNotEmpty &&
          await _hasOlder(
            fresh.first.createdAt,
            fresh.first.messageId,
          );
      if (paging != _paging) return;
      await _keepLoaderVisible(started);
      if (!ref.mounted || paging != _paging) return;
      state = AsyncData(
        current.copyWith(
          messages: _sorted([
            ...current.messages,
            for (final item in fresh) ChatMessageItem.fromHistory(item),
          ]),
          hasMore: moreLocal || _historyContinues(page, cutoff),
          nextCursor: page.nextCursor ?? saved?.nextCursor,
          clearCursor: (page.nextCursor == null && saved?.nextCursor == null) ||
              (fresh.isEmpty && !_historyContinues(page, cutoff)),
          loadingMore: false,
          canMessage: page.canMessage,
          peerOnline: page.online ?? current.peerOnline,
          lastSeenAt: page.lastSeenAt ?? current.lastSeenAt,
        ),
      );
    } on AppFailure catch (failure) {
      if (!ref.mounted) return;
      await _keepLoaderVisible(started);
      if (!ref.mounted) return;
      state = AsyncData(current.copyWith(loadingMore: false, failure: failure));
    } catch (_) {
      if (!ref.mounted) return;
      await _keepLoaderVisible(started);
      if (!ref.mounted) return;
      state = AsyncData(current.copyWith(loadingMore: false));
    }
  }

  Future<void> _paintLoader() {
    return SchedulerBinding.instance.endOfFrame;
  }

  Future<void> _keepLoaderVisible(DateTime started) async {
    const minimum = Duration(milliseconds: 450);
    final left = minimum - DateTime.now().difference(started);
    if (left > Duration.zero) await Future<void>.delayed(left);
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

  Future<AppFailure?> deleteForMe(String messageId) async {
    if (_serverMessageId(messageId) == null) {
      await hideForMe(messageId);
      return null;
    }
    try {
      await ref.read(chatRepositoryProvider).deleteMessages(
        conversationId: conversationId,
        messageIds: [messageId],
        forEveryone: false,
      );
    } on AppFailure catch (failure) {
      return failure;
    }
    await hideForMe(messageId);
    return null;
  }

  Future<AppFailure?> deleteForEveryone(String messageId) async {
    final serverId = _serverMessageId(messageId);
    if (serverId == null) {
      await hideForMe(messageId);
      return null;
    }
    try {
      await ref.read(chatRepositoryProvider).deleteMessages(
        conversationId: conversationId,
        messageIds: [serverId],
        forEveryone: true,
      );
    } on AppFailure catch (failure) {
      return failure;
    }
    await ref.read(chatStoreProvider).tombstoneMessages(conversationId, [serverId]);
    _applyDeleted([serverId], forEveryone: true);
    final summary = await ref.read(chatStoreProvider).conversation(conversationId);
    if (summary != null && ref.mounted) {
      ref.read(conversationListProvider.notifier).replaceSummary(summary);
    }
    return null;
  }

  Future<AppFailure?> editMessage(String messageId, String content) async {
    final current = state.value;
    ChatMessageItem? previous;
    for (final item in current?.messages ?? const <ChatMessageItem>[]) {
      if (item.id == messageId) previous = item;
    }
    final mine = ref.read(sessionProvider).value?.profile?.id;
    if (previous == null || !canEditMessage(previous, mine)) {
      return const AppFailure(code: FailureCode.validation);
    }
    final optimistic = previous.copyWith(
      content: content,
      edited: true,
      editedAt: DateTime.now().toUtc(),
    );
    _replaceMessage(optimistic);
    await ref.read(chatStoreProvider).saveMessages([optimistic.toHistory()]);
    try {
      final sent = await ref.read(chatRepositoryProvider).editMessage(
        conversationId: conversationId,
        messageId: messageId,
        content: content,
      );
      final confirmed = _carryLocal(ChatMessageItem.fromSent(sent), previous);
      _replaceMessage(confirmed);
      await ref.read(chatStoreProvider).saveMessages([confirmed.toHistory()]);
      ref.read(conversationListProvider.notifier).adoptHistory([confirmed.toHistory()]);
      return null;
    } on AppFailure catch (failure) {
      _replaceMessage(previous);
      await ref.read(chatStoreProvider).saveMessages([previous.toHistory()]);
      return failure;
    }
  }

  Future<AppFailure?> clearForMe() async {
    try {
      String? cursor;
      var pages = 0;
      while (pages < 40) {
        final page = await _fetchPage(
          cursor: cursor,
          direction: cursor == null ? 'latest' : 'before',
        );
        final ids = [
          for (final item in page.items)
            if (item.messageId.isNotEmpty) item.messageId,
        ];
        for (var start = 0; start < ids.length; start += 100) {
          final end = start + 100 > ids.length ? ids.length : start + 100;
          await ref.read(chatRepositoryProvider).deleteMessages(
            conversationId: conversationId,
            messageIds: ids.sublist(start, end),
            forEveryone: false,
          );
        }
        pages += 1;
        final next = page.nextCursor;
        if (!page.hasMore || next == null || next.isEmpty || next == cursor) break;
        cursor = next;
      }
    } on AppFailure catch (failure) {
      return failure;
    }
    await ref.read(chatStoreProvider).clearHistory(conversationId);
    final current = state.value;
    if (ref.mounted && current != null) {
      state = AsyncData(
        current.copyWith(messages: const [], hasMore: false, clearCursor: true),
      );
    }
    final summary = await ref.read(chatStoreProvider).conversation(conversationId);
    if (summary != null && ref.mounted) {
      ref.read(conversationListProvider.notifier).replaceSummary(summary);
    }
    return null;
  }

  Future<void> hideForMe(String messageId) async {
    final store = ref.read(chatStoreProvider);
    await store.hideMessage(conversationId, messageId);
    final current = state.value;
    if (!ref.mounted || current == null) return;
    state = AsyncData(
      current.copyWith(
        messages: [
          for (final item in current.messages)
            if (item.id != messageId) item,
        ],
      ),
    );
    final summary = await store.conversation(conversationId);
    if (summary != null && ref.mounted) {
      ref.read(conversationListProvider.notifier).replaceSummary(summary);
    }
  }

  Future<AppFailure?> pinFor(String messageId, String duration) async {
    final current = state.value;
    if (current == null) return null;
    final active = [for (final pin in current.pins) if (pin.active) pin];
    if (active.length >= 3 && active.every((pin) => pin.messageId != messageId)) {
      return const AppFailure(
        code: FailureCode.validation,
        serverMessage: 'pin_limit',
      );
    }
    final kept = current.messages.where((item) => item.id == messageId);
    final source = kept.isEmpty ? null : kept.first;
    final now = DateTime.now().toUtc();
    final extra = switch (duration) {
      '7d' => const Duration(days: 7),
      '30d' => const Duration(days: 30),
      _ => const Duration(hours: 24),
    };
    final optimistic = [
      PinnedMessage(
        messageId: messageId,
        pinnedAt: now,
        expiresAt: now.add(extra),
        messageType: source?.messageType ?? 'text',
        content: source?.content ?? '',
        deleted: source?.deleted ?? false,
      ),
      for (final pin in active)
        if (pin.messageId != messageId) pin,
    ];
    state = AsyncData(current.copyWith(pins: optimistic));
    unawaited(
      ref.read(chatStoreProvider).saveServerPins(conversationId, optimistic),
    );
    try {
      final change = await ref.read(chatRepositoryProvider).pinMessage(
        conversationId: conversationId,
        messageId: messageId,
        duration: duration,
      );
      await _applyPins(change.pinnedMessages);
      return null;
    } on AppFailure catch (failure) {
      final latest = state.value;
      if (ref.mounted && latest != null) {
        state = AsyncData(latest.copyWith(pins: current.pins));
      }
      return failure;
    }
  }

  Future<AppFailure?> unpin(String messageId) async {
    final current = state.value;
    if (current == null) return null;
    state = AsyncData(
      current.copyWith(
        pins: [
          for (final pin in current.pins)
            if (pin.messageId != messageId) pin,
        ],
      ),
    );
    try {
      final change = await ref.read(chatRepositoryProvider).unpinMessage(
        conversationId: conversationId,
        messageId: messageId,
      );
      await _applyPins(change.pinnedMessages);
      return null;
    } on AppFailure catch (failure) {
      final latest = state.value;
      if (ref.mounted && latest != null) {
        state = AsyncData(latest.copyWith(pins: current.pins));
      }
      return failure;
    }
  }

  Future<void> _refreshPins() async {
    try {
      final pins = await ref.read(chatRepositoryProvider).listPins(conversationId);
      if (pins.isEmpty) {
        final saved = await ref.read(chatStoreProvider).conversation(conversationId);
        if ((saved?.serverPins ?? const []).isNotEmpty) return;
      }
      await _applyPins(pins);
    } on AppFailure {
      return;
    }
  }

  Future<void> _applyPins(List<PinnedMessage> pins) async {
    await ref.read(chatStoreProvider).saveServerPins(conversationId, pins);
    final summary = await ref.read(chatStoreProvider).conversation(conversationId);
    if (summary != null && ref.mounted) {
      ref.read(conversationListProvider.notifier).replaceSummary(summary);
    }
    final current = state.value;
    if (!ref.mounted || current == null) return;
    state = AsyncData(current.copyWith(pins: pins));
  }

  Future<AppFailure?> deleteMany(
    List<ChatMessageItem> items, {
    required bool forEveryone,
  }) async {
    final current = state.value;
    if (current == null) return null;
    final snapshot = current.messages;
    final me = ref.read(sessionProvider).value?.profile?.id;
    final chosen = <ChatMessageItem>[
      for (final item in items)
        if (!item.deleted)
          if (!forEveryone || canDeleteForEveryone(item, me)) item,
    ];
    if (chosen.isEmpty) return null;
    final localIds = [for (final item in chosen) if (item.isLocal) item.id];
    final serverIds = [for (final item in chosen) if (!item.isLocal) item.id];
    if (forEveryone) {
      _applyDeleted(serverIds, forEveryone: true);
      await ref.read(chatStoreProvider).tombstoneMessages(conversationId, serverIds);
    } else {
      final drop = {...localIds, ...serverIds};
      state = AsyncData(
        current.copyWith(
          messages: [
            for (final item in current.messages)
              if (!drop.contains(item.id)) item,
          ],
        ),
      );
      for (final id in drop) {
        await ref.read(chatStoreProvider).hideMessage(conversationId, id);
      }
    }
    try {
      for (var start = 0; start < serverIds.length; start += 100) {
        final end = start + 100 > serverIds.length ? serverIds.length : start + 100;
        await ref.read(chatRepositoryProvider).deleteMessages(
          conversationId: conversationId,
          messageIds: serverIds.sublist(start, end),
          forEveryone: forEveryone,
        );
      }
      final summary = await ref.read(chatStoreProvider).conversation(conversationId);
      if (summary != null && ref.mounted) {
        ref.read(conversationListProvider.notifier).replaceSummary(summary);
      }
      return null;
    } on AppFailure catch (failure) {
      if (ref.mounted) {
        state = AsyncData(current.copyWith(messages: snapshot));
      }
      await ref.read(chatStoreProvider).saveMessages([
        for (final item in snapshot)
          if (serverIds.contains(item.id) || localIds.contains(item.id))
            item.toHistory(),
      ]);
      return failure;
    }
  }

  void showHighlight(String messageId) {
    final current = state.value;
    if (current == null || messageId.isEmpty) return;
    state = AsyncData(current.copyWith(highlightId: messageId));
  }

  void clearHighlight() {
    final current = state.value;
    if (current == null || current.highlightId == null) return;
    state = AsyncData(current.copyWith(clearHighlight: true));
  }

  Future<AppFailure?> openAround(String messageId) async {
    try {
      final page = await ref.read(chatRepositoryProvider).around(
        conversationId: conversationId,
        messageId: messageId,
        before: 40,
        after: 20,
      );
      final current = state.value;
      if (!ref.mounted || current == null) return null;
      final target = page.targetMessageId.isEmpty ? messageId : page.targetMessageId;
      state = AsyncData(
        current.copyWith(
          messages: _sorted([
            for (final item in page.items) ChatMessageItem.fromHistory(item),
          ]),
          hasMore: page.hasMoreBefore,
          nextCursor: page.beforeCursor,
          hasMoreAfter: page.hasMoreAfter,
          afterCursor: page.afterCursor,
          highlightId: target,
          canMessage: page.canMessage,
        ),
      );
      unawaited(ref.read(chatStoreProvider).saveMessages(page.items));
      return null;
    } on AppFailure catch (failure) {
      return failure;
    }
  }

  Future<void> loadNewer() async {
    final current = state.value;
    if (current == null || !current.hasMoreAfter || current.loadingMore) return;
    final cursor = current.afterCursor;
    if (cursor == null || cursor.isEmpty) return;
    state = AsyncData(current.copyWith(loadingMore: true));
    try {
      final page = await _fetchPage(cursor: cursor, direction: 'after');
      final currentNow = state.value ?? current;
      final known = currentNow.messages.map((item) => item.id).toSet();
      state = AsyncData(
        currentNow.copyWith(
          loadingMore: false,
          hasMoreAfter: page.hasMore,
          afterCursor: page.nextCursor ?? cursor,
          messages: _sorted([
            ...currentNow.messages,
            for (final item in page.items)
              if (!known.contains(item.messageId))
                ChatMessageItem.fromHistory(item),
          ]),
        ),
      );
      await ref.read(chatStoreProvider).saveMessages(page.items);
    } on AppFailure catch (failure) {
      final now = state.value;
      if (!ref.mounted || now == null) return;
      state = AsyncData(now.copyWith(loadingMore: false, failure: failure));
    }
  }

  Future<AppFailure?> forwardTo({
    required List<String> messageIds,
    List<String> userIds = const [],
    List<String> conversationIds = const [],
  }) async {
    try {
      final result = await ref.read(chatRepositoryProvider).forwardMessages(
        sourceConversationId: conversationId,
        messageIds: messageIds,
        targetUserIds: userIds,
        targetConversationIds: conversationIds,
      );
      await _keepForwarded(result);
      return null;
    } on AppFailure catch (failure) {
      return failure;
    }
  }

  Future<AppFailure?> sendContactCard(String contactUserId) async {
    try {
      final sent = await ref.read(chatRepositoryProvider).sendContact(
        conversationId: conversationId,
        contactUserId: contactUserId,
      );
      await _acceptMatching(ChatMessageItem.fromSent(sent));
      return null;
    } on AppFailure catch (failure) {
      return failure;
    }
  }

  Future<void> _keepForwarded(ForwardResult result) async {
    final store = ref.read(chatStoreProvider);
    for (final target in result.targets) {
      final history = [for (final item in target.messages) item.toHistory()];
      await store.saveMessages(history);
      ref.read(conversationListProvider.notifier).adoptHistory(history);
    }
  }

  Future<void> pinMessage(ChatMessageItem? message, {String? preview}) async {
    final store = ref.read(chatStoreProvider);
    await store.setPinnedMessage(
      conversationId,
      messageId: message?.id,
      preview: message == null ? null : (preview ?? _quotePreview(message)),
    );
    final summary = await store.conversation(conversationId);
    if (summary != null && ref.mounted) {
      ref.read(conversationListProvider.notifier).replaceSummary(summary);
    }
  }

  Future<AppFailure?> sendText(
    String content, {
    String? replyToId,
    String? replyPreview,
    String? replyType,
  }) async {
    final me = ref.read(sessionProvider).value?.profile?.id ?? '';
    final local = ChatMessageItem(
      id: 'local-${DateTime.now().microsecondsSinceEpoch}',
      conversationId: conversationId,
      senderId: me,
      messageType: 'text',
      status: 'sending',
      content: content,
      createdAt: DateTime.now().toUtc(),
      replyToId: replyToId,
      replyPreview: replyPreview,
      replyType: replyType,
    );
    await _addLocal(local);
    final socket = ref.read(chatSocketControllerProvider);
    if (socket.isConnected) {
      socket.sendText(
        conversationId,
        content,
        replyToMessageId: replyToId,
      );
      return null;
    }
    try {
      final sent = await ref
          .read(chatRepositoryProvider)
          .sendText(
            conversationId: conversationId,
            content: content,
            replyToMessageId: _serverMessageId(replyToId),
          );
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
    String? replyToId,
    String? replyPreview,
    String? replyType,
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
      replyToId: replyToId,
      replyPreview: replyPreview,
      replyType: replyType,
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
      if (socket.isConnected && type != 'document') {
        switch (type) {
          case 'image':
            socket.sendImage(
              conversationId,
              uploaded.mediaId,
              replyToMessageId: replyToId,
            );
          case 'video':
            socket.sendVideo(
              conversationId,
              uploaded.mediaId,
              replyToMessageId: replyToId,
            );
          case 'audio':
            socket.sendAudio(
              conversationId,
              uploaded.mediaId,
              durationSeconds,
              replyToMessageId: replyToId,
            );
          default:
            break;
        }
        if (type == 'image' || type == 'video' || type == 'audio') return null;
      }
      final sent = await ref
          .read(chatRepositoryProvider)
          .sendMedia(
            conversationId: conversationId,
            mediaId: uploaded.mediaId,
            type: type,
            durationSeconds: durationSeconds,
            replyToMessageId: _serverMessageId(replyToId),
          );
      await _acceptServer(local.id, ChatMessageItem.fromSent(sent));
      return null;
    } on AppFailure catch (failure) {
      await _markLocal(local.id, status: 'failed');
      return failure;
    }
  }

  Future<AppFailure?> retry(ChatMessageItem message) async {
    if (!message.isLocal || message.status != 'failed') return null;
    if (message.messageType == 'text') {
      await _markLocal(message.id, status: 'sending');
      final content = message.content;
      final socket = ref.read(chatSocketControllerProvider);
      if (socket.isConnected) {
        socket.sendText(
          conversationId,
          content,
          replyToMessageId: message.replyToId,
        );
        return null;
      }
      try {
        final sent = await ref.read(chatRepositoryProvider).sendText(
          conversationId: conversationId,
          content: content,
          replyToMessageId: _serverMessageId(message.replyToId),
        );
        await _acceptServer(message.id, ChatMessageItem.fromSent(sent));
        return null;
      } on AppFailure catch (failure) {
        await _markLocal(message.id, status: 'failed');
        return failure;
      }
    }
    final mediaId = message.mediaId;
    if (mediaId != null && mediaId.isNotEmpty) {
      return _resendMedia(message, mediaId);
    }
    final path = message.localPath;
    if (path == null || path.isEmpty) {
      await _markLocal(message.id, status: 'failed');
      return const AppFailure(code: FailureCode.validation);
    }
    await _markLocal(message.id, status: 'uploading');
    try {
      final uploaded = await ref
          .read(chatMediaRepositoryProvider)
          .upload(
            path,
            message.content.isEmpty ? 'file' : message.content,
            onProgress: (sent, total) {
              final progress = total <= 0 ? 0 : ((sent / total) * 100).round();
              _patchLocal(message.id, uploadProgress: progress.clamp(0, 100));
            },
          );
      await _patchLocal(
        message.id,
        status: 'sending',
        mediaId: uploaded.mediaId,
        url: uploaded.url,
        uploadProgress: 100,
      );
      return _resendMedia(message, uploaded.mediaId);
    } on AppFailure catch (failure) {
      await _markLocal(message.id, status: 'failed');
      return failure;
    }
  }

  Future<AppFailure?> _resendMedia(ChatMessageItem message, String mediaId) async {
    await _markLocal(message.id, status: 'sending');
    final type = message.messageType;
    final socket = ref.read(chatSocketControllerProvider);
    if (socket.isConnected) {
      switch (type) {
        case 'image':
          socket.sendImage(
            conversationId,
            mediaId,
            replyToMessageId: message.replyToId,
          );
        case 'video':
          socket.sendVideo(
            conversationId,
            mediaId,
            replyToMessageId: message.replyToId,
          );
        default:
          socket.sendAudio(
            conversationId,
            mediaId,
            message.durationSeconds,
            replyToMessageId: message.replyToId,
          );
      }
      return null;
    }
    try {
      final sent = await ref.read(chatRepositoryProvider).sendMedia(
        conversationId: conversationId,
        mediaId: mediaId,
        type: type,
        durationSeconds: message.durationSeconds,
        replyToMessageId: _serverMessageId(message.replyToId),
      );
      await _acceptServer(message.id, ChatMessageItem.fromSent(sent));
      return null;
    } on AppFailure catch (failure) {
      await _markLocal(message.id, status: 'failed');
      return failure;
    }
  }

  Future<void> _syncLatest() async {
    if (_syncing) return;
    _syncing = true;
    final paging = _paging;
    try {
      chatDebug('CATCH UP conversation=$conversationId messages after saved cursor');
      final added = await ChatSync(
        ref.read(chatRepositoryProvider),
        ref.read(chatStoreProvider),
      ).catchUp(conversationId);
      if (!ref.mounted || paging != _paging) return;
      await DeliveryReceipts(ref).ackConversation(conversationId);
      if (!ref.mounted || paging != _paging) return;
      if (added.isNotEmpty) {
        ref.read(conversationListProvider.notifier).adoptHistory(added);
      }
      final current = state.value;
      if (!ref.mounted || current == null || paging != _paging) return;
      if (added.isEmpty) {
        await _markRead(current.messages);
        return;
      }
      if (current.highlightId != null) {
        final kept = await ref.read(chatStoreProvider).conversation(conversationId);
        final cutoff = kept?.localClearedAt;
        final hidden = kept?.localHiddenMessageIds.toSet() ?? const <String>{};
        state = AsyncData(
          current.copyWith(
            messages: _sorted([
              ...current.messages,
              for (final item in added)
                if (_visibleOnPhone(item, cutoff, hidden))
                  ChatMessageItem.fromHistory(item),
            ]),
          ),
        );
        return;
      }
      final keptOpen = await ref.read(chatStoreProvider).conversation(conversationId);
      final cutoff = keptOpen?.localClearedAt;
      final hidden = keptOpen?.localHiddenMessageIds.toSet() ?? const <String>{};
      final visible = [
        for (final item in added)
          if (_visibleOnPhone(item, cutoff, hidden)) item,
      ];
      final serverCount =
          current.messages.where((item) => !item.isLocal).length;
      if (serverCount > ChatLimits.messagePage) {
        final oldest = _oldestServerMessage(current.messages)?.createdAt;
        state = AsyncData(
          current.copyWith(
            messages: _sorted([
              ...current.messages,
              for (final item in visible)
                if (oldest == null ||
                    item.createdAt == null ||
                    !item.createdAt!.isBefore(oldest))
                  ChatMessageItem.fromHistory(item),
            ]),
          ),
        );
      } else {
        final pending = [for (final item in current.messages) if (item.isLocal) item];
        final window = await _window(
          pending: pending,
          canMessage: current.canMessage,
          pageHasMore: current.hasMore,
          nextCursor: current.nextCursor,
          isGroup: current.isGroup,
          peerUserId: current.peerUserId,
          peerOnline: current.peerOnline,
          lastSeenAt: current.lastSeenAt,
          pins: current.pins,
          highlightId: current.highlightId,
          hasMoreAfter: current.hasMoreAfter,
          afterCursor: current.afterCursor,
          peerRelation: current.peerRelation,
          peerRequestId: current.peerRequestId,
        );
        if (!ref.mounted || paging != _paging) return;
        state = AsyncData(window);
      }
      await _markRead(state.value?.messages ?? const []);
    } on AppFailure catch (failure) {
      final current = state.value;
      if (!ref.mounted || current == null) return;
      state = AsyncData(current.copyWith(failure: failure));
    } finally {
      _syncing = false;
    }
  }

  Future<MessageHistoryPage> _fetchPage({
    String? cursor,
    String direction = 'latest',
  }) {
    return ref.read(chatRepositoryProvider).history(
      conversationId: conversationId,
      limit: ChatLimits.messagePage,
      cursor: cursor,
      direction: direction,
      cancelToken: _cancel,
    );
  }

  Future<void> _persistPage(
    MessageHistoryPage page, {
    required bool replaceCursor,
  }) async {
    final store = ref.read(chatStoreProvider);
    await store.saveMessages(page.items);
    final rawPins = page.pinnedRaw;
    if (rawPins != null) {
      final pins = readPinnedMessages(rawPins);
      if (pins.isNotEmpty) {
        await store.saveServerPins(conversationId, pins);
        final current = state.value;
        if (ref.mounted && current != null) {
          state = AsyncData(current.copyWith(pins: pins));
        }
      }
    }
    final existing = await store.readCursor(conversationId);
    if (replaceCursor || existing == null) {
      final summary = await store.conversation(conversationId);
      await store.saveCursor(
        conversationId,
        nextCursor: page.nextCursor,
        hasMore: _historyContinues(page, summary?.localClearedAt),
      );
    }
  }

  Future<ThreadState> _window({
    required List<ChatMessageItem> pending,
    required bool canMessage,
    required bool pageHasMore,
    required String? nextCursor,
    required bool isGroup,
    required String? peerUserId,
    required bool? peerOnline,
    required DateTime? lastSeenAt,
    List<PinnedMessage> pins = const [],
    String? highlightId,
    bool hasMoreAfter = false,
    String? afterCursor,
    String peerRelation = '',
    String? peerRequestId,
  }) async {
    final store = ref.read(chatStoreProvider);
    final latest = await store.latestMessages(
      conversationId,
      ChatLimits.messagePage,
    );
    final oldest = latest.isEmpty ? null : latest.first;
    final olderExists = await _hasOlder(oldest?.createdAt, oldest?.messageId);
    final saved = await store.readCursor(conversationId);
    return _compose(
      history: latest,
      pending: pending,
      canMessage: canMessage,
      hasMore: olderExists || pageHasMore || (saved?.hasMore ?? false),
      nextCursor: nextCursor ?? saved?.nextCursor,
      isGroup: isGroup,
      peerUserId: peerUserId,
      peerOnline: peerOnline,
      lastSeenAt: lastSeenAt,
      pins: pins,
      highlightId: highlightId,
      hasMoreAfter: hasMoreAfter,
      afterCursor: afterCursor,
      peerRelation: peerRelation,
      peerRequestId: peerRequestId,
    );
  }

  Future<bool> _hasOlder(DateTime? createdAt, String? messageId) async {
    if (createdAt == null) return false;
    final older = await ref.read(chatStoreProvider).messagesOlderThan(
      conversationId,
      createdAt,
      1,
      messageId: messageId,
    );
    return older.isNotEmpty;
  }

  ThreadState _stateFromPage(
    MessageHistoryPage page, {
    required List<ChatMessageItem> pending,
  }) {
    final window = _newest(page.items, ChatLimits.messagePage);
    final messages = _sorted([
      for (final item in window) ChatMessageItem.fromHistory(item),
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
      hasMore: page.hasMore || page.items.length > window.length,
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
    List<PinnedMessage> pins = const [],
    String? highlightId,
    bool hasMoreAfter = false,
    String? afterCursor,
    String peerRelation = '',
    String? peerRequestId,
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
      pins: pins,
      highlightId: highlightId,
      hasMoreAfter: hasMoreAfter,
      afterCursor: afterCursor,
      peerRelation: peerRelation,
      peerRequestId: peerRequestId,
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
        if (state.value?.isGroup ?? false) {
          ReceiptReconcile.schedule(ref, conversationId, [messageId]);
        } else {
          unawaited(_updateStatus(messageId, 'delivered'));
        }
      case MessageReadEvent(:final messageIds, :final conversationId)
          when conversationId == this.conversationId:
        if (state.value?.isGroup ?? false) {
          ReceiptReconcile.schedule(ref, conversationId, messageIds);
        } else {
          unawaited(_markIdsRead(messageIds));
        }
      case MessageDeletedEvent(
        :final messageIds,
        :final forEveryone,
        :final conversationId,
      ) when conversationId == this.conversationId:
        _applyDeleted(messageIds, forEveryone: forEveryone);
      case MessageEditedEvent(
        :final messageId,
        :final conversationId,
        :final content,
        :final editedAt,
      )
          when conversationId == this.conversationId ||
              (conversationId.isEmpty &&
                  (state.value?.messages.any((item) => item.id == messageId) ??
                      false)):
        _applyEdited(messageId, content, editedAt);
      case MessagePinnedEvent(:final change)
          when change.conversationId == conversationId:
        unawaited(_applyPins(change.pinnedMessages));
      case MessageUnpinnedEvent(:final change)
          when change.conversationId == conversationId:
        unawaited(_applyPins(change.pinnedMessages));
      case ConversationDeletedEvent(:final conversationId)
          when conversationId == this.conversationId:
        final current = state.value;
        if (current != null) {
          state = AsyncData(current.copyWith(closed: true, messages: const []));
        }
      case FriendLiveEvent(:final type, :final data):
        final current = state.value;
        final peer = jsonString(data['user_id']);
        final allowed = jsonBool(data['can_message']);
        var relation = jsonString(data['status']);
        if (current == null || current.isGroup) break;
        if (current.peerUserId != null && peer != null && current.peerUserId != peer) {
          break;
        }
        relation = switch (type) {
          'friend.unblocked' || 'friend.removed' || 'friend.request_rejected' || 'friend.request_cancelled'
              when relation == null || relation == 'friends' => 'none',
          'friend.request_accepted' when relation == null => 'friends',
          'friend.request_received' when relation == null => 'request_received',
          'friend.request_sent' when relation == null => 'request_sent',
          _ => relation,
        };
        if (relation == null && allowed == null) {
          unawaited(_loadRelation(current.peerUserId ?? peer));
          break;
        }
        state = AsyncData(
          current.copyWith(
            canMessage: privateCanMessage(
              relation: relation ?? current.peerRelation,
              serverAllowed: allowed,
              current: current.canMessage,
            ),
            peerRelation: relation ?? current.peerRelation,
            peerRequestId: jsonString(data['request_id']),
          ),
        );
      case GroupChangedEvent()
          when event.group != null && event.group!.id == conversationId:
        final previous =
            GroupNames.membersOf(conversationId) ??
            ref.read(groupInfoProvider(conversationId)).value?.members;
        final me = ref.read(sessionProvider).value?.profile?.id;
        final notices = buildGroupEvents(
          event: event,
          previous: previous,
          myId: me,
        );
        final shown = groupAfterEvent(
          event,
          GroupNames.membersOf(conversationId),
        );
        GroupNames.remember(conversationId, shown.members);
        applyMemberNames(shown);
        for (final notice in notices) {
          unawaited(_keepNotice(notice));
        }
      case ContactNicknameUpdatedEvent(:final userId, :final nickname):
        applyPrivateAlias(userId, nickname);
      case UserProfileUpdatedEvent(
        :final userId,
        :final username,
        :final displayName,
        :final profileImage,
      ):
        _applySender(
          userId,
          MessageSender(
            userId: userId,
            username: username,
            displayName: displayName,
            profileImage: profileImage,
          ),
        );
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

  void _replaceMessage(ChatMessageItem message) {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(
      current.copyWith(
        messages: [
          for (final item in current.messages)
            if (item.id == message.id) message else item,
        ],
      ),
    );
  }

  void _applyDeleted(List<String> messageIds, {required bool forEveryone}) {
    final current = state.value;
    if (current == null || messageIds.isEmpty) return;
    final ids = messageIds.toSet();
    final next = <ChatMessageItem>[];
    for (final item in current.messages) {
      final quoted = item.replyToId != null && ids.contains(item.replyToId);
      if (ids.contains(item.id)) {
        if (forEveryone) {
          next.add(item.copyWith(content: '', deleted: true, clearMedia: true));
        }
        continue;
      }
      if (forEveryone && quoted) {
        next.add(item.copyWith(replyDeleted: true, replyPreview: ''));
        continue;
      }
      next.add(item);
    }
    state = AsyncData(current.copyWith(messages: next));
  }

  void _applyEdited(String messageId, String content, DateTime? editedAt) {
    final current = state.value;
    if (current == null || messageId.isEmpty) return;
    var found = false;
    final next = <ChatMessageItem>[];
    for (final item in current.messages) {
      if (item.id != messageId) {
        next.add(item);
        continue;
      }
      found = true;
      next.add(
        item.copyWith(
          content: content,
          edited: true,
          editedAt: editedAt ?? item.editedAt ?? DateTime.now().toUtc(),
        ),
      );
    }
    if (!found) return;
    state = AsyncData(current.copyWith(messages: next));
  }

  void _applySender(String userId, MessageSender sender) {
    final current = state.value;
    if (current == null || userId.isEmpty) return;
    state = AsyncData(
      current.copyWith(
        messages: [
          for (final item in current.messages)
            if (item.senderId == userId) item.copyWith(sender: sender) else item,
        ],
      ),
    );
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
    ChatMessageItem? local;
    for (final item in current?.messages ?? const <ChatMessageItem>[]) {
      if (item.id == localId) {
        local = item;
        break;
      }
    }
    final persisted = _carryLocal(message, local);
    await ref.read(chatStoreProvider).removeOutbox(localId);
    await ref.read(chatStoreProvider).saveMessages([persisted.toHistory()]);
    ref
        .read(conversationListProvider.notifier)
        .adoptHistory([persisted.toHistory()]);
    if (current == null) return;
    final kept = current.messages.where((item) => item.id != localId);
    state = AsyncData(
      current.copyWith(messages: _sorted([...kept, persisted]), clearFailure: true),
    );
  }

  Future<void> _keepNotice(ChatMessageItem item) async {
    final current = state.value;
    if (current != null && current.messages.any((message) => message.id == item.id)) {
      return;
    }
    await ref.read(chatStoreProvider).saveMessages([item.toHistory()]);
    final latest = state.value;
    if (latest == null || latest.messages.any((message) => message.id == item.id)) {
      return;
    }
    state = AsyncData(
      latest.copyWith(messages: _sorted([...latest.messages, item])),
    );
  }

  void applyMemberNames(GroupResponse group) {
    if (group.id != conversationId) return;
    final current = state.value;
    if (current == null) return;
    final byId = {for (final member in group.members) member.userId: member};
    state = AsyncData(
      current.copyWith(
        canMessage: group.canMessage,
        messages: [
          for (final item in current.messages)
            if (byId[item.senderId] != null)
              item.copyWith(sender: senderFromMember(byId[item.senderId]!, item.sender))
            else
              item,
        ],
      ),
    );
  }

  void applyPrivateAlias(String userId, String? nickname) {
    final current = state.value;
    if (current == null || current.isGroup || userId.isEmpty) return;
    if (current.peerUserId != null && current.peerUserId != userId) return;
    final raw = nickname?.trim() ?? '';
    final cleared = raw.isEmpty;
    final real = _openParticipant()?.displayName;
    final shown = cleared ? real : raw;
    state = AsyncData(
      current.copyWith(
        messages: [
          for (final item in current.messages)
            if (item.senderId == userId && item.sender != null)
              item.copyWith(
                sender: item.sender!.copyWith(
                  displayName: (shown != null && shown.isNotEmpty) ? shown : null,
                  nickname: cleared ? null : raw,
                  clearNickname: cleared,
                ),
              )
            else
              item,
        ],
      ),
    );
  }

  ChatMessageItem _withPrivateAlias(ChatMessageItem message) {
    final current = state.value;
    if (current == null || current.isGroup || message.sender == null) return message;
    if (message.senderId != current.peerUserId) return message;
    final nick = _openParticipant()?.nickname;
    if (nick == null || nick.isEmpty) return message;
    return message.copyWith(
      sender: message.sender!.copyWith(displayName: nick, nickname: nick),
    );
  }

  ConversationParticipant? _openParticipant() {
    final items = ref.read(conversationListProvider).value?.items;
    if (items == null) return null;
    for (final item in items) {
      if (item.conversationId == conversationId) return item.participant;
    }
    return null;
  }

  Future<void> _acceptMatching(ChatMessageItem message) async {
    final current = state.value;
    final local = _matchingLocal(current?.messages ?? const [], message);
    final persisted = _withPrivateAlias(_carryLocal(message, local));
    await ref.read(chatStoreProvider).saveMessages([persisted.toHistory()]);
    ref
        .read(conversationListProvider.notifier)
        .adoptHistory([persisted.toHistory()]);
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

  void applyAuthoritative(String messageId, String status) {
    unawaited(_updateStatus(messageId, status));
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
              updated = item.copyWith(
                status: mergeMessageStatus(item.status, status),
              )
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
          item.copyWith(status: mergeMessageStatus(item.status, 'read'))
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

  void applyRelation(
    String relation, {
    required bool canMessage,
    String? requestId,
  }) {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(
      current.copyWith(
        peerRelation: relation,
        canMessage: canMessage,
        peerRequestId: requestId,
        clearRequest: requestId == null,
      ),
    );
  }

  Future<void> refreshRelation() {
    return _loadRelation(state.value?.peerUserId);
  }

  Future<void> _loadRelation(String? peerId) async {
    if (peerId == null || peerId.isEmpty) return;
    try {
      final status = await ref.read(friendRepositoryProvider).status(peerId);
      final current = state.value;
      if (!ref.mounted || current == null || current.isGroup) return;
      if (current.peerUserId != null && current.peerUserId != peerId) return;
      final relation = status.status;
      state = AsyncData(
        current.copyWith(
          peerRelation: relation,
          canMessage: privateCanMessage(
            relation: relation,
            serverAllowed: null,
            current: current.canMessage,
          ),
          peerRequestId: status.requestId,
          clearRequest: status.requestId == null,
        ),
      );
    } catch (_) {}
  }

  void noteVisible() {
    final messages = state.value?.messages;
    if (messages == null || messages.isEmpty) return;
    unawaited(_markRead(messages));
  }

  Future<void> _markRead(List<ChatMessageItem> messages) async {
    await Future<void>.delayed(Duration.zero);
    if (!ref.mounted) return;
    if (ref.read(chatSocketControllerProvider).isInBackground) return;
    final list = ref.read(conversationListProvider.notifier);
    if (!list.isReading(conversationId)) return;
    list.setUnread(conversationId, 0);
    final me = ref.read(sessionProvider).value?.profile?.id;
    final ids = [
      for (final message in messages)
        if (!message.isLocal &&
            message.messageType != 'system' &&
            !message.id.startsWith('call-') &&
            !message.id.startsWith('event-') &&
            message.senderId != me &&
            message.id.isNotEmpty)
          message.id,
    ];
    if (ids.isEmpty) return;
    final limited = ids.length > 100 ? ids.sublist(0, 100) : ids;
    final socket = ref.read(chatSocketControllerProvider);
    if (socket.isConnected) socket.markRead(conversationId, limited);
    try {
      final response = await ref
          .read(chatRepositoryProvider)
          .markRead(conversationId: conversationId, messageIds: limited);
      if (!ref.mounted) return;
      ref
          .read(conversationListProvider.notifier)
          .setUnread(conversationId, response.unreadCount);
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

List<HistoryMessage> _newest(List<HistoryMessage> items, int limit) {
  if (items.length <= limit) return items;
  final sorted = [...items]..sort((a, b) {
    final left = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
    final right = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
    final byTime = right.compareTo(left);
    if (byTime != 0) return byTime;
    return b.messageId.compareTo(a.messageId);
  });
  final page = sorted.take(limit).toList()
    ..sort((a, b) {
      final left = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final right = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final byTime = left.compareTo(right);
      if (byTime != 0) return byTime;
      return a.messageId.compareTo(b.messageId);
    });
  return page;
}

List<HistoryMessage> _nextOlder(
  List<HistoryMessage> items,
  DateTime? oldestAt,
  String? oldestId,
) {
  final older = [
    for (final item in items)
      if (_isOlderThan(item, oldestAt, oldestId)) item,
  ];
  return _newest(older, ChatLimits.messagePage);
}

bool _isOlderThan(HistoryMessage item, DateTime? oldestAt, String? oldestId) {
  final at = item.createdAt;
  if (oldestAt == null || at == null) return true;
  if (at.isBefore(oldestAt)) return true;
  if (at.isAfter(oldestAt)) return false;
  if (oldestId == null) return false;
  return item.messageId.compareTo(oldestId) < 0;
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

ChatMessageItem? _matchingLocal(
  List<ChatMessageItem> messages,
  ChatMessageItem incoming,
) {
  for (final item in messages) {
    final sameMedia =
        item.isLocal && item.mediaId != null && item.mediaId == incoming.mediaId;
    final sameText =
        item.isLocal &&
        item.messageType == 'text' &&
        incoming.messageType == 'text' &&
        item.content == incoming.content &&
        item.senderId == incoming.senderId;
    if (sameMedia || sameText) return item;
  }
  return null;
}

ChatMessageItem _carryLocal(ChatMessageItem incoming, ChatMessageItem? local) {
  if (local == null) return incoming;
  return incoming.copyWith(
    localPath: local.localPath,
    replyToId: local.replyToId,
    replyPreview: local.replyPreview,
    replyType: local.replyType,
  );
}

String? _serverMessageId(String? id) {
  if (id == null || id.isEmpty || id.startsWith('local-')) return null;
  return id;
}

String _quotePreview(ChatMessageItem message) {
  final text = message.content.trim();
  if (message.messageType == 'text' && text.isNotEmpty) return text;
  return message.messageType;
}

bool _visibleOnPhone(
  HistoryMessage message,
  DateTime? cutoff,
  Set<String> hidden,
) {
  if (hidden.contains(message.messageId)) return false;
  if (cutoff == null) return true;
  final at = message.createdAt;
  return at != null && at.isAfter(cutoff);
}

bool _historyContinues(MessageHistoryPage page, DateTime? cutoff) {
  if (!page.hasMore) return false;
  if (cutoff == null) return true;
  if (page.items.isEmpty) return false;
  for (final item in page.items) {
    final at = item.createdAt;
    if (at == null || !at.isAfter(cutoff)) return false;
  }
  return true;
}
