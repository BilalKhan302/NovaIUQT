import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:iuqt/app/core/errors/app_failure.dart';
import 'package:iuqt/app/modules/chat_module/features/conversations/models/conversation_models.dart';
import 'package:iuqt/app/modules/chat_module/shared/services/chat_store.dart';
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
      await store.saveConversations([
        ConversationSummary(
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
        ),
      ]);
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
    final cached = await ref.read(chatStoreProvider).group(conversationId);
    if (cached != null) {
      unawaited(_refresh());
      return cached;
    }
    return _fetch();
  }

  Future<GroupResponse> _fetch() async {
    final group = await ref.read(groupRepositoryProvider).get(conversationId);
    await ref.read(chatStoreProvider).saveGroup(group);
    await _syncConversation(group);
    return group;
  }

  Future<void> _refresh() async {
    try {
      final group = await _fetch();
      if (ref.mounted) state = AsyncData(group);
    } catch (_) {}
  }

  Future<AppFailure?> updateDetails(UpdateGroupRequest request) {
    return _run(
      () => ref.read(groupRepositoryProvider).update(conversationId, request),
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

  Future<AppFailure?> leave() {
    return _run(() => ref.read(groupRepositoryProvider).leave(conversationId));
  }

  Future<AppFailure?> _run(Future<GroupResponse> Function() action) async {
    try {
      final group = await action();
      await ref.read(chatStoreProvider).saveGroup(group);
      await _syncConversation(group);
      if (ref.mounted) state = AsyncData(group);
      return null;
    } on AppFailure catch (failure) {
      return failure;
    }
  }

  Future<void> _syncConversation(GroupResponse group) async {
    final store = ref.read(chatStoreProvider);
    final existing = await store.conversation(group.id);
    final summary =
        existing?.copyWith(
          name: group.name,
          description: group.description,
          imageMediaId: group.imageMediaId,
          imageUrl: group.imageUrl,
          membersCount: group.members.length,
          myRole: group.myRole,
          canMessage: group.canMessage,
        ) ??
        ConversationSummary(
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
        );
    await store.saveConversations([summary]);
  }
}
