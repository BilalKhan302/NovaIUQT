import '../localization/generated/app_localizations.dart';
import 'app_failure.dart';

String failureMessage(AppLocalizations l10n, AppFailure failure) {
  final server = failure.serverMessage?.trim();
  final showServer =
      server != null &&
      server.isNotEmpty &&
      (failure.code == FailureCode.validation ||
          failure.code == FailureCode.conflict ||
          failure.code == FailureCode.forbidden ||
          failure.code == FailureCode.notFound);

  if (showServer) return server;

  return switch (failure.code) {
    FailureCode.network => l10n.errorsNetwork,
    FailureCode.timeout => l10n.errorsTimeout,
    FailureCode.cancelled => l10n.errorsCancelled,
    FailureCode.unauthorized => l10n.errorsUnauthorized,
    FailureCode.forbidden => l10n.errorsForbidden,
    FailureCode.notFound => l10n.errorsNotFound,
    FailureCode.validation => l10n.errorsValidation,
    FailureCode.conflict => l10n.errorsConflict,
    FailureCode.payloadTooLarge => l10n.errorsTooLarge,
    FailureCode.unsupportedMedia => l10n.errorsUnsupportedMedia,
    FailureCode.server => l10n.errorsServer,
    FailureCode.unknown => l10n.errorsUnknown,
  };
}
