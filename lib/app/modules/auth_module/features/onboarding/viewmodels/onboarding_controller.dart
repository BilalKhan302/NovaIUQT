import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:iuqt/app/core/storage/storage_providers.dart';

final onboardingProvider = NotifierProvider<OnboardingController, bool>(
  OnboardingController.new,
);

class OnboardingController extends Notifier<bool> {
  @override
  bool build() => ref.watch(preferencesServiceProvider).onboardingComplete;

  Future<void> complete() async {
    await ref.read(preferencesServiceProvider).setOnboardingComplete(true);
    state = true;
  }
}
