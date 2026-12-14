import 'package:flutter/material.dart';

import '../../../../../../../core/theme/app_colors.dart';

void showAuthNotice(
  BuildContext context,
  String message, {
  bool success = false,
}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null || message.isEmpty) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        padding: EdgeInsets.zero,
        duration: const Duration(seconds: 3),
        content: _AuthNoticeCard(message: message, success: success),
      ),
    );
}

class _AuthNoticeCard extends StatelessWidget {
  const _AuthNoticeCard({required this.message, required this.success});

  final String message;
  final bool success;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final background = isDark ? Colors.white : AppColors.ink;
    final foreground = isDark ? AppColors.ink : Colors.white;
    final iconColor = success
        ? (isDark ? AppColors.success : const Color(0xFF6CE9A6))
        : (isDark ? AppColors.gradientViolet : AppColors.gradientPink);
    return Material(
      color: background,
      elevation: 8,
      shadowColor: Colors.black.withValues(alpha: isDark ? 0.28 : 0.35),
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Icon(
              success
                  ? Icons.check_circle_rounded
                  : Icons.error_outline_rounded,
              color: iconColor,
              size: 22,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: TextStyle(
                  color: foreground,
                  fontSize: 14,
                  height: 1.35,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
