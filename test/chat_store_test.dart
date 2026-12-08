import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:iuqt/app/modules/chat_module/features/conversations/models/conversation_models.dart';
import 'package:iuqt/app/modules/chat_module/features/messages/individual/models/message_models.dart';
import 'package:iuqt/app/modules/chat_module/shared/models/chat_message_item.dart';
import 'package:iuqt/app/modules/chat_module/shared/services/chat_store.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory directory;

  setUpAll(() {
    sqfliteFfiInit();
  });

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('iuqt-chat-db-');
  });

  tearDown(() async {
    if (directory.existsSync()) await directory.delete(recursive: true);
  });

  test('status merge keeps read above sent and replaces failed', () {
    expect(mergeMessageStatus('read', 'sent'), 'read');
    expect(mergeMessageStatus('sent', 'delivered'), 'delivered');
    expect(mergeMessageStatus('failed', 'sent'), 'sent');
    expect(mergeMessageStatus('sending', 'read'), 'read');
  });

  test('caches private and group history without duplicates', () async {
    final store = await _store(directory, 'main.db', 'user-a');
    final first = _message('m1', 'c1', 'hello', DateTime.utc(2026, 12, 1, 10));
    final second = _message(
      'm2',
      'g1',
      'photo',
      DateTime.utc(2026, 12, 1, 10, 1),
      type: 'image',
      mediaId: 'media-1',
      url: 'https://example.com/a.jpg',
    );
    await store.saveConversations([
      _conversation('c1', 'private', first),
      _conversation('g1', 'group', second, name: 'Trip'),
    ]);
    await store.saveMessages([first, second, first]);
    final page = await store.latestMessages('c1', 20);
    expect(page.map((item) => item.messageId), ['m1']);
    final again = ChatStore(
      factory: databaseFactoryFfi,
      path: '${directory.path}/main.db',
    );
    await again.bindOwner('user-a');
    expect((await again.latestMessages('c1', 20)).single.content, 'hello');
    expect((await again.conversations()).map((item) => item.conversationId), [
      'g1',
      'c1',
    ]);
    await again.close();
    await store.close();
  });

  test('same message from the socket and the api stays one row', () async {
    final store = await _store(directory, 'sync.db', 'user-a');
    final sent = _message('m1', 'c1', 'hello', DateTime.utc(2026, 12, 1, 10), status: 'sent');
    final read = _message('m1', 'c1', 'hello', DateTime.utc(2026, 12, 1, 10), status: 'read');
    await store.saveMessages([read]);
    await store.saveMessages([sent]);
    final saved = await store.latestMessages('c1', 20);
    expect(saved, hasLength(1));
    expect(saved.single.status, 'read');
    await store.close();
  });

  test('older pages keep equal timestamps in a stable order', () async {
    final store = await _store(directory, 'page.db', 'user-a');
    final stamp = DateTime.utc(2026, 12, 1, 10);
    await store.saveMessages([
      _message('a', 'c1', '1', stamp),
      _message('b', 'c1', '2', stamp),
      _message('c', 'c1', '3', stamp.add(const Duration(seconds: 1))),
    ]);
    final latest = await store.latestMessages('c1', 2);
    expect(latest.map((item) => item.messageId), ['b', 'c']);
    final older = await store.messagesOlderThan(
      'c1',
      latest.first.createdAt!,
      2,
      messageId: latest.first.messageId,
    );
    expect(older.map((item) => item.messageId), ['a']);
    await store.close();
  });

  test('accounts do not see each other and legacy rows are claimed', () async {
    final path = '${directory.path}/legacy.db';
    final legacy = await databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, version) async {
          await db.execute(
            'CREATE TABLE conversations (conversation_id TEXT PRIMARY KEY, sort_at TEXT, payload TEXT NOT NULL)',
          );
          await db.execute(
            'CREATE TABLE messages (message_id TEXT PRIMARY KEY, conversation_id TEXT NOT NULL, created_at TEXT, payload TEXT NOT NULL)',
          );
          await db.execute(
            'CREATE TABLE thread_cursors (conversation_id TEXT PRIMARY KEY, next_cursor TEXT, has_more INTEGER NOT NULL)',
          );
          await db.execute(
            'CREATE TABLE groups (conversation_id TEXT PRIMARY KEY, payload TEXT NOT NULL)',
          );
          await db.execute(
            'CREATE TABLE outbox (local_id TEXT PRIMARY KEY, conversation_id TEXT NOT NULL, payload TEXT NOT NULL)',
          );
        },
      ),
    );
    final message = _message('m1', 'c1', 'kept', DateTime.utc(2026, 12, 2));
    await legacy.insert('messages', {
      'message_id': message.messageId,
      'conversation_id': message.conversationId,
      'created_at': message.createdAt!.toIso8601String(),
      'payload': '{"message_id":"m1","conversation_id":"c1","sender_id":"u","message_type":"text","content":"kept","status":"sent","created_at":"2026-12-02T00:00:00.000Z"}',
    });
    await legacy.close();

    final first = ChatStore(factory: databaseFactoryFfi, path: path);
    await first.bindOwner('user-a');
    expect((await first.latestMessages('c1', 20)).single.content, 'kept');
    await first.close();

    final second = ChatStore(factory: databaseFactoryFfi, path: path);
    await second.bindOwner('user-b');
    expect(await second.latestMessages('c1', 20), isEmpty);
    expect(await second.conversations(), isEmpty);
    await second.saveMessages([
      _message('m2', 'c2', 'mine', DateTime.utc(2026, 12, 3)),
    ]);
    expect((await second.latestMessages('c2', 20)).single.content, 'mine');
    await second.close();

    final returned = ChatStore(factory: databaseFactoryFfi, path: path);
    await returned.bindOwner('user-a');
    expect((await returned.latestMessages('c1', 20)).single.content, 'kept');
    expect(await returned.latestMessages('c2', 20), isEmpty);
    await returned.close();
  });

  test('local media path survives a new store and an outbox send', () async {
    final store = await _store(directory, 'media.db', 'user-a');
    final message = _message(
      'm1',
      'c1',
      '',
      DateTime.utc(2026, 12, 4),
      type: 'audio',
      mediaId: 'audio-1',
      localPath: '${directory.path}/clip.m4a',
    );
    await store.saveMessages([message]);
    await store.saveMessages([
      _message(
        'm1',
        'c1',
        '',
        DateTime.utc(2026, 12, 4),
        type: 'audio',
        mediaId: 'audio-1',
        status: 'delivered',
      ),
    ]);
    final saved = await store.latestMessages('c1', 20);
    expect(saved.single.localPath, '${directory.path}/clip.m4a');
    expect(saved.single.status, 'delivered');
    final pending = ChatMessageItem(
      id: 'local-1',
      conversationId: 'c1',
      senderId: 'me',
      messageType: 'text',
      status: 'sending',
      content: 'pending',
    );
    await store.saveOutbox(pending);
    expect((await store.outbox('c1')).single.status, 'sending');
    await store.removeOutbox('local-1');
    expect(await store.outbox('c1'), isEmpty);
    await store.close();
  });
}

Future<ChatStore> _store(Directory directory, String name, String owner) async {
  final store = ChatStore(
    factory: databaseFactoryFfi,
    path: '${directory.path}/$name',
  );
  await store.bindOwner(owner);
  return store;
}

HistoryMessage _message(
  String id,
  String conversationId,
  String content,
  DateTime createdAt, {
  String type = 'text',
  String status = 'sent',
  String? mediaId,
  String? url,
  String? localPath,
}) {
  return HistoryMessage(
    messageId: id,
    conversationId: conversationId,
    senderId: 'me',
    messageType: type,
    status: status,
    content: content,
    createdAt: createdAt,
    mediaId: mediaId,
    url: url,
    localPath: localPath,
  );
}

ConversationSummary _conversation(
  String id,
  String type,
  HistoryMessage message, {
  String? name,
}) {
  return ConversationSummary(
    conversationId: id,
    type: type,
    unreadCount: 1,
    canMessage: true,
    name: name,
    lastMessage: LastMessagePreview(
      messageId: message.messageId,
      messageType: message.messageType,
      senderId: message.senderId,
      content: message.content,
      createdAt: message.createdAt,
    ),
  );
}
