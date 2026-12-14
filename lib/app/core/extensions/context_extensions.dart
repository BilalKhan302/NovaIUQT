import 'package:flutter/material.dart';

import 'package:iuqt/app/core/localization/generated/app_localizations.dart';

extension ContextX on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);

  void showMessage(String message, {bool success = false}) {
    ScaffoldMessenger.of(this)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(
            children: [
              if (success) ...[
                const Icon(Icons.check_circle, color: Color(0xFF22C55E)),
                const SizedBox(width: 10),
              ],
              Expanded(child: Text(message)),
            ],
          ),
        ),
      );
  }
}
