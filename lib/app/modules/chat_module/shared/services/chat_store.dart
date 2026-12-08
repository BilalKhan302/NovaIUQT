import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite/sqflite.dart';

import '../chat_debug_log.dart';
import '../../features/conversations/models/conversation_models.dart';
import '../../features/messages/group/models/group_models.dart';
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
  String? _ownerId;

  String? get ownerId => _ownerId;

  Future<void> bindOwner(String? userId) async {
    _ownerId = userId == null || userId.isEmpty ? null : userId;
    final owner = _ownerId;
    if (owner == null) return;
    _claiming = _claimLegacy(owner);
    await _claiming;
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
          version: 2,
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
    if (callIsNewer) return item.copyWith(lastMessage: last);
    if (incoming == null || (incoming.status != null && incoming.status!.isNotEmpty)) {
      return item;
    }
    if (last == null || last.messageId != incoming.messageId || last.status == null) {
      return item;
    }
    return item.copyWith(lastMessage: incoming.copyWith(status: last.status));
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

  Future<List<HistoryMessage>> latestMessages(
    String conversationId,
    int limit,
  ) async {
    final owner = _ownerId;
    if (owner == null) return const [];
    final db = await _ready();
    final rows = await db.query(
      'messages',
      where: 'owner_id = ? AND conversation_id = ?',
      whereArgs: [owner, conversationId],
      orderBy: 'created_at DESC, message_id DESC',
      limit: limit,
    );
    final items = await _overlayMedia(db, _decodeMessages(rows));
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
    final stamp = createdAt.toUtc().toIso8601String();
    final rows = await db.query(
      'messages',
      where:
          'owner_id = ? AND conversation_id = ? AND '
          '(created_at < ? OR (created_at = ? AND message_id < ?))',
      whereArgs: [owner, conversationId, stamp, stamp, messageId ?? ''],
      orderBy: 'created_at DESC, message_id DESC',
      limit: limit,
    );
    final items = await _overlayMedia(db, _decodeMessages(rows));
    return _chronological(items);
  }

  Future<void> saveMessages(List<HistoryMessage> items) async {
    final owner = _ownerId;
    if (owner == null || items.isEmpty) return;
    final db = await _ready();
    await db.transaction((txn) async {
      for (final item in items) {
        if (item.messageId.isEmpty) continue;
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

  Future<void> saveGroup(GroupResponse group) async {
    final owner = _ownerId;
    if (owner == null) return;
    final db = await _ready();
    await db.insert('groups', {
      'owner_id': owner,
      'conversation_id': group.id,
      'payload': jsonEncode(group.toJson()),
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
      content: incoming.content ?? current.content,
      url: _filled(incoming.url) ?? current.url,
      mediaId: _filled(incoming.mediaId) ?? current.mediaId,
      localPath: _filled(incoming.localPath) ?? current.localPath,
      durationSeconds: incoming.durationSeconds ?? current.durationSeconds,
      sender: incoming.sender ?? current.sender,
      createdAt: incoming.createdAt ?? current.createdAt,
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
        incomingAt == null ||
        lastAt == null ||
        incomingAt.isAfter(lastAt);
    if (!same && !newer) return;
    final updated = summary.copyWith(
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
}) {
  return HistoryMessage(
    messageId: message.messageId,
    conversationId: message.conversationId,
    senderId: message.senderId,
    receiverId: message.receiverId,
    sender: sender ?? message.sender,
    messageType: message.messageType,
    content: content ?? message.content,
    status: status ?? message.status,
    createdAt: createdAt ?? message.createdAt,
    cursor: message.cursor,
    mediaId: mediaId ?? message.mediaId,
    url: url ?? message.url,
    durationSeconds: durationSeconds ?? message.durationSeconds,
    localPath: localPath ?? message.localPath,
  );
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
