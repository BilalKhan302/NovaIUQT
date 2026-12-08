import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class BrandRefreshIndicator extends StatefulWidget {
  const BrandRefreshIndicator({
    required this.onRefresh,
    required this.child,
    super.key,
  });

  final RefreshCallback onRefresh;
  final Widget child;

  @override
  State<BrandRefreshIndicator> createState() => _BrandRefreshIndicatorState();
}

class _BrandRefreshIndicatorState extends State<BrandRefreshIndicator> {
  double _pull = 0;
  var _refreshing = false;

  bool _onScroll(ScrollNotification notice) {
    if (notice.metrics.axis != Axis.vertical) return false;
    if (_refreshing) return false;
    if (notice is OverscrollNotification &&
        notice.overscroll < 0 &&
        notice.metrics.pixels <= 0) {
      final next = (_pull - notice.overscroll).clamp(0.0, 88.0);
      if (next != _pull) setState(() => _pull = next);
    } else if (notice is ScrollUpdateNotification &&
        notice.metrics.pixels < 0) {
      final next = (-notice.metrics.pixels).clamp(0.0, 88.0);
      if (next != _pull) setState(() => _pull = next);
    } else if (notice is ScrollEndNotification) {
      if (_pull >= 64) {
        _run();
      } else if (_pull != 0) {
        setState(() => _pull = 0);
      }
    }
    return false;
  }

  Future<void> _run() async {
    setState(() {
      _refreshing = true;
      _pull = 0;
    });
    try {
      await widget.onRefresh();
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final visible = _refreshing || _pull > 6;
    return NotificationListener<ScrollNotification>(
      onNotification: _onScroll,
      child: Stack(
        children: [
          widget.child,
          if (visible)
            Positioned(
              top: 8,
              left: 0,
              right: 0,
              child: Center(
                child: _GradientSpinner(
                  progress: _refreshing ? null : (_pull / 72).clamp(0.08, 1),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _GradientSpinner extends StatelessWidget {
  const _GradientSpinner({required this.progress});

  final double? progress;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 28,
      height: 28,
      child: ShaderMask(
        shaderCallback: (bounds) =>
            AppColors.brandGradient.createShader(bounds),
        child: CircularProgressIndicator(
          strokeWidth: 2.6,
          value: progress,
          color: Colors.white,
        ),
      ),
    );
  }
}
