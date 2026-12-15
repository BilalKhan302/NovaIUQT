import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../../core/errors/app_failure.dart';
import '../../session/viewmodels/session_controller.dart';
import '../apis/profile_repository.dart';
import '../models/profile_models.dart';

enum ProfileAction { none, checkUsername, save }

class ProfileFormState {
  const ProfileFormState({
    this.action = ProfileAction.none,
    this.failure,
    this.usernameCheck,
  });

  final ProfileAction action;
  final AppFailure? failure;
  final UsernameCheckResponse? usernameCheck;

  bool get isBusy => action != ProfileAction.none;

  ProfileFormState copyWith({
    ProfileAction? action,
    AppFailure? failure,
    UsernameCheckResponse? usernameCheck,
    bool clearFailure = false,
  }) {
    return ProfileFormState(
      action: action ?? this.action,
      failure: clearFailure ? null : (failure ?? this.failure),
      usernameCheck: usernameCheck ?? this.usernameCheck,
    );
  }
}

final profileFormProvider =
    NotifierProvider<ProfileFormController, ProfileFormState>(
      ProfileFormController.new,
    );

class ProfileFormController extends Notifier<ProfileFormState> {
  @override
  ProfileFormState build() => const ProfileFormState();

  Future<void> checkUsername(String username) async {
    if (state.isBusy) return;
    state = state.copyWith(
      action: ProfileAction.checkUsername,
      clearFailure: true,
    );
    try {
      final result = await ref
          .read(profileRepositoryProvider)
          .checkUsername(username.trim().toLowerCase());
      if (!ref.mounted) return;
      state = ProfileFormState(usernameCheck: result);
    } on AppFailure catch (failure) {
      if (!ref.mounted) return;
      state = state.copyWith(action: ProfileAction.none, failure: failure);
    }
  }

  Future<bool> saveAvatar(String path, String filename) async {
    if (state.isBusy) return false;
    state = state.copyWith(action: ProfileAction.save, clearFailure: true);
    try {
      final profile = await ref
          .read(profileRepositoryProvider)
          .updateAvatar(path, filename);
      if (!ref.mounted) return true;
      ref.read(sessionProvider.notifier).applyProfile(profile);
      state = const ProfileFormState();
      return true;
    } on AppFailure catch (failure) {
      if (!ref.mounted) return false;
      state = state.copyWith(action: ProfileAction.none, failure: failure);
      return false;
    }
  }

  Future<bool> save(UpdateProfileRequest request) async {
    if (state.isBusy) return false;
    state = state.copyWith(action: ProfileAction.save, clearFailure: true);
    try {
      final profile = await ref.read(profileRepositoryProvider).update(request);
      if (!ref.mounted) return true;
      ref.read(sessionProvider.notifier).applyProfile(profile);
      state = const ProfileFormState();
      return true;
    } on AppFailure catch (failure) {
      if (!ref.mounted) return false;
      state = state.copyWith(action: ProfileAction.none, failure: failure);
      return false;
    }
  }
}
