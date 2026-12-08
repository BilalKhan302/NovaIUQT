import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/errors/app_failure.dart';
import '../../../../../core/utils/validators.dart';
import '../apis/auth_repository.dart';
import '../models/auth_models.dart';
import 'session_controller.dart';

enum VerificationPurpose { register, login }

enum AuthStepResult { failed, needsLoginCode, sessionKept, signedIn }

enum AuthAction { none, login, register, verify }

class PendingVerification {
  const PendingVerification({
    required this.phone,
    required this.countryCode,
    required this.purpose,
    this.accountCreated = false,
  });

  final String phone;
  final String countryCode;
  final VerificationPurpose purpose;
  final bool accountCreated;
}

class AuthFormState {
  const AuthFormState({
    this.action = AuthAction.none,
    this.failure,
    this.pending,
    this.remainingSeconds = 0,
    this.resending = false,
  });

  final AuthAction action;
  final AppFailure? failure;
  final PendingVerification? pending;
  final int remainingSeconds;
  final bool resending;

  bool get isBusy => action != AuthAction.none || resending;

  bool get canResend =>
      pending != null &&
      remainingSeconds <= 0 &&
      !resending &&
      action == AuthAction.none;

  AuthFormState copyWith({
    AuthAction? action,
    AppFailure? failure,
    PendingVerification? pending,
    int? remainingSeconds,
    bool? resending,
    bool clearFailure = false,
    bool clearPending = false,
  }) {
    return AuthFormState(
      action: action ?? this.action,
      failure: clearFailure ? null : (failure ?? this.failure),
      pending: clearPending ? null : (pending ?? this.pending),
      remainingSeconds: remainingSeconds ?? this.remainingSeconds,
      resending: resending ?? this.resending,
    );
  }
}

final authFormProvider = NotifierProvider<AuthFormController, AuthFormState>(
  AuthFormController.new,
);

class AuthFormController extends Notifier<AuthFormState> {
  static const _countdown = Duration(seconds: 60);

  Timer? _ticker;
  DateTime? _expiresAt;

  @override
  AuthFormState build() {
    final observer = _AuthResumeObserver(_publishRemaining);
    WidgetsBinding.instance.addObserver(observer);
    ref.onDispose(() {
      WidgetsBinding.instance.removeObserver(observer);
      _stopTicker();
    });
    return const AuthFormState();
  }

  Future<AuthStepResult> start({
    required bool register,
    required String phone,
    required String countryCode,
  }) async {
    if (state.isBusy) return AuthStepResult.failed;
    final normalizedPhone = Validators.normalizePhone(phone);
    final code = countryCode.trim();
    final purpose = register
        ? VerificationPurpose.register
        : VerificationPurpose.login;
    if (_matchesActiveSession(normalizedPhone, code, purpose)) {
      return AuthStepResult.sessionKept;
    }
    _stopTicker();
    state = state.copyWith(
      action: register ? AuthAction.register : AuthAction.login,
      remainingSeconds: 0,
      clearFailure: true,
    );
    final request = PhoneAuthRequest(phone: normalizedPhone, countryCode: code);
    try {
      if (register) {
        await ref.read(authRepositoryProvider).register(request);
      } else {
        await ref.read(authRepositoryProvider).login(request);
      }
      if (!ref.mounted) return AuthStepResult.failed;
      state = AuthFormState(
        pending: PendingVerification(
          phone: normalizedPhone,
          countryCode: code,
          purpose: purpose,
        ),
      );
      _armCountdown();
      return AuthStepResult.needsLoginCode;
    } on AppFailure catch (failure) {
      if (!ref.mounted) return AuthStepResult.failed;
      state = state.copyWith(action: AuthAction.none, failure: failure);
      return AuthStepResult.failed;
    }
  }

  Future<AuthStepResult> resend() async {
    final pending = state.pending;
    if (pending == null || state.isBusy) return AuthStepResult.failed;
    if (_expiresAt != null && _expiresAt!.isAfter(DateTime.now())) {
      return AuthStepResult.failed;
    }
    state = state.copyWith(resending: true, clearFailure: true);
    final request = PhoneAuthRequest(
      phone: pending.phone,
      countryCode: pending.countryCode,
    );
    try {
      if (pending.purpose == VerificationPurpose.register) {
        await ref.read(authRepositoryProvider).register(request);
      } else {
        await ref.read(authRepositoryProvider).login(request);
      }
      if (!ref.mounted) return AuthStepResult.failed;
      state = state.copyWith(resending: false);
      _armCountdown();
      return AuthStepResult.needsLoginCode;
    } on AppFailure catch (failure) {
      if (!ref.mounted) return AuthStepResult.failed;
      state = state.copyWith(resending: false, failure: failure);
      return AuthStepResult.failed;
    }
  }

  Future<AuthStepResult> verify(String otp) async {
    final pending = state.pending;
    if (pending == null || state.isBusy) return AuthStepResult.failed;
    state = state.copyWith(action: AuthAction.verify, clearFailure: true);
    final request = OtpVerifyRequest(
      phone: pending.phone,
      countryCode: pending.countryCode,
      otp: otp.trim(),
    );
    try {
      if (pending.purpose == VerificationPurpose.register) {
        await ref.read(authRepositoryProvider).verifyRegistration(request);
        await ref
            .read(authRepositoryProvider)
            .login(
              PhoneAuthRequest(
                phone: pending.phone,
                countryCode: pending.countryCode,
              ),
            );
        if (!ref.mounted) return AuthStepResult.failed;
        state = AuthFormState(
          pending: PendingVerification(
            phone: pending.phone,
            countryCode: pending.countryCode,
            purpose: VerificationPurpose.login,
            accountCreated: true,
          ),
        );
        _armCountdown();
        return AuthStepResult.needsLoginCode;
      }
      final response = await ref
          .read(authRepositoryProvider)
          .verifyLogin(request);
      await ref.read(sessionProvider.notifier).establish(response);
      _stopTicker();
      if (!ref.mounted) return AuthStepResult.signedIn;
      state = const AuthFormState();
      return AuthStepResult.signedIn;
    } on AppFailure catch (failure) {
      if (!ref.mounted) return AuthStepResult.failed;
      state = state.copyWith(action: AuthAction.none, failure: failure);
      return AuthStepResult.failed;
    }
  }

  void reset() {
    _stopTicker();
    if (state.pending == null &&
        state.failure == null &&
        state.action == AuthAction.none &&
        !state.resending &&
        state.remainingSeconds == 0) {
      return;
    }
    state = const AuthFormState();
  }

  bool _matchesActiveSession(
    String phone,
    String code,
    VerificationPurpose purpose,
  ) {
    final pending = state.pending;
    final expires = _expiresAt;
    if (pending == null || expires == null) return false;
    return pending.phone == phone &&
        pending.countryCode == code &&
        pending.purpose == purpose &&
        expires.isAfter(DateTime.now());
  }

  void _armCountdown() {
    _ticker?.cancel();
    _expiresAt = DateTime.now().add(_countdown);
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      _publishRemaining();
    });
    _publishRemaining();
  }

  void _publishRemaining() {
    if (!ref.mounted) {
      _stopTicker();
      return;
    }
    final expires = _expiresAt;
    if (expires == null) return;
    final left = expires.difference(DateTime.now());
    final seconds = left.inMilliseconds <= 0
        ? 0
        : (left.inMilliseconds / 1000).ceil();
    if (seconds == 0) _stopTicker();
    if (state.remainingSeconds != seconds) {
      state = state.copyWith(remainingSeconds: seconds);
    }
  }

  void _stopTicker() {
    _ticker?.cancel();
    _ticker = null;
    _expiresAt = null;
  }
}

class _AuthResumeObserver extends WidgetsBindingObserver {
  _AuthResumeObserver(this._onResume);

  final void Function() _onResume;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _onResume();
  }
}
