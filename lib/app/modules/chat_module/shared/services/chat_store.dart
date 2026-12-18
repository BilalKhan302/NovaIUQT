import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite/sqflite.dart';

import '../chat_debug_log.dart';
import '../../features/conversations/models/conversation_models.dart';
import '../../features/messages/group/models/group_models.dart';
import '../../features/messages/individual/models/chat_feature_models.dart';
import '../../features/messages/individual/models/message_models.dart';
import '../models/chat_message_item.dart';

final chatStoreProvider = Provider<ChatStore>((ref) {
  final store = ChatStore();
  ref.onDispose(store.close);
  return store;
});

class ThreadCursor {
  const ThreadCursor({this.nextCursor, required this.hasMore});

  final String? nextCursor;
  final bool hasMore;
}

/// Keeps the furthest delivery state. A later `sent` event must not hide `read`.
String mergeMessageStatus(String current, String incoming) {
  const rank = {'sending': 0, 'sent': 1, 'delivered': 2, 'read': 3};
  if (current == 'failed') {
    return rank.containsKey(incoming) ? incoming : current;
  }
  final left = rank[current] ?? -1;
  final right = rank[incoming] ?? -1;
  if (left < 0 && right < 0) return incoming.isEmpty ? current : incoming;
  return right >= left ? incoming : current;
}

class ChatStore {
  ChatStore({DatabaseFactory? factory, String? path})
    : _factory = factory,
      _path = path;

  final DatabaseFactory? _factory;
  final String? _path;
  Database? _database;
  Future<Database>? _opening;
  Future<void>? _claiming;
  Future<void>? _binding;
  final _readyWaiters = <Completer<void>>[];
  String? _ownerId;

  String? get ownerId => _ownerId;

  /// Completes after the signed-in account is attached to the local database.
  /// Reads that happen before this miss every saved chat.
  Future<void> get ready {
    final binding = _binding;
    if (binding != null) return binding;
    final waiter = Completer<void>();
    _readyWaiters.add(waiter);
    return waiter.future;
  }

  Future<void> bindOwner(String? userId) {
    final task = _bindOwner(userId);
    _binding = task;
    return task;
  }

  Future<void> _bindOwner(String? userId) async {
    try {
      _ownerId = userId == null || userId.isEmpty ? null : userId;
      final owner = _ownerId;
      if (owner != null) {
        _claiming = _claimLegacy(owner);
        await _claiming;
      }
    } finally {
      final waiters = List<Completer<void>>.from(_readyWaiters);
      _readyWaiters.clear();
      for (final waiter in waiters) {
        if (!waiter.isCompleted) waiter.complete();
      }
    }
  }

  Future<Database> _db() {
    final existing = _database;
    if (existing != null && existing.isOpen) return Future.value(existing);
    final pending = _opening;
    if (pending != null) return pending;
    final opening = _open();
    _opening = opening;
    return opening;
  }

  Future<Database> _ready() async {
    final database = await _db();
    final claiming = _claiming;
    if (claiming != null) await claiming;
    return database;
  }

  Future<Database> _open() async {
    try {
      final factory = _factory ?? databaseFactory;
      final path =
          _path ??
          '${await getDatabasesPath()}${Platform.pathSeparator}iuqt_chat.db';
      final opened = await factory.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: 3,
          onCreate: _create,
          onUpgrade: _upgrade,
        ),
      );
      _database = opened;
      return opened;
    } finally {
      _opening = null;
    }
  }

  Future<void> close() async {
    final database = _database;
    _database = null;
    await database?.close();
  }

  Future<void> _claimLegacy(String ownerId) async {
    final db = await _db();
    await db.transaction((txn) async {
      for (final table in [
        'conversations',
        'messages',
        'thread_cursors',
        'groups',
        'outbox',
      ]) {
        await txn.update(
          table,
          {'owner_id': ownerId},
          where: 'owner_id IS NULL OR owner_id = ?',
          whereArgs: [''],
        );
      }
    });
  }

  Future<void> clear() async {
    final owner = _ownerId;
    if (owner == null) return;
    final db = await _ready();
    await db.transaction((txn) async {
      for (final table in [
        'conversations',
        'messages',
        'thread_cursors',
        'groups',
        'outbox',
        'media_cache',
      ]) {
        await txn.delete(table, where: 'owner_id = ?', whereArgs: [owner]);
      }
    });
  }

  Future<List<ConversationSummary>> conversations() async {
    final owner = _ownerId;
    if (owner == null) return const [];
    final db = await _ready();
    final rows = await db.query(
      'conversations',
      where: 'owner_id = ?',
      whereArgs: [owner],
      orderBy: 'sort_at DESC',
    );
    return [
      for (final row in rows)
        ConversationSummary.fromJson(
          jsonDecode(row['payload']! as String) as Map<String, dynamic>,
        ),
    ];
  }

  Future<ConversationSummary> _keepPreviewStatus(
    DatabaseExecutor txn,
    String owner,
    ConversationSummary item,
  ) async {
    final rows = await txn.query(
      'conversations',
      where: 'owner_id = ? AND conversation_id = ?',
      whereArgs: [owner, item.conversationId],
      limit: 1,
    );
    if (rows.isEmpty) return item;
    final previous = ConversationSummary.fromJson(
      jsonDecode(rows.first['payload']! as String) as Map<String, dynamic>,
    );
    final last = previous.lastMessage;
    final incoming = item.lastMessage;
    final callIsNewer =
        last != null &&
        last.messageType == 'call' &&
        last.createdAt != null &&
        (incoming == null ||
            incoming.createdAt == null ||
            last.createdAt!.isAfter(incoming.createdAt!));
    final ConversationSummary merged;
    if (callIsNewer) {
      merged = item.copyWith(lastMessage: last);
    } else if (incoming == null ||
        (incoming.status != null && incoming.status!.isNotEmpty)) {
      merged = item;
    } else if (last == null ||
        last.messageId != incoming.messageId ||
        last.status == null) {
      merged = item;
    } else {
      merged = item.copyWith(lastMessage: incoming.copyWith(status: last.status));
    }
    return _applyLocal(previous, merged);
  }

  ConversationSummary _applyLocal(
    ConversationSummary previous,
    ConversationSummary item,
  ) {
    final cleared = item.carriesLocalFlags
        ? item.localClearedAt
        : previous.localClearedAt;
    final pinId = item.carriesLocalFlags
        ? item.localPinnedMessageId
        : previous.localPinnedMessageId;
    final pinText = item.carriesLocalFlags
        ? item.localPinnedPreview
        : previous.localPinnedPreview;
    final hidden = item.carriesLocalFlags
        ? item.localHiddenMessageIds
        : previous.localHiddenMessageIds;
    final pins = item.carriesServerPins ? item.serverPins : previous.serverPins;
    final at = item.lastMessage?.createdAt;
    final hidePreview = cleared != null && (at == null || !at.isAfter(cleared));
    return item.copyWith(
      carriesLocalFlags: true,
      localClearedAt: cleared,
      localPinnedMessageId: pinId,
      localPinnedPreview: pinText,
      clearLocalPin: pinId == null,
      localHiddenMessageIds: hidden,
      serverPins: pins,
      carriesServerPins: true,
      clearLastMessage: hidePreview,
    );
  }

  Future<void> clearHistory(String conversationId) async {
    final owner = _ownerId;
    if (owner == null) return;
    final cutoff = DateTime.now().toUtc();
    final db = await _ready();
    final cached = await db.query(
      'media_cache',
      columns: ['local_path', 'thumbnail_path'],
      where: 'owner_id = ? AND conversation_id = ?',
      whereArgs: [owner, conversationId],
    );
    await db.transaction((txn) async {
      await txn.delete(
        'messages',
        where: 'owner_id = ? AND conversation_id = ?',
        whereArgs: [owner, conversationId],
      );
      await txn.delete(
        'outbox',
        where: 'owner_id = ? AND conversation_id = ?',
        whereArgs: [owner, conversationId],
      );
      await txn.delete(
        'media_cache',
        where: 'owner_id = ? AND conversation_id = ?',
        whereArgs: [owner, conversationId],
      );
      final rows = await txn.query(
        'conversations',
        where: 'owner_id = ? AND conversation_id = ?',
        whereArgs: [owner, conversationId],
        limit: 1,
      );
      if (rows.isEmpty) return;
      final summary = ConversationSummary.fromJson(
        jsonDecode(rows.first['payload']! as String) as Map<String, dynamic>,
      );
      final cleared = summary.copyWith(
        carriesLocalFlags: true,
        localClearedAt: cutoff,
        clearLastMessage: true,
        clearLocalPin: true,
        localHiddenMessageIds: const [],
      );
      await txn.update(
        'conversations',
        {
          'sort_at': '',
          'payload': jsonEncode(cleared.toJson()),
        },
        where: 'owner_id = ? AND conversation_id = ?',
        whereArgs: [owner, conversationId],
      );
    });
    for (final row in cached) {
      await _dropFileIfUnused(db, owner, conversationId, row['local_path']);
      await _dropFileIfUnused(db, owner, conversationId, row['thumbnail_path']);
    }
    await saveCursor(conversationId, nextCursor: null, hasMore: false);
  }

  Future<void> hideMessage(String conversationId, String messageId) async {
    final owner = _ownerId;
    if (owner == null || messageId.isEmpty) return;
    final db = await _ready();
    var droppedPreview = false;
    await db.transaction((txn) async {
      await txn.delete(
        'messages',
        where: 'owner_id = ? AND message_id = ?',
        whereArgs: [owner, messageId],
      );
      await txn.delete(
        'outbox',
        where: 'owner_id = ? AND local_id = ?',
        whereArgs: [owner, messageId],
      );
      final rows = await txn.query(
        'conversations',
        where: 'owner_id = ? AND conversation_id = ?',
        whereArgs: [owner, conversationId],
        limit: 1,
      );
      if (rows.isEmpty) return;
      final summary = ConversationSummary.fromJson(
        jsonDecode(rows.first['payload']! as String) as Map<String, dynamic>,
      );
      final hidden = {
        ...summary.localHiddenMessageIds,
        messageId,
      }.toList();
      final dropPin = summary.localPinnedMessageId == messageId;
      droppedPreview = summary.lastMessage?.messageId == messageId;
      final next = summary.copyWith(
        carriesLocalFlags: true,
        localHiddenMessageIds: hidden,
        clearLocalPin: dropPin,
        clearLastMessage: droppedPreview,
      );
      await txn.update(
        'conversations',
        {'payload': jsonEncode(next.toJson())},
        where: 'owner_id = ? AND conversation_id = ?',
        whereArgs: [owner, conversationId],
      );
    });
    if (!droppedPreview) return;
    final latest = await latestMessages(conversationId, 1);
    if (latest.isEmpty) return;
    final current = await conversation(conversationId);
    if (current == null) return;
    final message = latest.last;
    await saveConversations([
      current.copyWith(
        carriesLocalFlags: true,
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
          edited: message.edited,
          deleted: message.deleted,
        ),
      ),
    ]);
  }

  /// Updates the text of one saved message and leaves its time and order alone.
  Future<void> patchMessageEdit({
    required String conversationId,
    required String messageId,
    required String content,
    DateTime? editedAt,
  }) async {
    if (conversationId.isEmpty || messageId.isEmpty) return;
    final rows = await conversationMessages(conversationId);
    HistoryMessage? found;
    for (final item in rows) {
      if (item.messageId == messageId) found = item;
    }
    if (found == null) {
      await _patchLastPreview(
        conversationId,
        messageId,
        content: content,
        edited: true,
      );
      return;
    }
    await saveMessages([
      _copyMessage(
        found,
        content: content,
        edited: true,
        editedAt: editedAt ?? found.editedAt ?? DateTime.now().toUtc(),
      ),
    ]);
  }

  /// Raises delivery ticks on saved rows and on the inbox preview.
  Future<void> patchMessageStatus({
    required String conversationId,
    required List<String> messageIds,
    required String status,
  }) async {
    if (conversationId.isEmpty || messageIds.isEmpty) return;
    final ids = messageIds.toSet();
    final rows = await conversationMessages(conversationId);
    final changed = <HistoryMessage>[];
    for (final item in rows) {
      if (!ids.contains(item.messageId)) continue;
      final next = mergeMessageStatus(item.status, status);
      if (next == item.status) continue;
      changed.add(_copyMessage(item, status: next));
    }
    if (changed.isNotEmpty) await saveMessages(changed);
    final summary = await conversation(conversationId);
    final last = summary?.lastMessage;
    if (summary == null || last == null || !ids.contains(last.messageId)) return;
    final next = mergeMessageStatus(last.status ?? '', status);
    if (next == last.status) return;
    await saveConversations([
      summary.copyWith(
        carriesLocalFlags: true,
        lastMessage: last.copyWith(status: next),
      ),
    ]);
  }

  Future<void> patchPresence(
    String userId, {
    required bool online,
    DateTime? lastSeenAt,
  }) async {
    if (userId.isEmpty) return;
    final rows = await conversations();
    final changed = <ConversationSummary>[];
    for (final item in rows) {
      final person = item.participant;
      if (person == null || person.userId != userId) continue;
      changed.add(
        item.copyWith(
          carriesLocalFlags: true,
          participant: person.copyWith(
            online: online,
            lastSeenAt: lastSeenAt,
            clearLastSeen: online,
          ),
        ),
      );
    }
    if (changed.isNotEmpty) await saveConversations(changed);
  }

  Future<List<ConversationSummary>> setPeerCanMessage(
    String userId,
    bool canMessage,
  ) async {
    if (userId.isEmpty) return const [];
    final rows = await conversations();
    final changed = <ConversationSummary>[];
    for (final item in rows) {
      if (item.isGroup || item.participant?.userId != userId) continue;
      if (item.canMessage == canMessage) continue;
      changed.add(
        item.copyWith(carriesLocalFlags: true, canMessage: canMessage),
      );
    }
    if (changed.isNotEmpty) await saveConversations(changed);
    return changed;
  }

  Future<void> _patchLastPreview(
    String conversationId,
    String messageId, {
    String? content,
    bool? edited,
    bool? deleted,
    bool clearContent = false,
  }) async {
    final summary = await conversation(conversationId);
    final last = summary?.lastMessage;
    if (summary == null || last == null || last.messageId != messageId) return;
    await saveConversations([
      summary.copyWith(
        carriesLocalFlags: true,
        lastMessage: last.copyWith(
          content: content,
          edited: edited,
          deleted: deleted,
          clearContent: clearContent,
        ),
      ),
    ]);
  }

  Future<void> tombstoneMessages(
    String conversationId,
    List<String> messageIds,
  ) async {
    if (messageIds.isEmpty) return;
    final ids = messageIds.toSet();
    final rows = await conversationMessages(conversationId);
    final changed = <HistoryMessage>[];
    for (final item in rows) {
      if (ids.contains(item.messageId)) {
        changed.add(
          _copyMessage(
            item,
            content: '',
            url: null,
            mediaId: null,
            localPath: null,
            durationSeconds: null,
            deleted: true,
            clearBody: true,
          ),
        );
      } else if (item.replyToId != null && ids.contains(item.replyToId)) {
        changed.add(_copyMessage(item, replyDeleted: true, clearReply: true));
      }
    }
    if (changed.isNotEmpty) await saveMessages(changed);
    final summary = await conversation(conversationId);
    final last = summary?.lastMessage;
    if (summary != null && last != null && ids.contains(last.messageId)) {
      await saveConversations([
        summary.copyWith(
          carriesLocalFlags: true,
          lastMessage: last.copyWith(content: '', deleted: true, clearContent: true),
        ),
      ]);
    }
  }

  Future<void> patchSender(String userId, MessageSender sender) async {
    final owner = _ownerId;
    if (owner == null || userId.isEmpty) return;
    final db = await _ready();
    final rows = await db.query(
      'messages',
      columns: ['message_id', 'payload'],
      where: 'owner_id = ?',
      whereArgs: [owner],
    );
    final changed = <HistoryMessage>[];
    for (final row in rows) {
      final message = HistoryMessage.fromJson(
        jsonDecode(row['payload']! as String) as Map<String, dynamic>,
      );
      if (message.senderId != userId) continue;
      changed.add(_copyMessage(message, sender: sender));
    }
    if (changed.isNotEmpty) await saveMessages(changed);
  }

  /// Rewrites sender labels for one chat. Used when a group or private alias changes.
  Future<void> patchConversationSenders(
    String conversationId,
    Map<String, MessageSender> named,
  ) async {
    final owner = _ownerId;
    if (owner == null || conversationId.isEmpty || named.isEmpty) return;
    final db = await _ready();
    final rows = await db.query(
      'messages',
      columns: ['payload'],
      where: 'owner_id = ? AND conversation_id = ?',
      whereArgs: [owner, conversationId],
    );
    final changed = <HistoryMessage>[];
    for (final row in rows) {
      final message = HistoryMessage.fromJson(
        jsonDecode(row['payload']! as String) as Map<String, dynamic>,
      );
      final next = named[message.senderId];
      if (next == null) continue;
      final current = message.sender ?? MessageSender(userId: message.senderId);
      final merged = current.copyWith(
        username: next.username,
        displayName: next.displayName,
        nickname: next.nickname,
        clearNickname: next.nickname == null || next.nickname!.isEmpty,
        profileImage: next.profileImage,
      );
      if (merged.displayName == current.displayName &&
          merged.nickname == current.nickname &&
          merged.username == current.username) {
        continue;
      }
      changed.add(_copyMessage(message, sender: merged));
    }
    if (changed.isNotEmpty) await saveMessages(changed);
  }

  Future<void> setPinnedMessage(
    String conversationId, {
    String? messageId,
    String? preview,
  }) async {
    final current = await conversation(conversationId);
    if (current == null) return;
    final next = current.copyWith(
      carriesLocalFlags: true,
      localPinnedMessageId: messageId,
      localPinnedPreview: preview,
      clearLocalPin: messageId == null,
    );
    await saveConversations([next]);
  }

  Future<void> forgetConversation(String conversationId) async {
    await clearThread(conversationId);
    final owner = _ownerId;
    if (owner == null) return;
    final db = await _ready();
    await db.delete(
      'conversations',
      where: 'owner_id = ? AND conversation_id = ?',
      whereArgs: [owner, conversationId],
    );
    await db.delete(
      'thread_cursors',
      where: 'owner_id = ? AND conversation_id = ?',
      whereArgs: [owner, conversationId],
    );
  }

  Future<List<ConversationSummary>> patchParticipant(
    String userId, {
    String? username,
    String? displayName,
    String? profileImage,
    bool clearImage = false,
    String? nickname,
    bool clearNickname = false,
  }) async {
    if (userId.isEmpty) return const [];
    final rows = await conversations();
    final changed = <ConversationSummary>[];
    for (final item in rows) {
      final person = item.participant;
      if (person == null || person.userId != userId) continue;
      changed.add(
        item.copyWith(
          carriesLocalFlags: true,
          participant: person.copyWith(
            username: username,
            displayName: displayName,
            profileImage: profileImage,
            clearImage: clearImage,
            nickname: nickname,
            clearNickname: clearNickname,
          ),
        ),
      );
    }
    if (changed.isNotEmpty) await saveConversations(changed);
    return changed;
  }

  Future<void> clearThread(String conversationId) async {
    final owner = _ownerId;
    if (owner == null) return;
    final db = await _ready();
    await db.transaction((txn) async {
      await txn.delete(
        'messages',
        where: 'owner_id = ? AND conversation_id = ?',
        whereArgs: [owner, conversationId],
      );
      await txn.delete(
        'outbox',
        where: 'owner_id = ? AND conversation_id = ?',
        whereArgs: [owner, conversationId],
      );
      await txn.delete(
        'media_cache',
        where: 'owner_id = ? AND conversation_id = ?',
        whereArgs: [owner, conversationId],
      );
      final rows = await txn.query(
        'conversations',
        where: 'owner_id = ? AND conversation_id = ?',
        whereArgs: [owner, conversationId],
        limit: 1,
      );
      if (rows.isEmpty) return;
      final summary = ConversationSummary.fromJson(
        jsonDecode(rows.first['payload']! as String) as Map<String, dynamic>,
      );
      await txn.update(
        'conversations',
        {'payload': jsonEncode(summary.copyWith(clearLastMessage: true).toJson())},
        where: 'owner_id = ? AND conversation_id = ?',
        whereArgs: [owner, conversationId],
      );
    });
  }

  Future<ConversationSummary?> conversation(String conversationId) async {
    final owner = _ownerId;
    if (owner == null) return null;
    final db = await _ready();
    final rows = await db.query(
      'conversations',
      where: 'owner_id = ? AND conversation_id = ?',
      whereArgs: [owner, conversationId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return ConversationSummary.fromJson(
      jsonDecode(rows.first['payload']! as String) as Map<String, dynamic>,
    );
  }

  Future<void> saveConversations(List<ConversationSummary> items) async {
    final owner = _ownerId;
    if (owner == null || items.isEmpty) return;
    final db = await _ready();
    await db.transaction((txn) async {
      for (final item in items) {
        final kept = await _keepPreviewStatus(txn, owner, item);
        final sort = kept.lastMessage?.createdAt?.toUtc().toIso8601String();
        await txn.insert('conversations', {
          'owner_id': owner,
          'conversation_id': kept.conversationId,
          'sort_at': sort ?? '',
          'payload': jsonEncode(kept.toJson()),
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
    });
  }

  Future<List<HistoryMessage>> conversationMessages(
    String conversationId,
  ) async {
    final owner = _ownerId;
    if (owner == null) return const [];
    final db = await _ready();
    final gate = await _gate(db, owner, conversationId);
    final rows = await db.query(
      'messages',
      where: _visibleWhere(gate),
      whereArgs: _visibleArgs(owner, conversationId, gate),
      orderBy: 'created_at DESC, message_id DESC',
    );
    return _overlayMedia(db, _allowed(_decodeMessages(rows), gate));
  }

  Future<List<HistoryMessage>> latestMessages(
    String conversationId,
    int limit,
  ) async {
    final owner = _ownerId;
    if (owner == null) return const [];
    final db = await _ready();
    final gate = await _gate(db, owner, conversationId);
    final rows = await db.query(
      'messages',
      where: _visibleWhere(gate),
      whereArgs: _visibleArgs(owner, conversationId, gate),
      orderBy: 'created_at DESC, message_id DESC',
      limit: limit * 3,
    );
    final visible = _allowed(_decodeMessages(rows), gate).take(limit).toList();
    final items = await _overlayMedia(db, visible);
    return _chronological(items);
  }

  Future<List<HistoryMessage>> messagesOlderThan(
    String conversationId,
    DateTime createdAt,
    int limit, {
    String? messageId,
  }) async {
    final owner = _ownerId;
    if (owner == null) return const [];
    final db = await _ready();
    final gate = await _gate(db, owner, conversationId);
    final stamp = createdAt.toUtc().toIso8601String();
    final rows = await db.query(
      'messages',
      where:
          '${_visibleWhere(gate)} AND '
          '(created_at < ? OR (created_at = ? AND message_id < ?))',
      whereArgs: [
        ..._visibleArgs(owner, conversationId, gate),
        stamp,
        stamp,
        messageId ?? '',
      ],
      orderBy: 'created_at DESC, message_id DESC',
      limit: limit * 3,
    );
    final visible = _allowed(_decodeMessages(rows), gate).take(limit).toList();
    final items = await _overlayMedia(db, visible);
    return _chronological(items);
  }

  Future<void> saveMessages(List<HistoryMessage> items) async {
    final owner = _ownerId;
    if (owner == null || items.isEmpty) return;
    final db = await _ready();
    await db.transaction((txn) async {
      final gates = <String, _MessageGate>{};
      final held = <String>{};
      for (final item in items) {
        if (item.messageId.isEmpty) continue;
        if (held.add(item.conversationId)) {
          await _holdSyncCursor(txn, owner, item.conversationId);
        }
        final gate = gates[item.conversationId] ??=
            await _gate(txn, owner, item.conversationId);
        if (!gate.allows(item)) continue;
        final merged = await _mergeMessage(txn, owner, item);
        await txn.insert('messages', {
          'owner_id': owner,
          'message_id': merged.messageId,
          'conversation_id': merged.conversationId,
          'created_at': merged.createdAt?.toUtc().toIso8601String() ?? '',
          'payload': jsonEncode(merged.toJson()),
        }, conflictAlgorithm: ConflictAlgorithm.replace);
        await _touchConversation(txn, owner, merged);
        await _touchMedia(txn, owner, merged);
      }
    });
    chatDebug(
      'SAVE local db conversation=${items.first.conversationId} '
      'count=${items.length} '
      'types=${chatTypeSummary(items.map((item) => item.messageType))} '
      'ids=${items.map((item) => item.messageId).join(',')}',
    );
  }

  Future<void> rememberLocalFile({
    required String mediaId,
    required String localPath,
    String? conversationId,
    String? messageId,
    String? mediaType,
    String? remoteUrl,
    int? fileSize,
    int? durationSeconds,
  }) async {
    final owner = _ownerId;
    if (owner == null || mediaId.isEmpty || localPath.isEmpty) return;
    final db = await _ready();
    await db.transaction((txn) async {
      final existing = await txn.query(
        'media_cache',
        where: 'owner_id = ? AND media_id = ?',
        whereArgs: [owner, mediaId],
        limit: 1,
      );
      await txn.insert('media_cache', {
        'owner_id': owner,
        'media_id': mediaId,
        'conversation_id':
            conversationId ??
            (existing.isEmpty ? null : existing.first['conversation_id']),
        'message_id':
            messageId ?? (existing.isEmpty ? null : existing.first['message_id']),
        'media_type':
            mediaType ?? (existing.isEmpty ? null : existing.first['media_type']),
        'remote_url':
            remoteUrl ?? (existing.isEmpty ? null : existing.first['remote_url']),
        'local_path': localPath,
        'thumbnail_path': existing.isEmpty
            ? null
            : existing.first['thumbnail_path'],
        'file_size':
            fileSize ?? (existing.isEmpty ? null : existing.first['file_size']),
        'duration_seconds':
            durationSeconds ??
            (existing.isEmpty ? null : existing.first['duration_seconds']),
        'transfer_status': 'saved',
      }, conflictAlgorithm: ConflictAlgorithm.replace);
      final targetId =
          messageId ??
          (existing.isEmpty ? null : existing.first['message_id'] as String?);
      if (targetId == null || targetId.isEmpty) return;
      final rows = await txn.query(
        'messages',
        where: 'owner_id = ? AND message_id = ?',
        whereArgs: [owner, targetId],
        limit: 1,
      );
      if (rows.isEmpty) return;
      final message = HistoryMessage.fromJson(
        jsonDecode(rows.first['payload']! as String) as Map<String, dynamic>,
      );
      final updated = _copyMessage(message, localPath: localPath);
      await txn.update(
        'messages',
        {'payload': jsonEncode(updated.toJson())},
        where: 'owner_id = ? AND message_id = ?',
        whereArgs: [owner, targetId],
      );
    });
  }

  /// Oldest incoming rows still stored as `sent`, paging past messages that
  /// are already delivered or were sent by this account.
  Future<List<String>> pendingIncomingIds({
    required String conversationId,
    required String userId,
    int limit = 100,
  }) async {
    final owner = _ownerId;
    if (owner == null || conversationId.isEmpty || userId.isEmpty) {
      return const [];
    }
    final db = await _ready();
    final ids = <String>[];
    String? afterStamp;
    String? afterId;
    for (var page = 0; page < 30 && ids.length < limit; page++) {
      final rows = await db.query(
        'messages',
        columns: ['message_id', 'created_at', 'payload'],
        where: afterStamp == null
            ? 'owner_id = ? AND conversation_id = ?'
            : 'owner_id = ? AND conversation_id = ? AND '
                  '(created_at > ? OR (created_at = ? AND message_id > ?))',
        whereArgs: afterStamp == null
            ? [owner, conversationId]
            : [owner, conversationId, afterStamp, afterStamp, afterId ?? ''],
        orderBy: 'created_at ASC, message_id ASC',
        limit: 200,
      );
      if (rows.isEmpty) break;
      for (final row in rows) {
        final id = row['message_id'] as String?;
        final payload = row['payload'];
        if (id == null || id.isEmpty || payload is! String) continue;
        final decoded = jsonDecode(payload);
        if (decoded is! Map) continue;
        if (decoded['sender_id'] == userId) continue;
        if (decoded['status'] != 'sent') continue;
        if (!isServerMessageId(id)) continue;
        if (decoded['message_type'] == 'call') continue;
        ids.add(id);
        if (ids.length >= limit) break;
      }
      afterStamp = rows.last['created_at'] as String?;
      afterId = rows.last['message_id'] as String?;
      if (rows.length < 200) break;
    }
    return ids;
  }

  /// Keeps the forward-sync cursor on the last contiguous saved message.
  /// A later live insert must not move it; only a finished catch-up does.
  Future<void> _holdSyncCursor(
    DatabaseExecutor txn,
    String owner,
    String conversationId,
  ) async {
    if (conversationId.isEmpty ||
        conversationId.startsWith(syncCursorPrefix) ||
        conversationId == inboxCursor) {
      return;
    }
    final key = '$syncCursorPrefix$conversationId';
    final existing = await txn.query(
      'thread_cursors',
      where: 'owner_id = ? AND conversation_id = ?',
      whereArgs: [owner, key],
      limit: 1,
    );
    if (existing.isNotEmpty) return;
    final rows = await txn.query(
      'messages',
      columns: ['payload'],
      where: 'owner_id = ? AND conversation_id = ?',
      whereArgs: [owner, conversationId],
      orderBy: 'created_at DESC, message_id DESC',
      limit: 1,
    );
    if (rows.isEmpty) return;
    final payload = rows.first['payload'];
    if (payload is! String || payload.isEmpty) return;
    final decoded = jsonDecode(payload);
    if (decoded is! Map) return;
    final cursor = decoded['cursor'];
    if (cursor is! String || cursor.isEmpty) return;
    await txn.insert('thread_cursors', {
      'owner_id': owner,
      'conversation_id': key,
      'next_cursor': cursor,
      'has_more': 0,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> enqueueDeliveryAcks({
    required String userId,
    required String conversationId,
    required List<String> messageIds,
  }) async {
    if (userId.isEmpty || conversationId.isEmpty || messageIds.isEmpty) return;
    final db = await _ready();
    await db.transaction((txn) async {
      for (final id in messageIds) {
        if (!isServerMessageId(id)) continue;
        await txn.insert('delivery_acks', {
          'owner_id': userId,
          'conversation_id': conversationId,
          'message_id': id,
        }, conflictAlgorithm: ConflictAlgorithm.ignore);
      }
    });
  }

  Future<Map<String, List<String>>> deliveryAckBatch(
    String userId, {
    int limit = 100,
  }) async {
    if (userId.isEmpty || limit <= 0) return const {};
    final db = await _ready();
    final rows = await db.query(
      'delivery_acks',
      columns: ['conversation_id', 'message_id'],
      where: 'owner_id = ?',
      whereArgs: [userId],
      orderBy: 'conversation_id ASC, message_id ASC',
      limit: limit,
    );
    final grouped = <String, List<String>>{};
    for (final row in rows) {
      final conversationId = row['conversation_id'] as String?;
      final messageId = row['message_id'] as String?;
      if (conversationId == null ||
          conversationId.isEmpty ||
          messageId == null ||
          messageId.isEmpty) {
        continue;
      }
      grouped.putIfAbsent(conversationId, () => []).add(messageId);
    }
    return grouped;
  }

  Future<void> removeDeliveryAcks({
    required String userId,
    required String conversationId,
    required List<String> messageIds,
  }) async {
    if (userId.isEmpty || conversationId.isEmpty || messageIds.isEmpty) return;
    final db = await _ready();
    await db.transaction((txn) async {
      for (final id in messageIds) {
        if (id.isEmpty) continue;
        await txn.delete(
          'delivery_acks',
          where: 'owner_id = ? AND conversation_id = ? AND message_id = ?',
          whereArgs: [userId, conversationId, id],
        );
      }
    });
  }

  Future<ThreadCursor?> readCursor(String conversationId) async {
    final owner = _ownerId;
    if (owner == null) return null;
    final db = await _ready();
    final rows = await db.query(
      'thread_cursors',
      where: 'owner_id = ? AND conversation_id = ?',
      whereArgs: [owner, conversationId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return ThreadCursor(
      nextCursor: rows.first['next_cursor'] as String?,
      hasMore: (rows.first['has_more'] as int? ?? 0) == 1,
    );
  }

  static const inboxCursor = '__inbox__';
  static const syncCursorPrefix = 'sync:';

  Future<void> saveInboxTotal(int total) {
    return saveCursor(inboxCursor, nextCursor: '$total', hasMore: false);
  }

  Future<int?> readInboxTotal() async {
    final cursor = await readCursor(inboxCursor);
    return int.tryParse(cursor?.nextCursor ?? '');
  }

  Future<void> saveCursor(
    String conversationId, {
    required String? nextCursor,
    required bool hasMore,
  }) async {
    final owner = _ownerId;
    if (owner == null) return;
    final db = await _ready();
    await db.insert('thread_cursors', {
      'owner_id': owner,
      'conversation_id': conversationId,
      'next_cursor': nextCursor,
      'has_more': hasMore ? 1 : 0,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> patchGroupProfiles(
    String userId, {
    String? displayName,
    String? username,
    String? profileImage,
  }) async {
    final owner = _ownerId;
    if (owner == null || userId.isEmpty) return;
    final db = await _ready();
    final rows = await db.query(
      'groups',
      where: 'owner_id = ?',
      whereArgs: [owner],
    );
    for (final row in rows) {
      final payload = row['payload'];
      if (payload is! String || payload.isEmpty) continue;
      final group = GroupResponse.fromJson(
        jsonDecode(payload) as Map<String, dynamic>,
      );
      if (!group.members.any((member) => member.userId == userId)) continue;
      await saveGroup(
        group.replaceMembers([
          for (final member in group.members)
            if (member.userId == userId)
              member.withUpdated(
                displayName: displayName,
                username: username,
                profileImage: profileImage,
              )
            else
              member,
        ]),
      );
    }
  }

  Future<void> saveGroup(GroupResponse group) async {
    final owner = _ownerId;
    if (owner == null) return;
    final previous = await this.group(group.id);
    final merged = group.mergeProfiles(previous);
    final db = await _ready();
    await db.insert('groups', {
      'owner_id': owner,
      'conversation_id': merged.id,
      'payload': jsonEncode(merged.toJson()),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<GroupResponse?> group(String conversationId) async {
    final owner = _ownerId;
    if (owner == null) return null;
    final db = await _ready();
    final rows = await db.query(
      'groups',
      where: 'owner_id = ? AND conversation_id = ?',
      whereArgs: [owner, conversationId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return GroupResponse.fromJson(
      jsonDecode(rows.first['payload']! as String) as Map<String, dynamic>,
    );
  }

  Future<void> saveOutbox(ChatMessageItem item) async {
    final owner = _ownerId;
    if (owner == null) return;
    final db = await _ready();
    await db.insert('outbox', {
      'owner_id': owner,
      'local_id': item.id,
      'conversation_id': item.conversationId,
      'payload': jsonEncode(item.toJson()),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<ChatMessageItem>> outbox(String conversationId) async {
    final owner = _ownerId;
    if (owner == null) return const [];
    final db = await _ready();
    final rows = await db.query(
      'outbox',
      where: 'owner_id = ? AND conversation_id = ?',
      whereArgs: [owner, conversationId],
    );
    return [
      for (final row in rows)
        ChatMessageItem.fromJson(
          jsonDecode(row['payload']! as String) as Map<String, dynamic>,
        ),
    ];
  }

  Future<void> removeOutbox(String localId) async {
    final owner = _ownerId;
    if (owner == null) return;
    final db = await _ready();
    await db.delete(
      'outbox',
      where: 'owner_id = ? AND local_id = ?',
      whereArgs: [owner, localId],
    );
  }

  Future<HistoryMessage> _mergeMessage(
    DatabaseExecutor txn,
    String owner,
    HistoryMessage incoming,
  ) async {
    final rows = await txn.query(
      'messages',
      where: 'message_id = ? AND (owner_id = ? OR owner_id IS NULL OR owner_id = ?)',
      whereArgs: [incoming.messageId, owner, ''],
      limit: 1,
    );
    if (rows.isEmpty) return incoming;
    final rowOwner = rows.first['owner_id'] as String?;
    if (rowOwner != null && rowOwner.isNotEmpty && rowOwner != owner) {
      return incoming;
    }
    final current = HistoryMessage.fromJson(
      jsonDecode(rows.first['payload']! as String) as Map<String, dynamic>,
    );
    return _copyMessage(
      incoming,
      status: mergeMessageStatus(current.status, incoming.status),
      content: incoming.deleted
          ? incoming.content
          : (incoming.content ?? current.content),
      url: incoming.deleted ? null : (_filled(incoming.url) ?? current.url),
      mediaId: incoming.deleted
          ? null
          : (_filled(incoming.mediaId) ?? current.mediaId),
      localPath: incoming.deleted
          ? null
          : (_filled(incoming.localPath) ?? current.localPath),
      durationSeconds: incoming.deleted
          ? null
          : (incoming.durationSeconds ?? current.durationSeconds),
      sender: incoming.sender ?? current.sender,
      createdAt: incoming.createdAt ?? current.createdAt,
      cursor: _filled(incoming.cursor) ?? current.cursor,
      replyToId: _filled(incoming.replyToId) ?? current.replyToId,
      replyPreview: incoming.replyDeleted
          ? null
          : (_filled(incoming.replyPreview) ?? current.replyPreview),
      replyType: _filled(incoming.replyType) ?? current.replyType,
      replyDeleted: incoming.replyDeleted || current.replyDeleted,
      edited: incoming.edited || current.edited,
      editedAt: incoming.editedAt ?? current.editedAt,
      deleted: incoming.deleted || current.deleted,
    );
  }

  Future<void> _touchConversation(
    DatabaseExecutor txn,
    String owner,
    HistoryMessage message,
  ) async {
    final rows = await txn.query(
      'conversations',
      where: 'owner_id = ? AND conversation_id = ?',
      whereArgs: [owner, message.conversationId],
      limit: 1,
    );
    if (rows.isEmpty) return;
    final summary = ConversationSummary.fromJson(
      jsonDecode(rows.first['payload']! as String) as Map<String, dynamic>,
    );
    final last = summary.lastMessage;
    final incomingAt = message.createdAt;
    final lastAt = last?.createdAt;
    final same = last?.messageId == message.messageId;
    final newer =
        last == null ||
        (incomingAt != null && (lastAt == null || incomingAt.isAfter(lastAt)));
    if (!same && !newer) return;
    final updated = summary.copyWith(
      lastMessage: LastMessagePreview(
        messageId: message.messageId,
        messageType: message.messageType,
        senderId: message.senderId,
        content: message.content,
        sender: message.sender,
        createdAt: message.createdAt,
        mediaId: message.deleted ? null : message.mediaId,
        durationSeconds: message.deleted ? null : message.durationSeconds,
        status: message.status,
        edited: message.edited,
        deleted: message.deleted,
      ),
    );
    await txn.update(
      'conversations',
      {
        'sort_at': message.createdAt?.toUtc().toIso8601String() ?? '',
        'payload': jsonEncode(updated.toJson()),
      },
      where: 'owner_id = ? AND conversation_id = ?',
      whereArgs: [owner, message.conversationId],
    );
  }

  Future<void> _touchMedia(
    DatabaseExecutor txn,
    String owner,
    HistoryMessage message,
  ) async {
    final mediaId = message.mediaId;
    if (mediaId == null || mediaId.isEmpty) return;
    final existing = await txn.query(
      'media_cache',
      where: 'owner_id = ? AND media_id = ?',
      whereArgs: [owner, mediaId],
      limit: 1,
    );
    final previous = existing.isEmpty ? null : existing.first;
    await txn.insert('media_cache', {
      'owner_id': owner,
      'media_id': mediaId,
      'conversation_id': message.conversationId,
      'message_id': message.messageId,
      'media_type': message.messageType,
      'remote_url': _filled(message.url) ?? previous?['remote_url'],
      'local_path': _filled(message.localPath) ?? previous?['local_path'],
      'thumbnail_path': previous?['thumbnail_path'],
      'file_size': previous?['file_size'],
      'duration_seconds': message.durationSeconds ?? previous?['duration_seconds'],
      'transfer_status': _filled(message.localPath) == null
          ? (previous?['transfer_status'] ?? 'remote')
          : 'saved',
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<HistoryMessage>> _overlayMedia(
    DatabaseExecutor db,
    List<HistoryMessage> items,
  ) async {
    final owner = _ownerId;
    if (owner == null || items.isEmpty) return items;
    final ids = [
      for (final item in items)
        if (item.mediaId != null && item.mediaId!.isNotEmpty) item.mediaId!,
    ];
    if (ids.isEmpty) return items;
    final marks = List.filled(ids.length, '?').join(',');
    final rows = await db.query(
      'media_cache',
      where: 'owner_id = ? AND media_id IN ($marks)',
      whereArgs: [owner, ...ids],
    );
    final paths = <String, String>{
      for (final row in rows)
        if (row['local_path'] is String && (row['local_path'] as String).isNotEmpty)
          row['media_id']! as String: row['local_path']! as String,
    };
    return [
      for (final item in items)
        if (_filled(item.localPath) == null && paths[item.mediaId] != null)
          _copyMessage(item, localPath: paths[item.mediaId])
        else
          item,
    ];
  }

  Future<void> saveServerPins(
    String conversationId,
    List<PinnedMessage> pins,
  ) async {
    final current = await conversation(conversationId);
    if (current == null) return;
    await saveConversations([
      current.copyWith(serverPins: pins, carriesServerPins: true),
    ]);
  }

  Future<List<HistoryMessage>> searchLocal(
    String conversationId, {
    String query = '',
    DateTime? from,
    DateTime? to,
  }) async {
    final rows = await conversationMessages(conversationId);
    final needle = query.trim().toLowerCase();
    final hits = <HistoryMessage>[
      for (final item in rows)
        if (!item.deleted && _searchHit(item, needle, from, to)) item,
    ];
    hits.sort((a, b) {
      final left = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final right = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      return right.compareTo(left);
    });
    return hits;
  }

  Future<String?> localPathFor(String mediaId) async {
    final owner = _ownerId;
    if (owner == null || mediaId.isEmpty) return null;
    final db = await _ready();
    final rows = await db.query(
      'media_cache',
      columns: ['local_path'],
      where: 'owner_id = ? AND media_id = ?',
      whereArgs: [owner, mediaId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final path = rows.first['local_path'] as String?;
    if (path == null || path.isEmpty || !File(path).existsSync()) return null;
    return path;
  }

  /// Drops downloaded files for one chat. Message rows and remote ids stay.
  Future<void> clearCachedFiles(String conversationId) async {
    final owner = _ownerId;
    if (owner == null) return;
    final db = await _ready();
    final rows = await db.query(
      'media_cache',
      where: 'owner_id = ? AND conversation_id = ?',
      whereArgs: [owner, conversationId],
    );
    for (final row in rows) {
      final status = row['transfer_status'] as String?;
      final messageId = row['message_id'] as String?;
      if (status == 'uploading' || (messageId?.startsWith('local-') ?? false)) {
        continue;
      }
      final mediaId = row['media_id'] as String?;
      await _dropFileIfUnused(db, owner, conversationId, row['local_path']);
      await _dropFileIfUnused(db, owner, conversationId, row['thumbnail_path']);
      if (mediaId == null) continue;
      await db.update(
        'media_cache',
        {'local_path': null, 'thumbnail_path': null, 'transfer_status': 'remote'},
        where: 'owner_id = ? AND media_id = ?',
        whereArgs: [owner, mediaId],
      );
    }
    final messages = await conversationMessages(conversationId);
    final wiped = <HistoryMessage>[
      for (final item in messages)
        if (item.localPath != null && !item.messageId.startsWith('local-'))
          _copyMessage(item, clearLocalPath: true),
    ];
    if (wiped.isNotEmpty) await saveMessages(wiped);
  }

  Future<void> _dropFileIfUnused(
    Database db,
    String owner,
    String conversationId,
    Object? pathValue,
  ) async {
    final path = pathValue is String ? pathValue : null;
    if (path == null || path.isEmpty) return;
    final others = await db.query(
      'media_cache',
      columns: ['media_id'],
      where:
          'owner_id = ? AND local_path = ? AND conversation_id IS NOT NULL AND conversation_id != ?',
      whereArgs: [owner, path, conversationId],
      limit: 1,
    );
    if (others.isNotEmpty) return;
    final file = File(path);
    if (file.existsSync()) {
      try {
        await file.delete();
      } catch (_) {}
    }
  }
}

bool _searchHit(
  HistoryMessage item,
  String needle,
  DateTime? from,
  DateTime? to,
) {
  final at = item.createdAt;
  if (from != null && (at == null || at.isBefore(from))) return false;
  if (to != null && (at == null || !at.isBefore(to))) return false;
  if (needle.isEmpty) return from != null || to != null;
  if (item.messageType != 'text') return false;
  return (item.content ?? '').toLowerCase().contains(needle);
}

List<HistoryMessage> _decodeMessages(List<Map<String, Object?>> rows) {
  return [
    for (final row in rows)
      HistoryMessage.fromJson(
        jsonDecode(row['payload']! as String) as Map<String, dynamic>,
      ),
  ];
}

List<HistoryMessage> _chronological(List<HistoryMessage> items) {
  final sorted = [...items]..sort((a, b) {
    final left = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
    final right = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
    final byTime = left.compareTo(right);
    if (byTime != 0) return byTime;
    return a.messageId.compareTo(b.messageId);
  });
  return sorted;
}

HistoryMessage _copyMessage(
  HistoryMessage message, {
  String? status,
  String? content,
  String? url,
  String? mediaId,
  String? localPath,
  int? durationSeconds,
  MessageSender? sender,
  DateTime? createdAt,
  String? cursor,
  String? replyToId,
  String? replyPreview,
  String? replyType,
  bool? replyDeleted,
  bool? edited,
  DateTime? editedAt,
  bool? deleted,
  bool clearBody = false,
  bool clearReply = false,
  bool clearLocalPath = false,
}) {
  return HistoryMessage(
    messageId: message.messageId,
    conversationId: message.conversationId,
    senderId: message.senderId,
    receiverId: message.receiverId,
    sender: sender ?? message.sender,
    messageType: message.messageType,
    content: clearBody ? content : (content ?? message.content),
    status: status ?? message.status,
    createdAt: createdAt ?? message.createdAt,
    cursor: cursor ?? message.cursor,
    mediaId: clearBody ? null : (mediaId ?? message.mediaId),
    url: clearBody ? null : (url ?? message.url),
    durationSeconds: clearBody ? null : (durationSeconds ?? message.durationSeconds),
    localPath: clearBody || clearLocalPath ? null : (localPath ?? message.localPath),
    replyToId: replyToId ?? message.replyToId,
    replyPreview: clearReply ? null : (replyPreview ?? message.replyPreview),
    replyType: replyType ?? message.replyType,
    replyDeleted: replyDeleted ?? message.replyDeleted,
    edited: edited ?? message.edited,
    editedAt: editedAt ?? message.editedAt,
    deleted: deleted ?? message.deleted,
    forwarded: message.forwarded,
    forwardedManyTimes: message.forwardedManyTimes,
    sharedContact: clearBody ? null : message.sharedContact,
  );
}

class _MessageGate {
  const _MessageGate({required this.clearedAt, required this.hidden});

  final DateTime? clearedAt;
  final Set<String> hidden;

  bool allows(HistoryMessage message) {
    if (hidden.contains(message.messageId)) return false;
    final cutoff = clearedAt;
    if (cutoff == null) return true;
    final at = message.createdAt;
    if (at == null) return false;
    return at.isAfter(cutoff);
  }
}

Future<_MessageGate> _gate(
  DatabaseExecutor db,
  String owner,
  String conversationId,
) async {
  final rows = await db.query(
    'conversations',
    where: 'owner_id = ? AND conversation_id = ?',
    whereArgs: [owner, conversationId],
    limit: 1,
  );
  if (rows.isEmpty) return const _MessageGate(clearedAt: null, hidden: {});
  final summary = ConversationSummary.fromJson(
    jsonDecode(rows.first['payload']! as String) as Map<String, dynamic>,
  );
  return _MessageGate(
    clearedAt: summary.localClearedAt,
    hidden: summary.localHiddenMessageIds.toSet(),
  );
}

String _visibleWhere(_MessageGate gate) {
  if (gate.clearedAt == null) return 'owner_id = ? AND conversation_id = ?';
  return 'owner_id = ? AND conversation_id = ? AND created_at > ?';
}

List<Object> _visibleArgs(String owner, String conversationId, _MessageGate gate) {
  if (gate.clearedAt == null) return [owner, conversationId];
  return [owner, conversationId, gate.clearedAt!.toUtc().toIso8601String()];
}

List<HistoryMessage> _allowed(List<HistoryMessage> items, _MessageGate gate) {
  return [for (final item in items) if (gate.allows(item)) item];
}

String? _filled(String? value) {
  if (value == null || value.isEmpty) return null;
  return value;
}

Future<void> _create(Database db, int version) async {
  await db.execute('''
    CREATE TABLE conversations (
      owner_id TEXT NOT NULL,
      conversation_id TEXT NOT NULL,
      sort_at TEXT,
      payload TEXT NOT NULL,
      PRIMARY KEY (owner_id, conversation_id)
    )
  ''');
  await db.execute('''
    CREATE TABLE messages (
      owner_id TEXT NOT NULL,
      message_id TEXT NOT NULL,
      conversation_id TEXT NOT NULL,
      created_at TEXT,
      payload TEXT NOT NULL,
      PRIMARY KEY (owner_id, message_id)
    )
  ''');
  await db.execute('''
    CREATE TABLE thread_cursors (
      owner_id TEXT NOT NULL,
      conversation_id TEXT NOT NULL,
      next_cursor TEXT,
      has_more INTEGER NOT NULL,
      PRIMARY KEY (owner_id, conversation_id)
    )
  ''');
  await db.execute('''
    CREATE TABLE groups (
      owner_id TEXT NOT NULL,
      conversation_id TEXT NOT NULL,
      payload TEXT NOT NULL,
      PRIMARY KEY (owner_id, conversation_id)
    )
  ''');
  await db.execute('''
    CREATE TABLE outbox (
      owner_id TEXT NOT NULL,
      local_id TEXT NOT NULL,
      conversation_id TEXT NOT NULL,
      payload TEXT NOT NULL,
      PRIMARY KEY (owner_id, local_id)
    )
  ''');
  await _createMediaCache(db);
  await _createDeliveryAcks(db);
  await _createIndexes(db);
}

Future<void> _upgrade(Database db, int oldVersion, int newVersion) async {
  if (oldVersion < 2) {
    await db.execute('ALTER TABLE conversations ADD COLUMN owner_id TEXT');
    await db.execute('ALTER TABLE messages ADD COLUMN owner_id TEXT');
    await db.execute('ALTER TABLE thread_cursors ADD COLUMN owner_id TEXT');
    await db.execute('ALTER TABLE groups ADD COLUMN owner_id TEXT');
    await db.execute('ALTER TABLE outbox ADD COLUMN owner_id TEXT');
    await db.execute("UPDATE messages SET created_at = '' WHERE created_at IS NULL");
    await db.execute("UPDATE conversations SET sort_at = '' WHERE sort_at IS NULL");
    await _createMediaCache(db);
    await _createIndexes(db);
  }
  if (oldVersion < 3) await _createDeliveryAcks(db);
}

Future<void> _createDeliveryAcks(Database db) async {
  await db.execute('''
    CREATE TABLE IF NOT EXISTS delivery_acks (
      owner_id TEXT NOT NULL,
      conversation_id TEXT NOT NULL,
      message_id TEXT NOT NULL,
      PRIMARY KEY (owner_id, conversation_id, message_id)
    )
  ''');
}

Future<void> _createMediaCache(Database db) async {
  await db.execute('''
    CREATE TABLE IF NOT EXISTS media_cache (
      owner_id TEXT NOT NULL,
      media_id TEXT NOT NULL,
      conversation_id TEXT,
      message_id TEXT,
      media_type TEXT,
      remote_url TEXT,
      local_path TEXT,
      thumbnail_path TEXT,
      file_size INTEGER,
      duration_seconds INTEGER,
      transfer_status TEXT,
      PRIMARY KEY (owner_id, media_id)
    )
  ''');
}

/// Server message ids are 24 hex characters. Call rows use `call-…`.
bool isServerMessageId(String id) {
  if (id.length != 24) return false;
  for (final unit in id.codeUnits) {
    final hex =
        (unit >= 48 && unit <= 57) ||
        (unit >= 97 && unit <= 102) ||
        (unit >= 65 && unit <= 70);
    if (!hex) return false;
  }
  return true;
}

Future<void> _createIndexes(Database db) async {
  await db.execute(
    'CREATE INDEX IF NOT EXISTS idx_messages_thread '
    'ON messages(owner_id, conversation_id, created_at, message_id)',
  );
  await db.execute(
    'CREATE INDEX IF NOT EXISTS idx_conversations_owner '
    'ON conversations(owner_id, sort_at)',
  );
  await db.execute(
    'CREATE INDEX IF NOT EXISTS idx_outbox_owner '
    'ON outbox(owner_id, conversation_id)',
  );
}
