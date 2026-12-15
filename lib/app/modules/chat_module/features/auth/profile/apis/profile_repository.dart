import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../../core/network/network.dart';
import '../../../../../../shared/models/user_profile.dart';
import '../models/profile_models.dart';
import 'profile_api.dart';

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  return ProfileRepository(ref.watch(profileApiProvider));
});

class ProfileRepository {
  ProfileRepository(this._api);

  final ProfileApi _api;

  Future<UserProfile> me() => guardApi(_api.me);

  Future<UserProfile> update(UpdateProfileRequest request) {
    return guardApi(() => _api.update(request));
  }

  Future<UserProfile> updateAvatar(String path, String filename) {
    return guardApi(() => _api.updateAvatar(path, filename));
  }

  Future<UsernameCheckResponse> checkUsername(String username) {
    return guardApi(() => _api.checkUsername(username));
  }
}
