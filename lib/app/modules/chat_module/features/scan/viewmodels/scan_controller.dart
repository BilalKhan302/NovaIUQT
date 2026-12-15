import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:iuqt/app/core/errors/app_failure.dart';
import 'package:iuqt/app/modules/chat_module/features/auth/session/viewmodels/session_controller.dart';
import 'package:iuqt/app/modules/chat_module/features/contacts/apis/contact_repositories.dart';
import 'package:iuqt/app/modules/chat_module/features/contacts/models/friend_models.dart';
import 'package:iuqt/app/modules/chat_module/features/contacts/models/public_user.dart';
import 'package:iuqt/app/modules/chat_module/features/contacts/viewmodels/contacts_controller.dart';
import 'package:iuqt/app/modules/chat_module/features/conversations/viewmodels/conversation_list_controller.dart';
import 'package:iuqt/app/modules/chat_module/features/messages/group/apis/group_repository.dart';
import 'package:iuqt/app/modules/chat_module/features/messages/group/models/group_models.dart';
import 'package:iuqt/app/modules/chat_module/features/messages/group/viewmodels/group_controller.dart';
import '../models/qr_payload.dart';

class ScanLookup {
  const ScanLookup({
    required this.code,
    this.user,
    this.status,
    this.group,
    this.previewName = '',
    this.previewUsername = '',
    this.previewImage = '',
    this.groupId = '',
    this.joined = false,
    this.mine = false,
    this.invalid = false,
    this.busy = false,
    this.failure,
  });

  final QrCode? code;
  final PublicUser? user;
  final FriendshipStatus? status;
  final GroupResponse? group;
  final String previewName;
  final String previewUsername;
  final String previewImage;
  final String groupId;
  final bool joined;
  final bool mine;
  final bool invalid;
  final bool busy;
  final AppFailure? failure;

  bool get isUser => code is QrUserCode;
  bool get isGroup => code is QrGroupCode;
  bool get isFriend => status?.status == 'friends';

  ScanLookup copyWith({
    PublicUser? user,
    FriendshipStatus? status,
    GroupResponse? group,
    String? previewName,
    String? previewUsername,
    String? previewImage,
    bool? joined,
    bool? busy,
    AppFailure? failure,
    bool clearFailure = false,
  }) {
    return ScanLookup(
      code: code,
      user: user ?? this.user,
      status: status ?? this.status,
      group: group ?? this.group,
      previewName: previewName ?? this.previewName,
      previewUsername: previewUsername ?? this.previewUsername,
      previewImage: previewImage ?? this.previewImage,
      groupId: groupId,
      joined: joined ?? this.joined,
      mine: mine,
      invalid: invalid,
      busy: busy ?? this.busy,
      failure: clearFailure ? null : failure ?? this.failure,
    );
  }
}

final scanLookupProvider = AsyncNotifierProvider.autoDispose
    .family<ScanLookupController, ScanLookup, String>(ScanLookupController.new);

class ScanLookupController extends AsyncNotifier<ScanLookup> {
  ScanLookupController(this.raw);

  final String raw;

  @override
  Future<ScanLookup> build() => _load();

  Future<ScanLookup> _load() async {
    final code = parseQrCode(raw);
    if (code == null) return const ScanLookup(code: null, invalid: true);
    try {
      if (code is QrUserCode) return await _loadUser(code);
      if (code is QrGroupCode) return await _loadGroup(code);
    } on AppFailure catch (failure) {
      final username = code is QrUserCode ? code.username : '';
      return ScanLookup(
        code: code,
        failure: failure,
        previewName: username,
        previewUsername: username,
      );
    }
    return const ScanLookup(code: null, invalid: true);
  }

  Future<ScanLookup> _loadUser(QrUserCode code) async {
    final mine = ref.read(sessionProvider).value?.profile?.username?.toLowerCase();
    if (mine != null && mine == code.username.toLowerCase()) {
      final profile = ref.read(sessionProvider).value?.profile;
      return ScanLookup(
        code: code,
        mine: true,
        previewName: profile?.label ?? code.username,
        previewUsername: code.username,
        previewImage: profile?.profileImage ?? '',
      );
    }
    final user = await ref.read(userRepositoryProvider).searchByUsername(code.username);
    final status = await ref.read(friendRepositoryProvider).status(user.id);
    FriendRelationCache.save(status);
    return ScanLookup(
      code: code,
      user: user,
      status: status,
      previewName: user.label,
      previewUsername: user.username ?? code.username,
      previewImage: user.profileImage ?? '',
    );
  }

  Future<ScanLookup> _loadGroup(QrGroupCode code) async {
    try {
      final group = await ref.read(groupRepositoryProvider).get(code.id);
      final me = ref.read(sessionProvider).value?.profile?.id;
      final joined = group.canMessage && group.members.any((member) => member.userId == me);
      return ScanLookup(
        code: code,
        group: group,
        groupId: group.id,
        joined: joined,
        previewName: group.name.isNotEmpty ? group.name : code.name,
        previewImage: group.imageUrl ?? code.image,
      );
    } on AppFailure {
      return ScanLookup(
        code: code,
        groupId: code.id,
        previewName: code.name,
        previewImage: code.image,
      );
    }
  }

  Future<void> sendRequest() async {
    final current = state.value;
    final user = current?.user;
    if (current == null || user == null || current.busy) return;
    state = AsyncData(current.copyWith(busy: true, clearFailure: true));
    try {
      final request = await ref.read(friendRepositoryProvider).send(user.id);
      ref.read(contactsProvider.notifier).rememberSent(
        SentFriendRequest(
          id: request.id,
          receiverId: user.id,
          username: user.username,
          displayName: user.displayName,
          profileImage: user.profileImage,
          createdAt: request.createdAt ?? DateTime.now(),
        ),
      );
      unawaited(ref.read(contactsProvider.notifier).refreshRequests(force: true));
      final status = await ref.read(friendRepositoryProvider).status(user.id);
      FriendRelationCache.save(status);
      if (!ref.mounted) return;
      state = AsyncData(current.copyWith(busy: false, status: status, clearFailure: true));
    } on AppFailure catch (failure) {
      if (!ref.mounted) return;
      state = AsyncData(current.copyWith(busy: false, failure: failure));
    }
  }

  Future<void> acceptIncoming() async {
    final current = state.value;
    if (current == null || current.busy) return;
    final requestId = current.failure?.requestId ?? current.status?.requestId;
    final user = current.user;
    if (requestId == null || user == null) return;
    state = AsyncData(current.copyWith(busy: true, clearFailure: true));
    try {
      await ref.read(friendRepositoryProvider).accept(requestId);
      final status = await ref.read(friendRepositoryProvider).status(user.id);
      FriendRelationCache.save(status);
      ref.invalidate(contactsProvider);
      if (!ref.mounted) return;
      state = AsyncData(current.copyWith(busy: false, status: status, clearFailure: true));
    } on AppFailure catch (failure) {
      if (!ref.mounted) return;
      state = AsyncData(current.copyWith(busy: false, failure: failure));
    }
  }

  Future<void> joinGroup() async {
    final current = state.value;
    final me = ref.read(sessionProvider).value?.profile?.id;
    if (current == null || me == null || current.groupId.isEmpty || current.busy) return;
    state = AsyncData(current.copyWith(busy: true, clearFailure: true));
    try {
      final group = await ref.read(groupRepositoryProvider).join(current.groupId);
      final joined = group.canMessage && group.members.any((member) => member.userId == me);
      ref.invalidate(conversationListProvider);
      ref.invalidate(groupInfoProvider(group.id));
      if (!ref.mounted) return;
      state = AsyncData(
        current.copyWith(
          busy: false,
          group: group,
          joined: joined,
          previewName: group.name.isNotEmpty ? group.name : current.previewName,
          previewImage: group.imageUrl ?? current.previewImage,
          clearFailure: true,
        ),
      );
    } on AppFailure catch (failure) {
      if (!ref.mounted) return;
      state = AsyncData(current.copyWith(busy: false, failure: failure));
    }
  }
}
