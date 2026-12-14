import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../../../../core/routing/app_router.dart';
import '../../../../../../../core/routing/app_routes.dart';
import '../../viewmodels/auth_form_controller.dart';

/// Drops the OTP session only after the user leaves phone and OTP routes.
class AuthFlowGuard extends ConsumerStatefulWidget {
  const AuthFlowGuard({super.key});

  @override
  ConsumerState<AuthFlowGuard> createState() => _AuthFlowGuardState();
}

class _AuthFlowGuardState extends ConsumerState<AuthFlowGuard> {
  GoRouter? _router;

  @override
  void initState() {
    super.initState();
    _router = ref.read(routerProvider);
    _router!.routerDelegate.addListener(_onRoute);
  }

  @override
  void dispose() {
    _router?.routerDelegate.removeListener(_onRoute);
    super.dispose();
  }

  void _onRoute() {
    final location = _router?.state.matchedLocation;
    if (location == null) return;
    if (location == AppRoutes.phone || location == AppRoutes.otp) return;
    ref.read(authFormProvider.notifier).reset();
  }

  @override
  Widget build(BuildContext context) {
    return const IgnorePointer(child: SizedBox.shrink());
  }
}
