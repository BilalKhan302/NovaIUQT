import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../../core/errors/app_failure.dart';
import '../../../../../../core/network/network.dart';
import '../../../../../../core/storage/storage_providers.dart';
import '../../../../../../shared/models/user_profile.dart';
import '../../../notifications/apis/device_repository.dart';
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

enum SessionNotice { none, replaced }

class SessionNoticeController extends Notifier<SessionNotice> {
  @override
  SessionNotice build() => SessionNotice.none;

  void markReplaced() => state = SessionNotice.replaced;

  void clear() => state = SessionNotice.none;
}

final sessionNoticeProvider =
    NotifierProvider<SessionNoticeController, SessionNotice>(
      SessionNoticeController.new,
    );

class SessionController extends AsyncNotifier<SessionState> {
  var _ending = false;

  @override
  Future<SessionState> build() async {
    final events = ref.read(sessionEventsProvider);
    final expired = events.onExpired.listen((_) {
      unawaited(_clearLocalSession());
    });
    final replaced = events.onReplaced.listen((_) {
      unawaited(_replacedElsewhere());
    });
    ref.onDispose(expired.cancel);
    ref.onDispose(replaced.cancel);

    final token = await ref.read(secureStorageProvider).readAccessToken();
    if (!ref.mounted) {
      return const SessionState(status: SessionStatus.signedOut);
    }
    if (token == null || token.isEmpty) {
      return const SessionState(status: SessionStatus.signedOut);
    }
    final cached = _readCached();
    if (cached != null) {
      unawaited(_refreshCached());
      return SessionState.fromProfile(cached);
    }
    try {
      return await _loadProfile();
    } on AppFailure catch (failure) {
      if (!isAccessTokenRejection(failure) &&
          failure.code != FailureCode.unauthorized) {
        if (failure.code == FailureCode.network ||
            failure.code == FailureCode.timeout) {
          return _cachedOrReady();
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
    await _remember(profile);
    return SessionState.fromProfile(profile);
  }

  UserProfile? _readCached() {
    final json = ref.read(preferencesServiceProvider).cachedProfile;
    if (json == null) return null;
    try {
      return UserProfile.fromJson(json);
    } catch (_) {
      return null;
    }
  }

  SessionState _cachedOrReady() {
    final cached = _readCached();
    if (cached != null) return SessionState.fromProfile(cached);
    return const SessionState(status: SessionStatus.ready);
  }

  Future<void> _remember(UserProfile profile) {
    return ref.read(preferencesServiceProvider).setCachedProfile(profile.toJson());
  }

  Future<void> _refreshCached() async {
    try {
      final profile = await ref.read(authRepositoryProvider).me();
      if (!ref.mounted) return;
      applyProfile(profile);
    } on AppFailure catch (failure) {
      if (!isAccessTokenRejection(failure) &&
          failure.code != FailureCode.unauthorized) {
        return;
      }
      final refreshed = await ref.read(tokenRefresherProvider).refresh();
      if (!ref.mounted) return;
      if (!refreshed) {
        await _clearLocalSession();
        return;
      }
      try {
        final profile = await ref.read(authRepositoryProvider).me();
        if (!ref.mounted) return;
        applyProfile(profile);
      } on AppFailure {
        if (!ref.mounted) return;
        await _clearLocalSession();
      }
    }
  }

  Future<void> establish(LoginVerifyResponse response) async {
    AccessTokenCache.value = response.accessToken;
    await ref
        .read(secureStorageProvider)
        .saveSession(
          accessToken: response.accessToken,
          refreshToken: response.refreshToken,
          accessTokenExpiresAt: response.accessTokenExpiresAt,
          refreshTokenExpiresAt: response.refreshTokenExpiresAt,
          sessionId: response.sessionId,
        );
    await _remember(response.user);
    if (!ref.mounted) return;
    state = AsyncData(SessionState.fromProfile(response.user));
  }

  void applyProfile(UserProfile profile) {
    state = AsyncData(SessionState.fromProfile(profile));
    unawaited(_remember(profile));
  }

  Future<void> reloadProfile() async {
    final profile = await ref.read(authRepositoryProvider).me();
    if (!ref.mounted) return;
    applyProfile(profile);
  }

  Future<void> logout() async {
    try {
      await ref.read(deviceRepositoryProvider).unregister();
    } catch (_) {}
    final refresh = await ref.read(secureStorageProvider).readRefreshToken();
    if (refresh != null && refresh.isNotEmpty) {
      try {
        await ref
            .read(authRepositoryProvider)
            .logout(RefreshTokenRequest(refreshToken: refresh));
      } catch (_) {}
    }
    await _clearLocalSession();
  }

  Future<void> _replacedElsewhere() async {
    if (_ending) return;
    _ending = true;
    ref.read(sessionNoticeProvider.notifier).markReplaced();
    try {
      await ref.read(deviceRepositoryProvider).unregister();
    } catch (_) {}
    await _clearLocalSession();
    _ending = false;
  }

  Future<void> _clearLocalSession() async {
    if (_ending && state.value?.status == SessionStatus.signedOut) return;
    AccessTokenCache.value = null;
    await ref.read(secureStorageProvider).clearSession();
    await ref.read(preferencesServiceProvider).clearCachedProfile();
    if (!ref.mounted) return;
    state = const AsyncData(SessionState(status: SessionStatus.signedOut));
  }
}
