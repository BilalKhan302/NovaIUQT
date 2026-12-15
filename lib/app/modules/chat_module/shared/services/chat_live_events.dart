import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:iuqt/app/modules/chat_module/features/contacts/viewmodels/contacts_controller.dart';
import 'package:iuqt/app/modules/chat_module/features/messages/individual/models/message_models.dart';
import 'package:iuqt/app/modules/chat_module/shared/chat_limits.dart';
import 'package:iuqt/app/modules/chat_module/shared/models/chat_message_item.dart';
import 'package:iuqt/app/modules/chat_module/shared/models/ws_events.dart';
import 'chat_store.dart';

/// Section 7 of the feature API reference.
///
/// Each method writes the socket payload into the local database.
/// Open screens read that same database, so a restart shows the same result.
class ChatLiveEvents {
  ChatLiveEvents(this._ref);

  final Ref _ref;

  ChatStore get _store => _ref.read(chatStoreProvider);

  /// Delete for me removes the rows on this phone.
  /// Delete for everyone keeps a tombstone and marks quotes that pointed at it.
  Future<void> messageDeleted(MessageDeletedEvent event) async {
    if (event.messageIds.isEmpty) return;
    if (event.forEveryone) {
      await _store.tombstoneMessages(event.conversationId, event.messageIds);
      return;
    }
    for (final id in event.messageIds) {
      await _store.hideMessage(event.conversationId, id);
    }
  }

  /// Keep the same message row and replace only its text.
  Future<void> messageEdited(MessageEditedEvent event) async {
    await _store.patchMessageEdit(
      conversationId: event.conversationId,
      messageId: event.messageId,
      content: event.content,
      editedAt: event.editedAt,
    );
  }

  /// The chat was deleted on this account. Drop the local copy.
  Future<void> conversationDeleted(ConversationDeletedEvent event) async {
    if (event.conversationId.isEmpty) return;
    await _store.forgetConversation(event.conversationId);
  }

  /// Public name and photo changed. Patch saved messages and private chats.
  Future<List<String>> profileUpdated(UserProfileUpdatedEvent event) async {
    if (event.userId.isEmpty) return const [];
    final image = event.profileImage;
    await _store.patchSender(
      event.userId,
      MessageSender(
        userId: event.userId,
        username: event.username,
        displayName: event.displayName,
        profileImage: image,
      ),
    );
    final changed = await _store.patchParticipant(
      event.userId,
      username: event.username,
      displayName: event.displayName,
      profileImage: image,
      clearImage: image == null || image.isEmpty,
    );
    return [for (final item in changed) item.conversationId];
  }

  /// Private nickname for one contact. Only this account receives the event.
  Future<List<String>> nicknameUpdated(ContactNicknameUpdatedEvent event) async {
    if (event.userId.isEmpty) return const [];
    final nickname = event.nickname;
    final cleared = nickname == null || nickname.isEmpty;
    final changed = await _store.patchParticipant(
      event.userId,
      nickname: cleared ? null : nickname,
      clearNickname: cleared,
    );
    for (final item in changed) {
      if (item.isGroup) continue;
      final shown = cleared ? item.participant?.displayName : nickname;
      await _store.patchConversationSenders(item.conversationId, {
        event.userId: MessageSender(
          userId: event.userId,
          displayName: (shown != null && shown.isNotEmpty) ? shown : null,
          nickname: cleared ? null : nickname,
        ),
      });
    }
    return [for (final item in changed) item.conversationId];
  }

  /// Friend, request, and block events. Reload friends and requests.
  void friendChanged(FriendLiveEvent event) {
    unawaited(_ref.read(contactsProvider.notifier).refresh());
  }
}

/// Edit is offered only for the sender's own text, inside the server window.
bool canDeleteForEveryone(ChatMessageItem message, String? myId, [DateTime? clock]) {
  if (myId == null || message.senderId != myId) return false;
  if (message.isLocal || message.deleted) return false;
  final created = message.createdAt;
  if (created == null) return false;
  final now = (clock ?? DateTime.now()).toUtc();
  return now.difference(created.toUtc()) <= ChatLimits.editWindow;
}

bool canEditMessage(ChatMessageItem message, String? myId, [DateTime? clock]) {
  if (myId == null || message.senderId != myId) return false;
  if (message.isLocal || message.deleted || message.messageType != 'text') {
    return false;
  }
  final created = message.createdAt;
  if (created == null) return false;
  final now = (clock ?? DateTime.now()).toUtc();
  return now.difference(created.toUtc()) <= ChatLimits.editWindow;
}
