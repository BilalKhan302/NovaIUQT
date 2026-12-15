import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:iuqt/app/core/constants/api_paths.dart';
import 'package:iuqt/app/core/network/network.dart';
import '../models/group_models.dart';

final groupApiProvider = Provider<GroupApi>(
  (ref) => GroupApi(ref.watch(dioProvider)),
);

class GroupApi {
  GroupApi(this._dio);

  final Dio _dio;

  Future<GroupResponse> create(CreateGroupRequest request) async {
    final response = await _dio.post<Map<String, dynamic>>(
      ApiPaths.groups,
      data: request.toJson(),
    );
    return GroupResponse.fromJson(response.data ?? {});
  }

  Future<GroupResponse> get(String conversationId) async {
    final response = await _dio.get<Map<String, dynamic>>(
      ApiPaths.group(conversationId),
    );
    return GroupResponse.fromJson(response.data ?? {});
  }

  Future<GroupResponse> update(
    String conversationId,
    UpdateGroupRequest request,
  ) async {
    final response = await _dio.patch<Map<String, dynamic>>(
      ApiPaths.group(conversationId),
      data: request.toJson(),
    );
    return GroupResponse.fromJson(response.data ?? {});
  }

  Future<GroupResponse> setNickname(String conversationId, String nickname) async {
    final response = await _dio.put<Map<String, dynamic>>(
      ApiPaths.groupNickname(conversationId),
      data: {'nickname': nickname.trim()},
    );
    return GroupResponse.fromJson(response.data ?? {});
  }

  Future<GroupResponse> addMembers(
    String conversationId,
    AddMembersRequest request,
  ) async {
    final response = await _dio.post<Map<String, dynamic>>(
      ApiPaths.groupMembers(conversationId),
      data: request.toJson(),
    );
    return GroupResponse.fromJson(response.data ?? {});
  }

  Future<GroupResponse> removeMember(
    String conversationId,
    String userId,
  ) async {
    final response = await _dio.delete<Map<String, dynamic>>(
      ApiPaths.groupMember(conversationId, userId),
    );
    return GroupResponse.fromJson(response.data ?? {});
  }

  Future<GroupResponse> join(String conversationId) async {
    final response = await _dio.post<Map<String, dynamic>>(
      ApiPaths.groupJoin(conversationId),
    );
    return GroupResponse.fromJson(response.data ?? {});
  }

  Future<GroupResponse> leave(String conversationId) async {
    final response = await _dio.post<Map<String, dynamic>>(
      ApiPaths.groupLeave(conversationId),
    );
    return GroupResponse.fromJson(response.data ?? {});
  }

  Future<GroupResponse> setRole(
    String conversationId,
    String userId,
    SetMemberRoleRequest request,
  ) async {
    final response = await _dio.post<Map<String, dynamic>>(
      ApiPaths.groupMemberRole(conversationId, userId),
      data: request.toJson(),
    );
    return GroupResponse.fromJson(response.data ?? {});
  }
}
