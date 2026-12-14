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
