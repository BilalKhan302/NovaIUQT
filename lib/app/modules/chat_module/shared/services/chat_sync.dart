import 'package:iuqt/app/modules/chat_module/features/conversations/apis/chat_repository.dart';
import 'package:iuqt/app/modules/chat_module/features/messages/individual/models/message_models.dart';
import 'package:iuqt/app/modules/chat_module/shared/chat_limits.dart';

import 'chat_store.dart';

/// Pulls messages the phone does not have yet and merges them into SQLite.
///
/// Old pages stay on the phone. Forward sync follows a stored cursor that
/// live inserts do not move. A brand-new chat saves the latest page.
class ChatSync {
  ChatSync(this._repository, this._store);

  final ChatRepository _repository;
  final ChatStore _store;

  static final _inFlight = <String, Future<List<HistoryMessage>>>{};
  static final _syncedAt = <String, DateTime>{};
  static final _partial = <String>{};

  Future<List<HistoryMessage>> catchUp(String conversationId) {
    final running = _inFlight[conversationId];
    if (running != null) return running;
    final task = _guarded(conversationId);
    _inFlight[conversationId] = task;
    return task.whenComplete(() {
      if (identical(_inFlight[conversationId], task)) {
        _inFlight.remove(conversationId);
      }
    });
  }

  Future<List<HistoryMessage>> _guarded(String conversationId) async {
    final marker = await _store.readCursor(_syncKey(conversationId));
    final continuing = marker?.hasMore == true || _partial.contains(conversationId);
    final synced = _syncedAt[conversationId];
    if (!continuing &&
        synced != null &&
        DateTime.now().difference(synced) < const Duration(seconds: 20)) {
      return const [];
    }
    try {
      final value = await _catchUp(conversationId);
      if (_partial.contains(conversationId)) {
        _syncedAt.remove(conversationId);
      } else {
        _syncedAt[conversationId] = DateTime.now();
      }
      return value;
    } catch (_) {
      _syncedAt.remove(conversationId);
      _partial.add(conversationId);
      rethrow;
    }
  }

  Future<List<HistoryMessage>> _catchUp(String conversationId) async {
    final added = <HistoryMessage>[];
    for (var pass = 0; pass < 5; pass++) {
      final walk = await _one(conversationId);
      added.addAll(walk.items);
      if (walk.complete) {
        _partial.remove(conversationId);
        return added;
      }
      _partial.add(conversationId);
    }
    return added;
  }

  Future<_Walk> _one(String conversationId) async {
    final marker = await _store.readCursor(_syncKey(conversationId));
    final cursor = marker?.nextCursor;
    if (cursor != null && cursor.isNotEmpty) {
      return _after(conversationId, cursor);
    }
    final newest = await _store.latestMessages(conversationId, 1);
    final anchor = newest.isEmpty ? null : newest.last;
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
      await _markSync(
        conversationId,
        _newestCursor(page.items),
        complete: true,
      );
      return _Walk(page.items, complete: true);
    }
    final anchorCursor = anchor.cursor;
    if (anchorCursor == null || anchorCursor.isEmpty) {
      final added = await _bridgeGap(conversationId, anchor.messageId);
      final tip = await _store.latestMessages(conversationId, 1);
      final finished = added.length < ChatLimits.catchUpPage * 10;
      await _markSync(
        conversationId,
        tip.isEmpty ? null : tip.last.cursor,
        complete: finished,
      );
      return _Walk(added, complete: finished);
    }
    return _after(conversationId, anchorCursor);
  }

  /// Messages newer than the confirmed sync cursor, not the newest live row.
  Future<_Walk> _after(String conversationId, String cursor) async {
    final added = <HistoryMessage>[];
    var bookmark = cursor;
    for (var page = 0; page < 20; page++) {
      final result = await _repository.history(
        conversationId: conversationId,
        limit: ChatLimits.catchUpPage,
        cursor: bookmark,
        direction: 'after',
      );
      if (result.items.isEmpty) {
        await _markSync(conversationId, bookmark, complete: true);
        return _Walk(added, complete: true);
      }
      await _store.saveMessages(result.items);
      added.addAll(result.items);
      final next = _newestCursor(result.items) ?? result.nextCursor;
      final advanced = next != null && next.isNotEmpty && next != bookmark;
      if (!result.hasMore || !advanced) {
        await _markSync(
          conversationId,
          advanced ? next : bookmark,
          complete: true,
        );
        return _Walk(added, complete: true);
      }
      bookmark = next;
      await _markSync(conversationId, bookmark, complete: false);
      if (page == 19) return _Walk(added, complete: false);
    }
    await _markSync(conversationId, bookmark, complete: false);
    return _Walk(added, complete: false);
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

  Future<void> _markSync(
    String conversationId,
    String? cursor, {
    required bool complete,
  }) async {
    if (complete) {
      _partial.remove(conversationId);
    } else {
      _partial.add(conversationId);
    }
    if (cursor == null || cursor.isEmpty) return;
    await _store.saveCursor(
      _syncKey(conversationId),
      nextCursor: cursor,
      hasMore: !complete,
    );
  }
}

String _syncKey(String conversationId) =>
    '${ChatStore.syncCursorPrefix}$conversationId';

class _Walk {
  const _Walk(this.items, {required this.complete});

  final List<HistoryMessage> items;
  final bool complete;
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
