import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../../../../core/theme/app_colors.dart';
import 'auth_assets.dart';

class AuthScaffold extends StatelessWidget {
  const AuthScaffold({required this.child, this.onBack, super.key});

  final Widget child;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    final full = (1.sw * AuthAssets.headerAspect)
        .clamp(220.h, 360.h)
        .toDouble();
    final headerHeight = keyboardOpen ? 120.h : full;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
        child: Scaffold(
          backgroundColor: Colors.white,
          resizeToAvoidBottomInset: true,
          body: Column(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOut,
                height: headerHeight,
                width: double.infinity,
                child: AuthGradientHeader(
                  onBack: onBack,
                  compact: keyboardOpen,
                ),
              ),
              Expanded(child: child),
            ],
          ),
        ),
      ),
    );
  }
}

class AuthGradientHeader extends StatelessWidget {
  const AuthGradientHeader({this.onBack, this.compact = false, super.key});

  final VoidCallback? onBack;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          AuthAssets.header,
          fit: BoxFit.cover,
          alignment: Alignment.topCenter,
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: 42.h,
          child: const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x00FFFFFF), Color(0xFFFFFFFF)],
              ),
            ),
          ),
        ),
        Align(
          alignment: compact
              ? const Alignment(0, 0.15)
              : const Alignment(0, -0.08),
          child: SvgPicture.asset(
            AuthAssets.logo,
            width: compact ? 84.w : 140.w,
            fit: BoxFit.contain,
          ),
        ),
        if (onBack != null)
          Positioned(
            left: 16.w,
            top: 0,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: EdgeInsets.only(top: 6.h),
                child: AuthBackButton(onPressed: onBack!),
              ),
            ),
          ),
      ],
    );
  }
}

class AuthBackButton extends StatelessWidget {
  const AuthBackButton({required this.onPressed, super.key});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFF4F0FF),
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      elevation: 2,
      shadowColor: AppColors.gradientViolet.withValues(alpha: 0.2),
      child: InkWell(
        onTap: onPressed,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: 40.r,
          height: 40.r,
          child: Center(
            child: SvgPicture.asset(AuthAssets.back, width: 10.w, height: 16.h),
          ),
        ),
      ),
    );
  }
}
