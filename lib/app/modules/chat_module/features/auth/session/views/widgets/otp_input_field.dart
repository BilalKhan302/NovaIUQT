import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:pinput/pinput.dart';

import '../../../../../../../core/theme/app_colors.dart';

class OtpInputField extends StatelessWidget {
  const OtpInputField({
    required this.controller,
    this.enabled = true,
    super.key,
  });

  final TextEditingController controller;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final gap = 8.w;
        final box = ((constraints.maxWidth - gap * 5) / 6)
            .clamp(40.r, 54.r)
            .toDouble();
        final theme = PinTheme(
          width: box,
          height: box + 8.h,
          textStyle: TextStyle(
            fontSize: 20.sp,
            fontWeight: FontWeight.w600,
            color: AppColors.ink,
          ),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12.r),
            border: Border.all(color: const Color(0xFFE4E7EC)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 8.r,
                offset: Offset(0, 2.h),
              ),
            ],
          ),
        );
        return Center(
          child: Pinput(
            length: 6,
            controller: controller,
            enabled: enabled,
            autofocus: true,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            separatorBuilder: (_) => SizedBox(width: gap),
            defaultPinTheme: theme,
            focusedPinTheme: theme.copyDecorationWith(
              border: Border.all(color: AppColors.gradientViolet, width: 1.6),
            ),
            submittedPinTheme: theme,
            cursor: Align(
              alignment: Alignment.center,
              child: Container(
                width: 2.w,
                height: 22.h,
                decoration: BoxDecoration(
                  color: AppColors.gradientViolet,
                  borderRadius: BorderRadius.circular(1),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
