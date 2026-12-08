import 'package:flutter/material.dart';

import 'package:iuqt/app/core/theme/app_colors.dart';

class CallBackdrop extends StatelessWidget {
  const CallBackdrop({required this.child, this.dark = false, super.key});

  final Widget child;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final base = dark ? const Color(0xFF101318) : Colors.white;
    return DecoratedBox(
      decoration: BoxDecoration(color: base),
      child: Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 320,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppColors.gradientPink.withValues(alpha: dark ? 0.55 : 0.9),
                    AppColors.gradientViolet.withValues(alpha: dark ? 0.4 : 0.55),
                    AppColors.gradientBlue.withValues(alpha: dark ? 0.22 : 0.28),
                    AppColors.gradientCyan.withValues(alpha: 0),
                  ],
                  stops: AppColors.gradientStops,
                ),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}
