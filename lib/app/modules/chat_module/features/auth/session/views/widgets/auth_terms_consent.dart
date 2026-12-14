import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../../../../core/extensions/context_extensions.dart';
import '../../../../../../../core/theme/app_colors.dart';
import 'auth_assets.dart';

class AuthTermsConsent extends StatefulWidget {
  const AuthTermsConsent({
    required this.value,
    required this.onChanged,
    super.key,
  });

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  State<AuthTermsConsent> createState() => _AuthTermsConsentState();
}

class _AuthTermsConsentState extends State<AuthTermsConsent> {
  late final TapGestureRecognizer _terms;
  late final TapGestureRecognizer _privacy;

  @override
  void initState() {
    super.initState();
    _terms = TapGestureRecognizer()..onTap = _openTerms;
    _privacy = TapGestureRecognizer()..onTap = _openPrivacy;
  }

  @override
  void dispose() {
    _terms.dispose();
    _privacy.dispose();
    super.dispose();
  }

  void _openTerms() => _open(context.l10n.authTermsName);

  void _openPrivacy() => _open(context.l10n.authPrivacyName);

  void _open(String title) {
    showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(title),
          content: Text(context.l10n.authLegalSoon),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(MaterialLocalizations.of(context).okButtonLabel),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final link = TextStyle(
      color: AppColors.gradientViolet,
      fontWeight: FontWeight.w700,
      fontSize: 13.5.sp,
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GestureDetector(
          onTap: () => widget.onChanged(!widget.value),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            width: 22.r,
            height: 22.r,
            margin: EdgeInsets.only(top: 1.h),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(6.r),
              gradient: widget.value ? AppColors.brandGradientHorizontal : null,
              color: widget.value ? null : Colors.white,
              border: widget.value
                  ? null
                  : Border.all(color: AppColors.gradientViolet, width: 1.4),
            ),
            child: widget.value
                ? Center(
                    child: SvgPicture.asset(
                      AuthAssets.tick,
                      width: 12.r,
                      height: 12.r,
                    ),
                  )
                : null,
          ),
        ),
        SizedBox(width: 10.w),
        Expanded(
          child: Text.rich(
            TextSpan(
              style: TextStyle(
                color: AppColors.inkMuted,
                fontSize: 13.5.sp,
                height: 1.4,
              ),
              children: [
                TextSpan(text: l10n.authTermsLead),
                TextSpan(
                  text: l10n.authTermsName,
                  style: link,
                  recognizer: _terms,
                ),
                TextSpan(text: l10n.authTermsJoin),
                TextSpan(
                  text: l10n.authPrivacyName,
                  style: link,
                  recognizer: _privacy,
                ),
                TextSpan(text: l10n.authTermsEnd),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
