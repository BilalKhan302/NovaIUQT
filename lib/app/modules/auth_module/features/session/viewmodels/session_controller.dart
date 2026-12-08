import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/errors/app_failure.dart';
import '../../../../../core/network/network.dart';
import '../../../../../core/storage/storage_providers.dart';
import '../../../../../shared/models/user_profile.dart';
import '../apis/auth_repository.dart';
import '../models/auth_models.dart';

enum SessionStatus { signedOut, needsProfile, ready }

class SessionState {
  const SessionState({required this.status, this.profile});

  final SessionStatus status;
  final UserProfile? profile;

  factory SessionState.fromProfile(UserProfile profile) {
    return SessionState(
      status: profile.hasIdentity
          ? SessionStatus.ready
          : SessionStatus.needsProfile,
      profile: profile,
    );
  }
}

final sessionProvider = AsyncNotifierProvider<SessionController, SessionState>(
  SessionController.new,
);

class SessionController extends AsyncNotifier<SessionState> {
  @override
  Future<SessionState> build() async {
    final subscription = ref.read(sessionEventsProvider).onExpired.listen((_) {
      if (!ref.mounted) return;
      state = const AsyncData(SessionState(status: SessionStatus.signedOut));
    });
    ref.onDispose(subscription.cancel);

    final token = await ref.read(secureStorageProvider).readAccessToken();
    if (!ref.mounted) {
      return const SessionState(status: SessionStatus.signedOut);
    }
    if (token == null || token.isEmpty) {
      return const SessionState(status: SessionStatus.signedOut);
    }
    try {
      return await _loadProfile();
    } on AppFailure catch (failure) {
      if (!isAccessTokenRejection(failure) &&
          failure.code != FailureCode.unauthorized) {
        if (failure.code == FailureCode.network ||
            failure.code == FailureCode.timeout) {
          return const SessionState(status: SessionStatus.ready);
        }
      }
      final refreshed = await ref.read(tokenRefresherProvider).refresh();
      if (!ref.mounted) {
        return const SessionState(status: SessionStatus.signedOut);
      }
      if (!refreshed) {
        return const SessionState(status: SessionStatus.signedOut);
      }
      try {
        return await _loadProfile();
      } on AppFailure {
        return const SessionState(status: SessionStatus.signedOut);
      }
    }
  }

  Future<SessionState> _loadProfile() async {
    final profile = await ref.read(authRepositoryProvider).me();
    return SessionState.fromProfile(profile);
  }

  Future<void> establish(LoginVerifyResponse response) async {
    await ref
        .read(secureStorageProvider)
        .saveSession(
          accessToken: response.accessToken,
          refreshToken: response.refreshToken,
          accessTokenExpiresAt: response.accessTokenExpiresAt,
          refreshTokenExpiresAt: response.refreshTokenExpiresAt,
        );
    if (!ref.mounted) return;
    state = AsyncData(SessionState.fromProfile(response.user));
  }

  void applyProfile(UserProfile profile) {
    state = AsyncData(SessionState.fromProfile(profile));
  }

  Future<void> reloadProfile() async {
    final profile = await ref.read(authRepositoryProvider).me();
    if (!ref.mounted) return;
    applyProfile(profile);
  }

  Future<void> logout() async {
    final refresh = await ref.read(secureStorageProvider).readRefreshToken();
    if (refresh != null && refresh.isNotEmpty) {
      try {
        await ref
            .read(authRepositoryProvider)
            .logout(RefreshTokenRequest(refreshToken: refresh));
      } catch (_) {}
    }
    await ref.read(secureStorageProvider).clearSession();
    if (!ref.mounted) return;
    state = const AsyncData(SessionState(status: SessionStatus.signedOut));
  }
}
