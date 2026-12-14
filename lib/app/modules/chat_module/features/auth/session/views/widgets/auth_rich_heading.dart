import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../../../../core/theme/app_colors.dart';

class AuthRichHeading extends StatelessWidget {
  const AuthRichHeading({
    required this.leading,
    required this.accent,
    super.key,
  });

  final String leading;
  final String accent;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: 28.sp,
      fontWeight: FontWeight.w800,
      height: 1.15,
      letterSpacing: -0.4,
      color: AppColors.ink,
    );
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('$leading ', style: style),
          ShaderMask(
            blendMode: BlendMode.srcIn,
            shaderCallback: (bounds) {
              return const LinearGradient(
                colors: [AppColors.gradientPink, AppColors.gradientViolet],
              ).createShader(bounds);
            },
            child: Text(accent, style: style.copyWith(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}
