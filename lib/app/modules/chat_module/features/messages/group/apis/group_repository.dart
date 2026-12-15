import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:iuqt/app/core/network/network.dart';
import '../models/group_models.dart';
import 'group_api.dart';

final groupRepositoryProvider = Provider<GroupRepository>((ref) {
  return GroupRepository(ref.watch(groupApiProvider));
});

class GroupRepository {
  GroupRepository(this._api);

  final GroupApi _api;

  Future<GroupResponse> create({
    required String name,
    required List<String> memberIds,
    String? description,
    String? imageMediaId,
  }) {
    return guardApi(
      () => _api.create(
        CreateGroupRequest(
          name: name,
          memberIds: memberIds,
          description: description,
          imageMediaId: imageMediaId,
        ),
      ),
    );
  }

  Future<GroupResponse> get(String conversationId) {
    return guardApi(() => _api.get(conversationId));
  }

  Future<GroupResponse> update(
    String conversationId,
    UpdateGroupRequest request,
  ) {
    return guardApi(() => _api.update(conversationId, request));
  }

  Future<GroupResponse> setNickname(String conversationId, String nickname) {
    return guardApi(() => _api.setNickname(conversationId, nickname));
  }

  Future<GroupResponse> addMembers(
    String conversationId,
    List<String> memberIds,
  ) {
    return guardApi(
      () => _api.addMembers(
        conversationId,
        AddMembersRequest(memberIds: memberIds),
      ),
    );
  }

  Future<GroupResponse> removeMember(String conversationId, String userId) {
    return guardApi(() => _api.removeMember(conversationId, userId));
  }

  Future<GroupResponse> join(String conversationId) {
    return guardApi(() => _api.join(conversationId));
  }

  Future<GroupResponse> leave(String conversationId) {
    return guardApi(() => _api.leave(conversationId));
  }

  Future<GroupResponse> setRole(
    String conversationId,
    String userId,
    String role,
  ) {
    return guardApi(
      () => _api.setRole(
        conversationId,
        userId,
        SetMemberRoleRequest(role: role),
      ),
    );
  }
}
