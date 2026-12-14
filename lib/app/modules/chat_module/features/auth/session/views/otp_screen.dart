import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../../../../core/errors/failure_message.dart';
import '../../../../../../core/extensions/context_extensions.dart';
import '../../../../../../core/routing/app_routes.dart';
import '../../../../../../core/theme/app_colors.dart';
import '../../../../../../core/utils/validators.dart';
import '../viewmodels/auth_form_controller.dart';
import 'widgets/auth_gradient_button.dart';
import 'widgets/auth_gradient_header.dart';
import 'widgets/auth_notice.dart';
import 'widgets/auth_rich_heading.dart';
import 'widgets/otp_countdown.dart';
import 'widgets/otp_input_field.dart';

class OtpScreen extends ConsumerStatefulWidget {
  const OtpScreen({super.key});

  @override
  ConsumerState<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends ConsumerState<OtpScreen> {
  final _otp = TextEditingController();

  @override
  void dispose() {
    _otp.dispose();
    super.dispose();
  }

  void _leave() {
    if (context.canPop()) {
      context.pop();
      return;
    }
    final purpose = ref.read(authFormProvider).pending?.purpose;
    final register = purpose == VerificationPurpose.register;
    context.go(register ? '${AppRoutes.phone}?mode=register' : AppRoutes.phone);
  }

  Future<void> _verify() async {
    final l10n = context.l10n;
    final code = _otp.text.trim();
    if (code.isEmpty) {
      showAuthNotice(context, l10n.authOtpRequired);
      return;
    }
    if (!Validators.isOtp(code)) {
      showAuthNotice(context, l10n.authOtpIncomplete);
      return;
    }
    final result = await ref.read(authFormProvider.notifier).verify(code);
    if (!mounted) return;
    if (result == AuthStepResult.accountCreated) {
      _otp.clear();
      context.go('${AppRoutes.phone}?created=1');
    }
  }

  Future<void> _resend() async {
    final result = await ref.read(authFormProvider.notifier).resend();
    if (!mounted) return;
    if (result == AuthStepResult.needsLoginCode) {
      _otp.clear();
      showAuthNotice(context, context.l10n.authCodeSent, success: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final hasPending = ref.watch(
      authFormProvider.select((form) => form.pending != null),
    );
    final accountCreated = ref.watch(
      authFormProvider.select((form) => form.pending?.accountCreated ?? false),
    );
    final showChangeNumber = ref.watch(
      authFormProvider.select(
        (form) => form.pending?.purpose == VerificationPurpose.register,
      ),
    );
    final verifying = ref.watch(
      authFormProvider.select((form) => form.action == AuthAction.verify),
    );
    final busy = ref.watch(authFormProvider.select((form) => form.isBusy));

    ref.listen(authFormProvider, (previous, next) {
      final failure = next.failure;
      if (failure != null && failure != previous?.failure) {
        showAuthNotice(context, failureMessage(l10n, failure));
      }
      final created = next.pending?.accountCreated ?? false;
      final wasCreated = previous?.pending?.accountCreated ?? false;
      if (created && !wasCreated) {
        _otp.clear();
        showAuthNotice(context, l10n.authAccountCreated, success: true);
      }
    });

    return AuthScaffold(
      onBack: _leave,
      child: ListView(
        padding: EdgeInsets.fromLTRB(24.w, 8.h, 24.w, 24.h),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        children: [
          AuthRichHeading(
            leading: l10n.authVerificationWord,
            accent: l10n.authCodeWord,
          ),
          SizedBox(height: 8.h),
          Text(
            hasPending ? l10n.authOtpSubtitle : l10n.authNoSession,
            style: TextStyle(
              color: AppColors.inkMuted,
              fontSize: 15.sp,
              height: 1.4,
            ),
          ),
          if (accountCreated) ...[
            SizedBox(height: 8.h),
            Text(
              l10n.authAccountCreated,
              style: TextStyle(
                color: AppColors.gradientViolet,
                fontSize: 13.5.sp,
                height: 1.4,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          SizedBox(height: 28.h),
          if (hasPending) ...[
            OtpInputField(controller: _otp, enabled: !verifying),
            SizedBox(height: 18.h),
            OtpCountdown(onResend: _resend),
            SizedBox(height: 22.h),
            AuthGradientButton(
              label: l10n.authVerify,
              loading: verifying,
              onPressed: busy ? null : _verify,
            ),
            if (showChangeNumber) ...[
              SizedBox(height: 18.h),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '${l10n.authWrongNumber} ',
                    style: TextStyle(
                      color: AppColors.inkMuted,
                      fontSize: 14.sp,
                    ),
                  ),
                  GestureDetector(
                    onTap: busy ? null : _leave,
                    child: Text(
                      l10n.authChangeNumberAction,
                      style: TextStyle(
                        color: AppColors.gradientViolet,
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ] else ...[
            AuthGradientButton(
              label: l10n.authStartOver,
              onPressed: () => context.go(AppRoutes.phone),
            ),
          ],
        ],
      ),
    );
  }
}
