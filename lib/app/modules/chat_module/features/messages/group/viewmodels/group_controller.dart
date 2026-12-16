import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:iuqt/app/core/errors/app_failure.dart';
import 'package:iuqt/app/modules/chat_module/features/auth/session/viewmodels/session_controller.dart';
import 'package:iuqt/app/modules/chat_module/features/conversations/models/conversation_models.dart';
import 'package:iuqt/app/modules/chat_module/features/conversations/viewmodels/conversation_list_controller.dart';
import 'package:iuqt/app/modules/chat_module/shared/services/chat_store.dart';
import 'package:iuqt/app/modules/chat_module/shared/models/ws_events.dart';
import 'package:iuqt/app/modules/chat_module/shared/services/chat_socket_service.dart';
import '../group_event.dart';
import '../apis/group_repository.dart';
import '../models/group_models.dart';

class GroupCreateState {
  const GroupCreateState({this.submitting = false, this.failure});

  final bool submitting;
  final AppFailure? failure;
}

final groupCreateProvider = NotifierProvider<GroupCreateController, GroupCreateState>(
  GroupCreateController.new,
);

class GroupCreateController extends Notifier<GroupCreateState> {
  @override
  GroupCreateState build() => const GroupCreateState();

  Future<GroupResponse?> create({
    required String name,
    required List<String> memberIds,
    String? description,
    String? imageMediaId,
  }) async {
    if (state.submitting) return null;
    state = const GroupCreateState(submitting: true);
    try {
      final group = await ref
          .read(groupRepositoryProvider)
          .create(
            name: name,
            memberIds: memberIds,
            description: description,
            imageMediaId: imageMediaId,
          );
      final store = ref.read(chatStoreProvider);
      await store.saveGroup(group);
      final notice = groupCreatedNotice(group);
      await store.saveMessages([notice.toHistory()]);
      final summary = ConversationSummary(
        conversationId: group.id,
        type: 'group',
        name: group.name,
        description: group.description,
        imageMediaId: group.imageMediaId,
        imageUrl: group.imageUrl,
        membersCount: group.members.length,
        myRole: group.myRole,
        unreadCount: 0,
        canMessage: group.canMessage,
        lastMessage: LastMessagePreview(
          messageId: notice.id,
          messageType: 'system',
          senderId: '',
          content: notice.content,
          createdAt: notice.createdAt,
          status: 'sent',
        ),
      );
      await store.saveConversations([summary]);
      if (ref.mounted) {
        ref.read(conversationListProvider.notifier).placeSummary(summary);
      }
      if (!ref.mounted) return group;
      state = const GroupCreateState();
      return group;
    } on AppFailure catch (failure) {
      if (!ref.mounted) return null;
      state = GroupCreateState(failure: failure);
      return null;
    }
  }
}

final groupInfoProvider = AsyncNotifierProvider.autoDispose
    .family<GroupInfoController, GroupResponse, String>(GroupInfoController.new);

class GroupInfoController extends AsyncNotifier<GroupResponse> {
  GroupInfoController(this.conversationId);

  final String conversationId;

  @override
  Future<GroupResponse> build() async {
    final subscription = ref.read(chatSocketControllerProvider).events.listen((event) {
      if (event is UserProfileUpdatedEvent) {
        unawaited(_applyProfile(event));
        return;
      }
      if (event is! GroupChangedEvent) return;
      final group = event.group;
      if (group == null || group.id != conversationId) return;
      unawaited(
        _applyLive(
          groupAfterEvent(
            event,
            state.value?.members ?? GroupNames.membersOf(conversationId),
          ),
        ),
      );
    });
    ref.onDispose(subscription.cancel);
    final store = ref.read(chatStoreProvider);
    final cached = await store.group(conversationId);
    if (cached != null) {
      final named = cached.mergeProfiles(await _knownMembers());
      if (named.membersNamed) {
        GroupNames.remember(conversationId, named.members);
        unawaited(_refresh());
        return named;
      }
    }
    return _fetch();
  }

  Future<GroupResponse> _fetch() async {
    final group = await ref.read(groupRepositoryProvider).get(conversationId);
    await ref.read(chatStoreProvider).saveGroup(group);
    await _syncConversation(group);
    GroupNames.remember(conversationId, group.members);
    return group;
  }

  Future<void> _refresh() async {
    try {
      final group = await _fetch();
      final named = group.mergeProfiles(await _knownMembers());
      GroupNames.remember(conversationId, named.members);
      if (ref.mounted) state = AsyncData(named);
    } catch (_) {}
  }

  Future<GroupResponse> _knownMembers() async {
    final people = <String, GroupMember>{};
    void add(
      String id, {
      String? username,
      String? displayName,
      String? profileImage,
    }) {
      if (id.isEmpty) return;
      final named =
          (displayName != null && displayName.isNotEmpty) ||
          (username != null && username.isNotEmpty);
      if (!named) return;
      final current = people[id];
      people[id] = GroupMember(
        userId: id,
        role: 'member',
        username: username ?? current?.username,
        displayName: displayName ?? current?.displayName,
        profileImage: profileImage ?? current?.profileImage,
      );
    }

    final me = ref.read(sessionProvider).value?.profile;
    if (me != null) {
      add(
        me.id,
        username: me.username,
        displayName: me.displayName,
        profileImage: me.profileImage,
      );
    }
    final summary = await ref.read(chatStoreProvider).conversation(conversationId);
    final last = summary?.lastMessage?.sender;
    if (last != null) {
      add(
        last.userId,
        username: last.username,
        displayName: last.displayName,
        profileImage: last.profileImage,
      );
    }
    final messages = await ref
        .read(chatStoreProvider)
        .latestMessages(conversationId, 80);
    for (final message in messages) {
      final sender = message.sender;
      if (sender == null) continue;
      add(
        sender.userId,
        username: sender.username,
        displayName: sender.displayName,
        profileImage: sender.profileImage,
      );
    }
    return GroupResponse(
      id: conversationId,
      type: 'group',
      name: '',
      members: people.values.toList(),
      participants: const [],
      canMessage: false,
      active: true,
      created: false,
    );
  }

  Future<AppFailure?> updateDetails(UpdateGroupRequest request) {
    return _run(
      () => ref.read(groupRepositoryProvider).update(conversationId, request),
    );
  }

  /// My name inside this group. Empty string clears it. Everyone in the group sees it.
  Future<AppFailure?> setMyNickname(String nickname) {
    return _run(
      () => ref
          .read(groupRepositoryProvider)
          .setNickname(conversationId, nickname.trim()),
    );
  }

  Future<AppFailure?> addMembers(List<String> memberIds) {
    return _run(
      () => ref
          .read(groupRepositoryProvider)
          .addMembers(conversationId, memberIds),
    );
  }

  Future<AppFailure?> removeMember(String userId) {
    return _run(
      () => ref
          .read(groupRepositoryProvider)
          .removeMember(conversationId, userId),
    );
  }

  Future<AppFailure?> setRole(String userId, String role) {
    return _run(
      () => ref
          .read(groupRepositoryProvider)
          .setRole(conversationId, userId, role),
    );
  }

  Future<AppFailure?> join() {
    return _run(() => ref.read(groupRepositoryProvider).join(conversationId));
  }

  Future<AppFailure?> leave() {
    return _run(() => ref.read(groupRepositoryProvider).leave(conversationId));
  }

  Future<AppFailure?> _run(Future<GroupResponse> Function() action) async {
    try {
      final group = await action();
      if (!ref.mounted) return null;
      await ref.read(chatStoreProvider).saveGroup(group);
      if (!ref.mounted) return null;
      await _syncConversation(group);
      if (!ref.mounted) return null;
      GroupNames.remember(conversationId, group.members);
      state = AsyncData(group);
      return null;
    } on AppFailure catch (failure) {
      return failure;
    }
  }

  Future<void> _applyProfile(UserProfileUpdatedEvent event) async {
    final current = state.value;
    if (current == null || event.userId.isEmpty) return;
    if (!current.members.any((member) => member.userId == event.userId)) return;
    final next = current.replaceMembers([
      for (final member in current.members)
        if (member.userId == event.userId)
          member.withUpdated(
            displayName: event.displayName,
            username: event.username,
            profileImage: event.profileImage,
          )
        else
          member,
    ]);
    GroupNames.remember(conversationId, next.members);
    state = AsyncData(next);
  }

  Future<void> _applyLive(GroupResponse group) async {
    await ref.read(chatStoreProvider).saveGroup(group);
    await _syncConversation(group);
    if (!ref.mounted) return;
    final previous = state.value;
    final named = previous == null ? group : group.mergeProfiles(previous);
    GroupNames.remember(conversationId, named.members);
    state = AsyncData(named);
  }

  Future<void> _syncConversation(GroupResponse group) async {
    final store = ref.read(chatStoreProvider);
    final existing = await store.conversation(group.id);
    LastMessagePreview? last = existing?.lastMessage;
    if (last != null) {
      final preview = last;
      for (final member in group.members) {
        if (member.userId != preview.senderId) continue;
        last = preview.copyWith(sender: senderFromMember(member, preview.sender));
        break;
      }
    }
    final imageUrl = group.imageUrl != null && group.imageUrl!.isNotEmpty
        ? group.imageUrl
        : (group.imageMediaId != null && group.imageMediaId!.isNotEmpty
              ? '/api/v1/media/${group.imageMediaId}'
              : existing?.imageUrl);
    final summary =
        existing?.copyWith(
          name: group.name,
          description: group.description,
          imageMediaId: group.imageMediaId,
          imageUrl: imageUrl,
          membersCount: group.members.length,
          myRole: group.myRole,
          canMessage: group.canMessage,
          lastMessage: last,
        ) ??
        ConversationSummary(
          conversationId: group.id,
          type: 'group',
          name: group.name,
          description: group.description,
          imageMediaId: group.imageMediaId,
          imageUrl: imageUrl,
          membersCount: group.members.length,
          myRole: group.myRole,
          unreadCount: 0,
          canMessage: group.canMessage,
        );
    await store.saveConversations([summary]);
    if (!ref.mounted) return;
    ref.read(conversationListProvider.notifier).replaceSummary(summary);
  }
}
