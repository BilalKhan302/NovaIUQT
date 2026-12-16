import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:iuqt/app/core/theme/app_colors.dart';
import 'package:iuqt/app/core/widgets/cached_user_image.dart';

const callAcceptColor = Color(0xFF22C55E);
const callDeclineColor = Color(0xFFFF4D6D);

String callClock(DateTime? started) {
  if (started == null) return '';
  final elapsed = DateTime.now().difference(started);
  final minutes = elapsed.inMinutes.remainder(60).toString().padLeft(2, '0');
  final seconds = elapsed.inSeconds.remainder(60).toString().padLeft(2, '0');
  final hours = elapsed.inHours;
  if (hours > 0) return '$hours:$minutes:$seconds';
  return '$minutes:$seconds';
}

class CallAvatar extends StatefulWidget {
  const CallAvatar({
    required this.name,
    required this.imageUrl,
    this.size = 132,
    this.animate = false,
    this.speaking = false,
    this.level = 0,
    super.key,
  });

  final String name;
  final String imageUrl;
  final double size;
  final bool animate;
  final bool speaking;
  final double level;

  @override
  State<CallAvatar> createState() => _CallAvatarState();
}

class _CallAvatarState extends State<CallAvatar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spin;

  bool get _live => widget.animate || widget.speaking;

  @override
  void initState() {
    super.initState();
    _spin = AnimationController(vsync: this, duration: const Duration(milliseconds: 2800));
    if (_live) _spin.repeat();
  }

  @override
  void didUpdateWidget(CallAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_live && !_spin.isAnimating) _spin.repeat();
    if (!_live && _spin.isAnimating) _spin.stop();
  }

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size.r;
    final letter = widget.name.isEmpty ? '?' : widget.name.characters.first.toUpperCase();
    final image = widget.imageUrl.startsWith('http')
        ? cachedUserImage(widget.imageUrl)
        : null;
    final pulse = widget.speaking
        ? 1 + (0.04 + widget.level.clamp(0, 1) * 0.06)
        : (widget.animate ? 1.04 : 1.0);
    return SizedBox(
      width: size + 18.r,
      height: size + 18.r,
      child: AnimatedBuilder(
        animation: _spin,
        builder: (context, child) {
          return Transform.scale(
            scale: _live ? (0.98 + (_spin.value < 0.5 ? _spin.value : 1 - _spin.value) * (pulse - 0.98) * 2) : 1,
            child: CustomPaint(
              painter: _RingPainter(turn: _live ? _spin.value : 0, active: _live),
              child: Center(child: child),
            ),
          );
        },
        child: CircleAvatar(
          radius: size / 2,
          backgroundColor: const Color(0xFFE8EEF8),
          backgroundImage: image,
          child: image == null
              ? Text(
                  letter,
                  style: TextStyle(
                    fontSize: size * 0.34,
                    fontWeight: FontWeight.w700,
                    color: AppColors.gradientViolet,
                  ),
                )
              : null,
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({required this.turn, required this.active});

  final double turn;
  final bool active;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = active ? 4 : 3
      ..shader = SweepGradient(
        transform: GradientRotation(turn * math.pi * 2),
        colors: AppColors.gradientColors,
        stops: AppColors.gradientStops,
      ).createShader(rect);
    canvas.drawCircle(size.center(Offset.zero), size.shortestSide / 2 - 3, paint);
  }

  @override
  bool shouldRepaint(_RingPainter oldDelegate) =>
      oldDelegate.turn != turn || oldDelegate.active != active;
}

class CallWaveform extends StatelessWidget {
  const CallWaveform({
    required this.level,
    this.color = Colors.white,
    super.key,
  });

  final double level;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final amount = level.clamp(0.15, 1.0);
    const bars = [0.45, 0.8, 0.6, 1.0, 0.55];
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final bar in bars)
          Container(
            width: 3,
            height: 6 + 14 * bar * amount,
            margin: const EdgeInsets.symmetric(horizontal: 1.5),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
      ],
    );
  }
}

class CallActionButton extends StatefulWidget {
  const CallActionButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.color,
    this.filled = false,
    super.key,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final Color? color;
  final bool filled;

  @override
  State<CallActionButton> createState() => _CallActionButtonState();
}

class _CallActionButtonState extends State<CallActionButton> {
  var _pressed = false;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final background = widget.color ??
        (widget.filled
            ? (dark ? Colors.white : const Color(0xFF1C2430))
            : (dark ? const Color(0xFF24303A) : Colors.white));
    final foreground = widget.color != null || widget.filled
        ? (widget.color != null ? Colors.white : (dark ? const Color(0xFF1C2430) : Colors.white))
        : (dark ? Colors.white : const Color(0xFF1C2430));
    final labelColor = dark ? Colors.white70 : const Color(0xFF3D4A5C);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onTapDown: widget.onPressed == null ? null : (_) => setState(() => _pressed = true),
          onTapUp: widget.onPressed == null
              ? null
              : (_) {
                  setState(() => _pressed = false);
                  widget.onPressed!();
                },
          onTapCancel: () => setState(() => _pressed = false),
          child: AnimatedScale(
            scale: _pressed ? 0.92 : 1,
            duration: const Duration(milliseconds: 120),
            child: Material(
              color: background,
              shape: const CircleBorder(),
              elevation: widget.color == null ? 1 : 4,
              shadowColor: (widget.color ?? Colors.black).withValues(alpha: 0.28),
              child: SizedBox(
                width: 68.r,
                height: 68.r,
                child: Icon(widget.icon, color: foreground, size: 28.r),
              ),
            ),
          ),
        ),
        SizedBox(height: 8.h),
        Text(
          widget.label,
          style: TextStyle(
            fontSize: 13.sp,
            fontWeight: FontWeight.w600,
            color: labelColor,
          ),
        ),
      ],
    );
  }
}
