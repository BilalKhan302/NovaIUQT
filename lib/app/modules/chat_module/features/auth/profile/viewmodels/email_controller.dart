import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../../core/errors/app_failure.dart';
import '../../session/apis/auth_repository.dart';
import '../../session/models/auth_models.dart';
import '../../session/viewmodels/session_controller.dart';

enum EmailAction { none, bind, verify, resend }

class EmailFormState {
  const EmailFormState({
    this.action = EmailAction.none,
    this.failure,
    this.notice,
  });

  final EmailAction action;
  final AppFailure? failure;
  final String? notice;

  bool get isBusy => action != EmailAction.none;

  EmailFormState copyWith({
    EmailAction? action,
    AppFailure? failure,
    String? notice,
    bool clearFailure = false,
  }) {
    return EmailFormState(
      action: action ?? this.action,
      failure: clearFailure ? null : (failure ?? this.failure),
      notice: notice,
    );
  }
}

final emailFormProvider = NotifierProvider<EmailFormController, EmailFormState>(
  EmailFormController.new,
);

class EmailFormController extends Notifier<EmailFormState> {
  @override
  EmailFormState build() => const EmailFormState();

  Future<void> bind(String email) => _run(
    EmailAction.bind,
    () => ref
        .read(authRepositoryProvider)
        .bindEmail(EmailBindRequest(email: email.trim())),
  );

  Future<void> verify(String code) => _run(
    EmailAction.verify,
    () => ref
        .read(authRepositoryProvider)
        .verifyEmail(EmailVerifyRequest(code: code.trim())),
  );

  Future<void> resend() => _run(
    EmailAction.resend,
    () => ref.read(authRepositoryProvider).resendEmailCode(),
  );

  Future<void> _run(
    EmailAction action,
    Future<EmailStatusResponse> Function() request,
  ) async {
    if (state.isBusy) return;
    state = state.copyWith(action: action, clearFailure: true);
    try {
      final result = await request();
      if (!ref.mounted) return;
      await ref.read(sessionProvider.notifier).reloadProfile();
      if (!ref.mounted) return;
      state = EmailFormState(notice: result.message);
    } on AppFailure catch (failure) {
      if (!ref.mounted) return;
      state = state.copyWith(action: EmailAction.none, failure: failure);
    }
  }
}

class ServerStatusState {
  const ServerStatusState({this.checking = false, this.message, this.failure});

  final bool checking;
  final String? message;
  final AppFailure? failure;
}

final serverStatusProvider =
    NotifierProvider<ServerStatusController, ServerStatusState>(
      ServerStatusController.new,
    );

class ServerStatusController extends Notifier<ServerStatusState> {
  @override
  ServerStatusState build() => const ServerStatusState();

  Future<void> check() async {
    state = const ServerStatusState(checking: true);
    try {
      final response = await ref.read(authRepositoryProvider).health();
      if (!ref.mounted) return;
      state = ServerStatusState(message: response.message);
    } on AppFailure catch (failure) {
      if (!ref.mounted) return;
      state = ServerStatusState(failure: failure);
    }
  }
}
