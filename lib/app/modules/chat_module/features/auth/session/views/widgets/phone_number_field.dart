import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../../../../core/extensions/context_extensions.dart';
import '../../../../../../../core/theme/app_colors.dart';
import '../../models/auth_countries.dart';
import 'auth_flag.dart';

class PhoneNumberField extends StatelessWidget {
  const PhoneNumberField({
    required this.country,
    required this.controller,
    required this.onPickCountry,
    this.enabled = true,
    this.loading = false,
    super.key,
  });

  final AuthCountry country;
  final TextEditingController controller;
  final VoidCallback onPickCountry;
  final bool enabled;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28.r),
        border: Border.all(color: Colors.black45, width: 1.2.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.22),
            blurRadius: 18.r,
            spreadRadius: 0,
            offset: Offset(0, 8.h),
          ),
        ],
      ),
      child: SizedBox(
        height: 56.h,
        child: Row(
          children: [
            InkWell(
              onTap: enabled ? onPickCountry : null,
              borderRadius: BorderRadius.horizontal(
                left: Radius.circular(28.r),
              ),
              child: Padding(
                padding: EdgeInsets.only(left: 14.w, right: 10.w),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AuthFlag(country: country, width: 26.w),
                    SizedBox(width: 6.w),
                    Text(
                      country.dialCode,
                      style: TextStyle(
                        color: AppColors.ink,
                        fontSize: 15.sp,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (loading)
                      SizedBox(
                        width: 18.r,
                        height: 18.r,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.gradientViolet,
                        ),
                      )
                    else
                      Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 20.r,
                        color: AppColors.inkMuted,
                      ),
                  ],
                ),
              ),
            ),
            Container(width: 1.w, height: 22.h, color: Colors.black45),
            Expanded(
              child: TextField(
                controller: controller,
                enabled: enabled,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.telephoneNumber],
                cursorColor: AppColors.gradientViolet,
                style: TextStyle(
                  color: AppColors.ink,
                  fontSize: 15.sp,
                  fontWeight: FontWeight.w500,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(16),
                ],
                decoration: InputDecoration(
                  hintText: context.l10n.authPhoneNumberHint,
                  hintStyle: TextStyle(
                    color: const Color(0xFFB0B6C0),
                    fontSize: 15.sp,
                    fontWeight: FontWeight.w400,
                  ),
                  filled: false,
                  isCollapsed: true,
                  contentPadding: EdgeInsets.symmetric(horizontal: 14.w),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  disabledBorder: InputBorder.none,
                  errorBorder: InputBorder.none,
                  focusedErrorBorder: InputBorder.none,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
