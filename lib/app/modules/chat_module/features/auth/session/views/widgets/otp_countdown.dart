import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../../../../core/extensions/context_extensions.dart';
import '../../../../../../../core/theme/app_colors.dart';
import '../../viewmodels/auth_form_controller.dart';
import 'auth_assets.dart';

String formatAuthCountdown(int seconds) {
  final clamped = seconds.clamp(0, 60);
  if (clamped == 60) return '00:60';
  return '00:${clamped.toString().padLeft(2, '0')}';
}

class OtpCountdown extends ConsumerWidget {
  const OtpCountdown({required this.onResend, super.key});

  final VoidCallback onResend;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final seconds = ref.watch(
      authFormProvider.select((form) => form.remainingSeconds),
    );
    final resending = ref.watch(
      authFormProvider.select((form) => form.resending),
    );
    final canResend = ref.watch(
      authFormProvider.select((form) => form.canResend),
    );
    final l10n = context.l10n;
    final style = TextStyle(
      color: AppColors.gradientViolet,
      fontWeight: FontWeight.w600,
      fontSize: 14.sp,
    );

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (resending)
          SizedBox(
            width: 16.r,
            height: 16.r,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: AppColors.gradientViolet,
            ),
          )
        else if (!canResend)
          SvgPicture.asset(AuthAssets.clock, width: 16.r, height: 16.r),
        SizedBox(width: 6.w),
        if (resending)
          Text(l10n.authResendCode, style: style)
        else if (canResend)
          GestureDetector(
            onTap: onResend,
            child: Text(l10n.authResendCode, style: style),
          )
        else
          Text(
            '${l10n.authResendIn} ${formatAuthCountdown(seconds)}',
            style: style,
          ),
      ],
    );
  }
}
