import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/errors/app_failure.dart';
import '../../../../../core/utils/json_parse.dart';
import '../../../../../core/storage/storage_providers.dart';
import '../../../../chat_module/features/auth/session/viewmodels/session_controller.dart';
import '../../../shared/models/ws_events.dart';
import '../../../shared/services/chat_socket_service.dart';
import '../../../shared/services/chat_live_events.dart';
import '../../../shared/services/chat_store.dart';
import '../../../shared/services/chat_sync.dart';
import '../../../shared/services/delivery_receipts.dart';
import '../../../shared/services/receipt_reconcile.dart';
import '../../../shared/models/chat_message_item.dart';
import '../../contacts/viewmodels/contacts_controller.dart';
import '../../messages/group/group_event.dart';
import '../../messages/group/models/group_models.dart';
import '../../messages/individual/models/chat_feature_models.dart';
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
    this.loaded = false,
    this.failure,
  });

  final List<ConversationSummary> items;
  final int total;
  final int offset;
  final int totalUnread;
  final bool loadingMore;
  /// True after the inbox has finished a load for this account.
  final bool loaded;
  final AppFailure? failure;

  bool get hasMore => items.length < total;

  ConversationListState copyWith({
    List<ConversationSummary>? items,
    int? total,
    int? offset,
    int? totalUnread,
    bool? loadingMore,
    bool? loaded,
    AppFailure? failure,
    bool clearFailure = false,
  }) {
    return ConversationListState(
      items: items ?? this.items,
      total: total ?? this.total,
      offset: offset ?? this.offset,
      totalUnread: totalUnread ?? this.totalUnread,
      loadingMore: loadingMore ?? this.loadingMore,
      loaded: loaded ?? this.loaded,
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
  final Map<String, String> _hidden = {};
  final Set<String> _opened = {};
  final Map<String, int> _flagTicket = {};
  String? _readingId;
  var _refreshing = false;
  String? _accountId;
  Future<ConversationListState>? _inFlight;
  DateTime? _loadedAt;
  var _loadPlanned = false;

  @override
  Future<ConversationListState> build() async {
    ref.keepAlive();
    _hidden
      ..clear()
      ..addAll(ref.read(preferencesServiceProvider).hiddenChats);
    final socket = ref.watch(chatSocketControllerProvider);
    final subscription = socket.events.listen(_onSocket);
    final resumes = socket.resumed.listen((_) {
      unawaited(refresh());
    });
    final background = socket.backgrounded.listen((_) {
      unawaited(refresh());
    });
    ref.onDispose(subscription.cancel);
    ref.onDispose(resumes.cancel);
    ref.onDispose(background.cancel);
    ref.listen(sessionProvider, (previous, next) {
      final before = previous?.value?.profile?.id;
      final after = next.value?.profile?.id;
      if (before == after) return;
      if (before != null && after != before) {
        ref.invalidateSelf();
        return;
      }
      if (after == null) return;
      _accountId = after;
      if (_loadPlanned || _inFlight != null) return;
      if (state.value?.items.isNotEmpty ?? false) return;
      unawaited(refresh());
    });
    final token = await ref.read(secureStorageProvider).readAccessToken();
    if (token == null || token.isEmpty) {
      return const ConversationListState(
        items: [],
        total: 0,
        offset: 0,
        totalUnread: 0,
      );
    }
    _loadPlanned = true;
    final store = ref.read(chatStoreProvider);
    await store.ready;
    _accountId = ref.read(sessionProvider).value?.profile?.id;
    final cached = await store.conversations();
    if (cached.isNotEmpty) {
      final items = _visible(cached);
      final savedTotal = await store.readInboxTotal();
      final total = savedTotal ??
          (cached.length >= _pageSize ? cached.length + _pageSize : cached.length);
      final local = ConversationListState(
        items: items,
        total: total < items.length ? items.length : total,
        offset: items.length,
        totalUnread: items.fold<int>(0, (sum, item) => sum + item.unreadCount),
        loaded: true,
      );
      unawaited(_applyFreshInbox(items));
      return local;
    }
    return _loadGuarded();
  }

  Future<void> _applyFreshInbox(List<ConversationSummary> shown) async {
    try {
      final loaded = await _loadGuarded();
      if (!ref.mounted) return;
      state = AsyncData(
        loaded.copyWith(
          items: _mergeRefresh(state.value?.items ?? shown, loaded.items),
          total: loaded.total,
        ),
      );
    } on AppFailure {
      return;
    }
  }

  Future<ConversationListState> _loadGuarded() {
    final running = _inFlight;
    if (running != null) return running;
    final task = _load();
    _inFlight = task;
    return task.whenComplete(() {
      if (identical(_inFlight, task)) _inFlight = null;
    });
  }

  Future<ConversationListState> _load() async {
    final page = await ref
        .read(chatRepositoryProvider)
        .listConversations(limit: _pageSize);
    final store = ref.read(chatStoreProvider);
    await store.saveConversations(page.items);
    unawaited(_prefetchThreads(page.items, applyLive: false));
    final stored = await store.conversations();
    final byId = {for (final item in stored) item.conversationId: item};
    _loadedAt = DateTime.now();
    final unread = await ref.read(chatRepositoryProvider).unreadCount();
    final cleared = page.items.fold<int>(
      0,
      (sum, item) =>
          _opened.contains(item.conversationId) ? sum + item.unreadCount : sum,
    );
    final totalUnread = unread.totalUnread - cleared;
    await store.saveInboxTotal(page.total);
    final items = _visible([
      for (final item in page.items) byId[item.conversationId] ?? item,
    ]);
    return ConversationListState(
      items: items,
      total: page.total,
      offset: page.offset,
      totalUnread: totalUnread < 0 ? 0 : totalUnread,
      loaded: true,
    );
  }

  Future<void> _prefetchThreads(
    List<ConversationSummary> source, {
    bool applyLive = true,
  }) async {
    final account = _accountId;
    final items = source.take(_pageSize).toList();
    final store = ref.read(chatStoreProvider);
    final repository = ref.read(chatRepositoryProvider);
    const width = 4;
    for (var start = 0; start < items.length; start += width) {
      if (!ref.mounted || account != _accountId) return;
      final end = start + width > items.length ? items.length : start + width;
      await Future.wait([
        for (final item in items.sublist(start, end))
          _prefetchThread(
            item,
            account,
            store,
            repository,
            applyLive: applyLive,
          ),
      ]);
    }
  }

  Future<void> _prefetchThread(
    ConversationSummary item,
    String? account,
    ChatStore store,
    ChatRepository repository, {
    required bool applyLive,
  }) async {
    if (!ref.mounted || account != _accountId) return;
    try {
      await ChatSync(repository, store).catchUp(item.conversationId);
      if (!ref.mounted || account != _accountId) return;
      await DeliveryReceipts(ref).ackConversation(item.conversationId);
      if (!ref.mounted || account != _accountId) return;
      if (!applyLive) return;
      final summary = await store.conversation(item.conversationId);
      if (summary != null && ref.mounted && account == _accountId) {
        replaceSummary(summary);
      }
    } catch (_) {}
  }

  void adoptHistory(List<HistoryMessage> messages) {
    if (messages.isEmpty) return;
    HistoryMessage? newest;
    for (final message in messages) {
      final at = message.createdAt;
      final best = newest?.createdAt;
      if (newest == null ||
          (at != null && (best == null || at.isAfter(best)))) {
        newest = message;
      }
    }
    final message = newest;
    if (message == null) return;
    final current = state.value;
    if (current == null) return;
    final index = current.items.indexWhere(
      (item) => item.conversationId == message.conversationId,
    );
    if (index < 0) return;
    final existing = current.items[index];
    final lastAt = existing.lastMessage?.createdAt;
    final at = message.createdAt;
    if (lastAt != null && at != null && at.isBefore(lastAt)) return;
    if (existing.lastMessage?.messageId == message.messageId &&
        existing.lastMessage?.status == message.status) {
      return;
    }
    final updated = existing.copyWith(
      lastMessage: LastMessagePreview(
        messageId: message.messageId,
        messageType: message.messageType,
        senderId: message.senderId,
        content: message.content,
        sender: message.sender,
        createdAt: message.createdAt,
        mediaId: message.mediaId,
        durationSeconds: message.durationSeconds,
        status: message.status,
      ),
    );
    final items = [...current.items]..[index] = updated;
    state = AsyncData(current.copyWith(items: _visible(items)));
  }

  void applyCallPreview(ChatMessageItem item) {
    final current = state.value;
    if (current == null) return;
    final at = item.createdAt;
    var changed = false;
    final items = <ConversationSummary>[];
    for (final entry in current.items) {
      if (entry.conversationId != item.conversationId ||
          !_callPreviewWins(entry.lastMessage, item.id, at)) {
        items.add(entry);
        continue;
      }
      changed = true;
      items.add(
        entry.copyWith(
          lastMessage: LastMessagePreview(
            messageId: item.id,
            messageType: item.messageType,
            senderId: item.senderId,
            content: item.content,
            createdAt: at,
            durationSeconds: item.durationSeconds,
            status: item.status,
          ),
        ),
      );
    }
    if (!changed) return;
    items.sort(compareInbox);
    state = AsyncData(current.copyWith(items: items));
  }

  bool isReading(String conversationId) => _readingId == conversationId;

  void reading(String conversationId, {required bool open}) {
    if (open) {
      _readingId = conversationId;
      setUnread(conversationId, 0);
      return;
    }
    if (_readingId == conversationId) _readingId = null;
  }

  void placeSummary(ConversationSummary summary) {
    final current = state.value;
    if (current == null) return;
    final items = [
      for (final item in current.items)
        if (item.conversationId != summary.conversationId) item,
      summary,
    ]..sort(compareInbox);
    state = AsyncData(
      current.copyWith(
        items: _visible(items),
        total: current.total < items.length ? items.length : current.total,
        loaded: true,
      ),
    );
  }

  void setUnread(String conversationId, int count) {
    if (count <= 0) _opened.add(conversationId);
    final current = state.value;
    if (current == null) return;
    final shown = _opened.contains(conversationId) ? 0 : count;
    final items = [
      for (final item in current.items)
        if (item.conversationId == conversationId)
          item.copyWith(unreadCount: shown)
        else
          item,
    ];
    state = AsyncData(
      current.copyWith(
        items: items,
        totalUnread: items.fold<int>(0, (sum, item) => sum + item.unreadCount),
      ),
    );
    final changed = items.where((item) => item.conversationId == conversationId);
    unawaited(ref.read(chatStoreProvider).saveConversations(changed.toList()));
  }

  Future<void> togglePin(ConversationSummary item) {
    return setPinned(item.conversationId, !item.pinned);
  }

  Future<void> toggleArchive(ConversationSummary item) {
    return setArchived(item.conversationId, !item.archived);
  }

  Future<void> setPinned(String conversationId, bool pinned) {
    return _commitFlag(
      conversationId,
      (current) => current.copyWith(pinned: pinned),
      () => ref
          .read(chatRepositoryProvider)
          .setPinned(conversationId, pinned: pinned),
    );
  }

  Future<void> archive(ConversationSummary item) {
    return setArchived(item.conversationId, true);
  }

  Future<void> setArchived(String conversationId, bool archived) {
    return _commitFlag(
      conversationId,
      (current) => current.copyWith(archived: archived),
      () => ref
          .read(chatRepositoryProvider)
          .setArchived(conversationId, archived: archived),
    );
  }

  Future<void> _commitFlag(
    String conversationId,
    ConversationSummary Function(ConversationSummary current) change,
    Future<void> Function() request,
  ) async {
    final current =
        _cached(conversationId) ??
        await ref.read(chatStoreProvider).conversation(conversationId);
    if (current == null || !ref.mounted) return;
    final ticket = (_flagTicket[conversationId] ?? 0) + 1;
    _flagTicket[conversationId] = ticket;
    final saved = change(current);
    _place(saved);
    await ref.read(chatStoreProvider).saveConversations([saved]);
    if (!ref.mounted || _flagTicket[conversationId] != ticket) return;
    try {
      await request();
    } on AppFailure {
      if (!ref.mounted || _flagTicket[conversationId] != ticket) return;
      _place(current);
      await ref.read(chatStoreProvider).saveConversations([current]);
      rethrow;
    }
  }

  ConversationSummary? _cached(String conversationId) {
    final live = state.value?.items
        .where((item) => item.conversationId == conversationId)
        .firstOrNull;
    if (live != null) return live;
    return ref
        .read(archivedChatsProvider)
        .asData
        ?.value
        .where((item) => item.conversationId == conversationId)
        .firstOrNull;
  }

  void _place(ConversationSummary saved) {
    if (saved.archived) {
      final inbox = state.value;
      if (inbox != null) {
        final items = [
          for (final entry in inbox.items)
            if (entry.conversationId != saved.conversationId) entry,
        ];
        state = AsyncData(
          inbox.copyWith(
            items: items,
            totalUnread: items.fold<int>(
              0,
              (sum, item) => sum + item.unreadCount,
            ),
          ),
        );
      }
      ref.read(archivedChatsProvider.notifier).remember(saved);
      return;
    }
    ref.read(archivedChatsProvider.notifier).forget(saved.conversationId);
    _showInInbox(saved);
  }

  void _showInInbox(ConversationSummary saved) {
    final inbox = state.value;
    if (inbox == null) return;
    final items = _visible([
      for (final entry in inbox.items)
        if (entry.conversationId != saved.conversationId) entry,
      saved,
    ]);
    state = AsyncData(
      inbox.copyWith(
        items: items,
        totalUnread: items.fold<int>(0, (sum, item) => sum + item.unreadCount),
      ),
    );
  }

  Future<void> _afterLive(Future<void> write, String conversationId) async {
    await write;
    if (!ref.mounted || conversationId.isEmpty) return;
    final summary = await ref.read(chatStoreProvider).conversation(conversationId);
    if (!ref.mounted || summary == null) return;
    replaceSummary(summary);
  }

  void _showPrivateAlias(String userId, String? nickname) {
    final current = state.value;
    if (current == null || userId.isEmpty) return;
    final raw = nickname?.trim() ?? '';
    final cleared = raw.isEmpty;
    state = AsyncData(
      current.copyWith(
        items: [
          for (final item in current.items)
            if (item.participant?.userId == userId)
              item.copyWith(
                participant: item.participant!.copyWith(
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

  Future<void> _afterProfiles(Future<List<String>> write) async {
    await write;
    if (!ref.mounted) return;
    final stored = await ref.read(chatStoreProvider).conversations();
    final current = state.value;
    if (!ref.mounted || current == null) return;
    final byId = {for (final item in stored) item.conversationId: item};
    state = AsyncData(
      current.copyWith(
        items: [
          for (final item in current.items) byId[item.conversationId] ?? item,
        ],
      ),
    );
  }

  Future<void> _forgetConversation(ConversationDeletedEvent event) async {
    await ChatLiveEvents(ref).conversationDeleted(event);
    if (!ref.mounted) return;
    final current = state.value;
    if (current == null) return;
    final items = [
      for (final item in current.items)
        if (item.conversationId != event.conversationId) item,
    ];
    state = AsyncData(
      current.copyWith(
        items: items,
        totalUnread: items.fold<int>(0, (sum, item) => sum + item.unreadCount),
      ),
    );
  }

  Future<void> _applyGroup(GroupChangedEvent event) async {
    if (event.group == null) return;
    final store = ref.read(chatStoreProvider);
    final previous = await store.group(event.group!.id);
    final me = ref.read(sessionProvider).value?.profile?.id;
    final notices = buildGroupEvents(
      event: event,
      previous: previous?.members,
      myId: me,
    );
    final group = groupAfterEvent(event, previous?.members);
    GroupNames.remember(group.id, group.members);
    await store.saveGroup(group);
    final existing = await store.conversation(group.id);
    if (!ref.mounted) return;
    if (existing == null) {
      await _reloadQuietly();
      return;
    }
    final summary = existing.copyWith(
      carriesLocalFlags: true,
      name: group.name,
      description: group.description,
      imageMediaId: group.imageMediaId,
      imageUrl: group.imageUrl ?? existing.imageUrl,
      membersCount: group.members.length,
      myRole: group.myRole,
      canMessage: group.canMessage,
      lastMessage: _namedPreview(existing.lastMessage, group),
    );
    await store.saveConversations([summary]);
    await store.patchConversationSenders(group.id, {
      for (final member in group.members) member.userId: senderFromMember(member),
    });
    if (notices.isNotEmpty) {
      await store.saveMessages([for (final item in notices) item.toHistory()]);
    }
    if (!ref.mounted) return;
    if (notices.isEmpty) {
      replaceSummary(summary);
      return;
    }
    final shown = await store.conversation(group.id);
    if (!ref.mounted) return;
    replaceSummary(shown ?? summary);
  }

  Future<void> _applyPins(String conversationId, List<PinnedMessage> pins) async {
    await ref.read(chatStoreProvider).saveServerPins(conversationId, pins);
    final summary = await ref.read(chatStoreProvider).conversation(conversationId);
    if (summary != null && ref.mounted) replaceSummary(summary);
  }

  LastMessagePreview? _namedPreview(LastMessagePreview? last, GroupResponse group) {
    if (last == null) return null;
    for (final member in group.members) {
      if (member.userId != last.senderId) continue;
      return last.copyWith(sender: senderFromMember(member, last.sender));
    }
    return last;
  }

  Future<void> setPeerMessaging(String userId, bool allowed) {
    return _applyPeerCanMessage(userId, allowed);
  }

  Future<void> _applyPeerCanMessage(String userId, bool allowed) async {
    final changed = await ref
        .read(chatStoreProvider)
        .setPeerCanMessage(userId, allowed);
    if (!ref.mounted) return;
    for (final item in changed) {
      replaceSummary(item);
    }
  }

  Future<AppFailure?> deleteChat(ConversationSummary item) async {
    final current = state.value;
    if (current == null) return null;
    final index = current.items.indexWhere(
      (entry) => entry.conversationId == item.conversationId,
    );
    final removed = [
      for (final entry in current.items)
        if (entry.conversationId != item.conversationId) entry,
    ];
    state = AsyncData(
      current.copyWith(
        items: removed,
        totalUnread: removed.fold<int>(0, (sum, entry) => sum + entry.unreadCount),
      ),
    );
    try {
      await ref.read(chatRepositoryProvider).deleteConversation(item.conversationId);
      _hidden[item.conversationId] = item.lastMessage?.messageId ?? '';
      await ref.read(preferencesServiceProvider).setHiddenChats(_hidden);
      await ref.read(chatStoreProvider).clearThread(item.conversationId);
      return null;
    } on AppFailure catch (failure) {
      final latest = state.value;
      if (ref.mounted && latest != null) {
        final restored = [...latest.items];
        final at = index < 0 ? restored.length : index.clamp(0, restored.length);
        restored.insert(at, item);
        state = AsyncData(
          latest.copyWith(
            items: restored,
            totalUnread: restored.fold<int>(0, (sum, entry) => sum + entry.unreadCount),
          ),
        );
      }
      return failure;
    }
  }

  List<ConversationSummary> _visible(List<ConversationSummary> items) {
    final next = <ConversationSummary>[];
    var changed = false;
    for (final item in items) {
      if (item.archived) continue;
      final hidden = _hidden[item.conversationId];
      if (hidden == null) {
        next.add(_withoutBadge(item));
        continue;
      }
      final current = item.lastMessage?.messageId ?? '';
      if (hidden != current) {
        _hidden.remove(item.conversationId);
        changed = true;
        next.add(_withoutBadge(item));
      }
    }
    if (changed) {
      unawaited(ref.read(preferencesServiceProvider).setHiddenChats(_hidden));
    }
    next.sort(compareInbox);
    return next;
  }

  ConversationSummary _withoutBadge(ConversationSummary item) {
    if (!_opened.contains(item.conversationId) || item.unreadCount == 0) {
      return item;
    }
    return item.copyWith(unreadCount: 0);
  }

  bool get _recentLoad {
    final at = _loadedAt;
    if (at == null) return false;
    return DateTime.now().difference(at) < const Duration(seconds: 12);
  }

  Future<void> refresh({bool force = false}) async {
    if (!force && _recentLoad) return;
    if (_refreshing) return;
    _refreshing = true;
    final previous = state.value;
    if (previous == null || previous.items.isEmpty) {
      state = const AsyncLoading();
    }
    try {
      final loaded = await _loadGuarded();
      if (!ref.mounted) return;
      final shown = previous == null
          ? loaded
          : loaded.copyWith(
              items: _mergeRefresh(previous.items, loaded.items),
              total: loaded.total,
            );
      state = AsyncData(shown);
    } on AppFailure catch (failure) {
      if (!ref.mounted) return;
      if (previous == null) {
        state = AsyncError(failure, StackTrace.current);
      } else {
        state = AsyncData(previous.copyWith(failure: failure));
      }
    } finally {
      _refreshing = false;
    }
  }

  List<ConversationSummary> _mergeRefresh(
    List<ConversationSummary> current,
    List<ConversationSummary> latest,
  ) {
    final byId = {for (final item in latest) item.conversationId: item};
    final merged = [
      for (final item in current)
        byId.remove(item.conversationId) ?? item,
      ...byId.values,
    ];
    merged.sort(compareInbox);
    return _visible(merged);
  }

  void replaceSummary(ConversationSummary summary) {
    final current = state.value;
    if (current == null) return;
    final items = [
      for (final item in current.items)
        if (item.conversationId == summary.conversationId) summary else item,
    ];
    state = AsyncData(current.copyWith(items: _visible(items)));
  }

  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || !current.hasMore || current.loadingMore) return;
    state = AsyncData(current.copyWith(loadingMore: true, clearFailure: true));
    try {
      final page = await ref
          .read(chatRepositoryProvider)
          .listConversations(limit: _pageSize, offset: current.items.length);
      if (page.items.isEmpty) {
        await ref.read(chatStoreProvider).saveInboxTotal(current.items.length);
        if (!ref.mounted) return;
        state = AsyncData(
          current.copyWith(
            loadingMore: false,
            total: current.items.length,
          ),
        );
        return;
      }
      final merged = [...current.items];
      for (final item in page.items) {
        if (merged.every(
          (existing) => existing.conversationId != item.conversationId,
        )) {
          merged.add(item);
        }
      }
      final store = ref.read(chatStoreProvider);
      await store.saveConversations(page.items);
      await store.saveInboxTotal(page.total);
      unawaited(_prefetchThreads(page.items));
      if (!ref.mounted) return;
      state = AsyncData(
        current.copyWith(
          items: _visible(merged),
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
    final live = ChatLiveEvents(ref);
    switch (event) {
      case MessageDeletedEvent():
        unawaited(_afterLive(live.messageDeleted(event), event.conversationId));
      case MessageEditedEvent(:final conversationId):
        unawaited(_afterLive(live.messageEdited(event), conversationId));
      case ConversationDeletedEvent():
        unawaited(_forgetConversation(event));
      case UserProfileUpdatedEvent():
        ref.read(profilePatchesProvider.notifier).apply(
          event.userId,
          displayName: event.displayName,
          username: event.username,
          profileImage: event.profileImage,
        );
        if (ref.exists(contactsProvider)) {
          ref.read(contactsProvider.notifier).applyProfile(
            event.userId,
            displayName: event.displayName,
            username: event.username,
            profileImage: event.profileImage,
          );
        }
        unawaited(ref.read(chatStoreProvider).patchGroupProfiles(
          event.userId,
          displayName: event.displayName,
          username: event.username,
          profileImage: event.profileImage,
        ));
        unawaited(_afterProfiles(live.profileUpdated(event)));
      case ContactNicknameUpdatedEvent(:final userId, :final nickname):
        _showPrivateAlias(userId, nickname);
        unawaited(_afterProfiles(live.nicknameUpdated(event)));
        if (ref.exists(contactsProvider)) {
          ref.read(contactsProvider.notifier).applyNickname(userId, nickname);
        }
      case MessagePinnedEvent(:final change):
        unawaited(_applyPins(change.conversationId, change.pinnedMessages));
      case MessageUnpinnedEvent(:final change):
        unawaited(_applyPins(change.conversationId, change.pinnedMessages));
      case FriendLiveEvent(:final data):
        live.friendChanged(event);
        final userId = jsonString(data['user_id']);
        final allowed = jsonBool(data['can_message']);
        if (userId != null && allowed != null) {
          unawaited(_applyPeerCanMessage(userId, allowed));
        }
      default:
        break;
    }
    final current = state.value;
    if (current == null) {
      if (event is MessageNewEvent) {
        unawaited(_persistThenReload(event.message));
      }
      return;
    }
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
                unreadCount: _opened.contains(conversationId) ? 0 : unreadCount,
                lastMessage: _isGroup(conversationId)
                    ? item.lastMessage
                    : _readPreview(item.lastMessage, messageIds),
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
        if (_isGroup(conversationId)) {
          ReceiptReconcile.schedule(ref, conversationId, messageIds);
        } else {
          unawaited(
            ref.read(chatStoreProvider).patchMessageStatus(
              conversationId: conversationId,
              messageIds: messageIds,
              status: 'read',
            ),
          );
        }
      case MessageDeliveredEvent(:final conversationId, :final messageId):
        if (_isGroup(conversationId)) {
          ReceiptReconcile.schedule(ref, conversationId, [messageId]);
          return;
        }
        unawaited(
          ref.read(chatStoreProvider).patchMessageStatus(
            conversationId: conversationId,
            messageIds: [messageId],
            status: 'delivered',
          ),
        );
        state = AsyncData(
          current.copyWith(
            items: [
              for (final item in current.items)
                if (item.conversationId == conversationId &&
                    item.lastMessage?.messageId == messageId)
                  item.copyWith(
                    lastMessage: item.lastMessage!.copyWith(
                      status: mergeMessageStatus(
                        item.lastMessage?.status ?? '',
                        'delivered',
                      ),
                    ),
                  )
                else
                  item,
            ],
          ),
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
        unawaited(
          ref.read(chatStoreProvider).patchPresence(
            userId,
            online: online,
            lastSeenAt: lastSeenAt,
          ),
        );
      case ConnectionReadyEvent():
        unawaited(_reloadQuietly());
      case GroupChangedEvent():
        unawaited(_applyGroup(event));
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
      unawaited(_persistThenReload(message));
      return;
    }
    if (incoming && _readingId != message.conversationId) {
      _opened.remove(message.conversationId);
    }
    final existing = current.items[index];
    final incomingCount =
        message.unreadCount ??
        (incoming ? existing.unreadCount + 1 : existing.unreadCount);
    final unread = _opened.contains(message.conversationId) ? 0 : incomingCount;
    final updated = existing.copyWith(
      lastMessage: preview,
      unreadCount: unread,
    );
    final items = [...current.items]..[index] = updated;
    items.sort(compareInbox);
    state = AsyncData(current.copyWith(items: items));
    unawaited(_persistLive(message, updated));
  }

  Future<void> _persistLive(
    SentMessage message,
    ConversationSummary updated,
  ) async {
    final store = ref.read(chatStoreProvider);
    await store.saveMessages([message.toHistory()]);
    await store.saveConversations([updated]);
    await DeliveryReceipts(ref).afterStored(message);
  }

  Future<void> _persistThenReload(SentMessage message) async {
    await ref.read(chatStoreProvider).saveMessages([message.toHistory()]);
    await DeliveryReceipts(ref).afterStored(message);
    await _reloadQuietly();
  }

  bool _isGroup(String conversationId) {
    final items = state.value?.items;
    if (items == null) return false;
    for (final item in items) {
      if (item.conversationId == conversationId) return item.isGroup;
    }
    return false;
  }

  void applyAuthoritativeStatus(
    String conversationId,
    String messageId,
    String status,
  ) {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(
      current.copyWith(
        items: [
          for (final item in current.items)
            if (item.conversationId == conversationId &&
                item.lastMessage?.messageId == messageId)
              item.copyWith(
                lastMessage: item.lastMessage!.copyWith(
                  status: mergeMessageStatus(
                    item.lastMessage?.status ?? '',
                    status,
                  ),
                ),
              )
            else
              item,
        ],
      ),
    );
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
    if (_recentLoad) return;
    try {
      final loaded = await _loadGuarded();
      if (!ref.mounted) return;
      state = AsyncData(loaded);
    } catch (_) {}
  }
}

/// An older call must not replace a newer text, media, or call preview.
bool _callPreviewWins(LastMessagePreview? last, String messageId, DateTime? at) {
  if (last == null) return true;
  if (last.messageId == messageId) return false;
  if (at == null) return false;
  final lastAt = last.createdAt;
  if (lastAt == null) return true;
  return at.isAfter(lastAt);
}

int compareInbox(ConversationSummary a, ConversationSummary b) {
  if (a.pinned != b.pinned) return a.pinned ? -1 : 1;
  final left = a.lastMessage?.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
  final right = b.lastMessage?.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
  return right.compareTo(left);
}

final archivedChatsProvider =
    AsyncNotifierProvider<ArchivedChatsController, List<ConversationSummary>>(
      ArchivedChatsController.new,
    );

class ArchivedChatsController extends AsyncNotifier<List<ConversationSummary>> {
  @override
  Future<List<ConversationSummary>> build() async {
    final stored = await ref.read(chatStoreProvider).conversations();
    final local = [for (final item in stored) if (item.archived) item];
    try {
      final page = await ref.read(chatRepositoryProvider).listArchived();
      final remote = [
        for (final item in page.items) item.copyWith(archived: true),
      ];
      await ref.read(chatStoreProvider).saveConversations(remote);
      remote.sort(compareInbox);
      return remote;
    } on AppFailure {
      local.sort(compareInbox);
      return local;
    }
  }

  void remember(ConversationSummary item) {
    final current = state.value ?? const <ConversationSummary>[];
    final next = [
      item.copyWith(archived: true),
      for (final entry in current)
        if (entry.conversationId != item.conversationId) entry,
    ]..sort(compareInbox);
    state = AsyncData(next);
  }

  void forget(String conversationId) {
    final current = state.value;
    if (current == null) return;
    state = AsyncData([
      for (final item in current)
        if (item.conversationId != conversationId) item,
    ]);
  }
}
