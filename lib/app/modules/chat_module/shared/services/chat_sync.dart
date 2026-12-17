import 'package:iuqt/app/modules/chat_module/features/conversations/apis/chat_repository.dart';
import 'package:iuqt/app/modules/chat_module/features/messages/individual/models/message_models.dart';
import 'package:iuqt/app/modules/chat_module/shared/chat_limits.dart';

import 'chat_store.dart';

/// Pulls messages the phone does not have yet and merges them into SQLite.
///
/// Old pages stay on the phone. A chat that already has a newest cursor only
/// asks for messages after that cursor. A brand-new chat saves the latest page.
class ChatSync {
  ChatSync(this._repository, this._store);

  final ChatRepository _repository;
  final ChatStore _store;

  static final _inFlight = <String, Future<List<HistoryMessage>>>{};
  static final _syncedAt = <String, DateTime>{};

  /// Drop debounce so resume / reconnect always pull + ACK (needed without VIP).
  static void invalidate([String? conversationId]) {
    if (conversationId == null || conversationId.isEmpty) {
      _syncedAt.clear();
      return;
    }
    _syncedAt.remove(conversationId);
  }

  Future<List<HistoryMessage>> catchUp(
    String conversationId, {
    bool force = false,
  }) {
    final running = _inFlight[conversationId];
    if (running != null) return running;
    if (!force) {
      final synced = _syncedAt[conversationId];
      if (synced != null &&
          DateTime.now().difference(synced) < const Duration(seconds: 20)) {
        return Future.value(const []);
      }
    }
    final task = _catchUp(conversationId);
    _inFlight[conversationId] = task;
    return task.then((value) {
      _syncedAt[conversationId] = DateTime.now();
      return value;
    }).whenComplete(() {
      if (identical(_inFlight[conversationId], task)) {
        _inFlight.remove(conversationId);
      }
    });
  }

  Future<List<HistoryMessage>> _catchUp(String conversationId) async {
    final newest = await _store.latestMessages(conversationId, 1);
    final anchor = newest.isEmpty ? null : newest.last;
    final cursor = anchor?.cursor;
    if (cursor != null && cursor.isNotEmpty) {
      return _after(conversationId, cursor);
    }
    if (anchor == null) {
      final page = await _repository.history(
        conversationId: conversationId,
        limit: ChatLimits.messagePage,
        direction: 'latest',
      );
      await _store.saveMessages(page.items);
      final existing = await _store.readCursor(conversationId);
      if (existing == null) {
        await _store.saveCursor(
          conversationId,
          nextCursor: page.nextCursor,
          hasMore: page.hasMore,
        );
      }
      return page.items;
    }
    return _bridgeGap(conversationId, anchor.messageId);
  }

  /// Messages newer than the newest one already saved.
  Future<List<HistoryMessage>> _after(
    String conversationId,
    String cursor,
  ) async {
    final added = <HistoryMessage>[];
    var bookmark = cursor;
    for (var page = 0; page < 20; page++) {
      final result = await _repository.history(
        conversationId: conversationId,
        limit: ChatLimits.catchUpPage,
        cursor: bookmark,
        direction: 'after',
      );
      if (result.items.isEmpty) break;
      await _store.saveMessages(result.items);
      added.addAll(result.items);
      if (!result.hasMore) break;
      final next = _newestCursor(result.items) ?? result.nextCursor;
      if (next == null || next.isEmpty || next == bookmark) break;
      bookmark = next;
    }
    return added;
  }

  /// Local rows exist but have no server cursor yet. Pull the latest page,
  /// then older pages until they meet the message already on the phone.
  Future<List<HistoryMessage>> _bridgeGap(
    String conversationId,
    String knownId,
  ) async {
    final added = <HistoryMessage>[];
    var page = await _repository.history(
      conversationId: conversationId,
      limit: ChatLimits.catchUpPage,
      direction: 'latest',
    );
    await _store.saveMessages(page.items);
    added.addAll(page.items);
    final existing = await _store.readCursor(conversationId);
    if (existing == null) {
      await _store.saveCursor(
        conversationId,
        nextCursor: page.nextCursor,
        hasMore: page.hasMore,
      );
    }
    for (var step = 0; step < 10 && page.hasMore; step++) {
      if (page.items.any((item) => item.messageId == knownId)) break;
      final oldest = _oldest(page.items);
      final bookmark = oldest?.cursor ?? page.nextCursor;
      if (bookmark == null || bookmark.isEmpty) break;
      page = await _repository.history(
        conversationId: conversationId,
        limit: ChatLimits.catchUpPage,
        cursor: bookmark,
        direction: 'before',
      );
      if (page.items.isEmpty) break;
      await _store.saveMessages(page.items);
      added.addAll(page.items);
    }
    return added;
  }
}

String? _newestCursor(List<HistoryMessage> items) {
  HistoryMessage? newest;
  for (final item in items) {
    final at = item.createdAt;
    final best = newest?.createdAt;
    if (newest == null || (at != null && (best == null || at.isAfter(best)))) {
      newest = item;
    }
  }
  final cursor = newest?.cursor;
  if (cursor == null || cursor.isEmpty) return null;
  return cursor;
}

HistoryMessage? _oldest(List<HistoryMessage> items) {
  HistoryMessage? oldest;
  for (final item in items) {
    final at = item.createdAt;
    final best = oldest?.createdAt;
    if (oldest == null || (at != null && (best == null || at.isBefore(best)))) {
      oldest = item;
    }
  }
  return oldest;
}
