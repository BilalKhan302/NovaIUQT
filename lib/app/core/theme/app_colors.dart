import 'package:flutter/material.dart';

abstract final class AppColors {
  static const teal = Color(0xFF0E7C74);
  static const tealDark = Color(0xFF7EDDD4);
  static const ink = Color(0xFF1C2430);
  static const inkMuted = Color(0xFF5C6775);
  static const amber = Color(0xFFC4841D);
  static const lightBackground = Color(0xFFF4F1EC);
  static const lightSurface = Color(0xFFFFFCF8);
  static const darkBackground = Color(0xFF101418);
  static const darkSurface = Color(0xFF1A2128);
  static const danger = Color(0xFFB42318);
  static const success = Color(0xFF067647);
  static const mineBubble = Color(0xFF0E7C74);
  static const theirsBubble = Color(0xFFE7E2DA);
  static const theirsBubbleDark = Color(0xFF2A333C);

  /// Brand linear gradient, top-left to bottom-right.
  /// 0% #FC57FD, 25% #682BFC, 65% #2297FD, 100% #44F6FC.
  static const gradientPink = Color(0xFFFC57FD);
  static const gradientViolet = Color(0xFF682BFC);
  static const gradientBlue = Color(0xFF2297FD);
  static const gradientCyan = Color(0xFF44F6FC);

  static const gradientColors = <Color>[
    gradientPink,
    gradientViolet,
    gradientBlue,
    gradientCyan,
  ];

  static const gradientStops = <double>[0, 0.25, 0.65, 1];

  static const brandGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: gradientColors,
    stops: gradientStops,
  );

  /// Same brand stops, drawn left to right for buttons and accent words.
  static const brandGradientHorizontal = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: gradientColors,
    stops: gradientStops,
  );
}
