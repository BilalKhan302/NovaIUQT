import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../modules/auth_module/features/onboarding/viewmodels/onboarding_controller.dart';
import '../../modules/auth_module/features/session/viewmodels/session_controller.dart';
import 'app_routes.dart';

class RouterRefresh extends ChangeNotifier {
  RouterRefresh(Ref ref) {
    ref.listen(sessionProvider, (_, _) => notifyListeners());
    ref.listen(onboardingProvider, (_, _) => notifyListeners());
  }
}

String? appRedirect(Ref ref, GoRouterState state) {
  final session = ref.read(sessionProvider);
  final onboarded = ref.read(onboardingProvider);
  final location = state.matchedLocation;

  if (session.isLoading) {
    return location == AppRoutes.splash ? null : AppRoutes.splash;
  }

  final value = session.value;
  final signedOut = value == null || value.status == SessionStatus.signedOut;
  if (signedOut || session.hasError) {
    if (!onboarded) {
      return location == AppRoutes.onboarding ? null : AppRoutes.onboarding;
    }
    if (location == AppRoutes.phone || location == AppRoutes.otp) return null;
    return AppRoutes.phone;
  }

  if (value.status == SessionStatus.needsProfile) {
    return location == AppRoutes.profileSetup ? null : AppRoutes.profileSetup;
  }

  const blocked = {
    AppRoutes.splash,
    AppRoutes.onboarding,
    AppRoutes.phone,
    AppRoutes.otp,
    AppRoutes.profileSetup,
  };
  if (blocked.contains(location)) return AppRoutes.chats;
  return null;
}
