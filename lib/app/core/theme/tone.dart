import 'package:flutter/material.dart';

import 'app_colors.dart';

bool toneDark(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark;

Color tonePage(BuildContext context) =>
    toneDark(context) ? AppColors.darkBackground : Colors.white;

Color toneCard(BuildContext context) =>
    toneDark(context) ? AppColors.darkSurface : Colors.white;

Color toneInk(BuildContext context, Color light) =>
    toneDark(context) ? Colors.white : light;

Color toneMuted(BuildContext context, Color light) =>
    toneDark(context) ? const Color(0xFFB7C0CC) : light;

Color toneLine(BuildContext context) =>
    toneDark(context) ? const Color(0xFF2C3540) : const Color(0xFFF0F1F5);

/// Keeps branded white pages readable when the phone is in dark mode.
class LightChrome extends StatelessWidget {
  const LightChrome({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (theme.brightness == Brightness.light) return child;
    const ink = Color(0xFF241B4B);
    final scheme = ColorScheme.light(
      primary: AppColors.gradientViolet,
      surface: Colors.white,
      onSurface: ink,
      onSurfaceVariant: const Color(0xFF8B93A7),
    );
    return Theme(
      data: theme.copyWith(
        colorScheme: scheme,
        scaffoldBackgroundColor: const Color(0xFFF7F8FC),
        textTheme: theme.textTheme.apply(bodyColor: ink, displayColor: ink),
        iconTheme: theme.iconTheme.copyWith(color: ink),
      ),
      child: child,
    );
  }
}
