import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../storage/storage_providers.dart';
import '../models/supported_locale.dart';

final localeControllerProvider = NotifierProvider<LocaleController, Locale>(
  LocaleController.new,
);

class LocaleController extends Notifier<Locale> {
  @override
  Locale build() {
    final code = ref.watch(preferencesServiceProvider).localeCode;
    return SupportedLocale.fromCode(code).locale;
  }

  Future<void> setLocale(SupportedLocale locale) async {
    await ref
        .read(preferencesServiceProvider)
        .setLocaleCode(locale.storageCode);
    state = locale.locale;
  }
}
