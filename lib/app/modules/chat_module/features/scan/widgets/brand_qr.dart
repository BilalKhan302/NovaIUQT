import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:qr/qr.dart' as qr;

const _logoAsset =
    'assets/iuqt_icons/chatModuleIcons/login_and_registration_screens_icons/iuqt_logo.svg';

ui.Image? _cachedLogo;
Future<ui.Image?>? _loadingLogo;

/// Branded QR. The payload is whatever the caller encodes; the center mark
/// is always the app logo.
class BrandQr extends StatefulWidget {
  const BrandQr({required this.data, this.size = 220, super.key});

  final String data;
  final double size;

  @override
  State<BrandQr> createState() => _BrandQrState();
}

class _BrandQrState extends State<BrandQr> {
  ui.Image? _logo;
  qr.QrImage? _matrix;

  @override
  void initState() {
    super.initState();
    _matrix = _encode(widget.data);
    _loadLogo();
  }

  @override
  void didUpdateWidget(BrandQr oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.data != widget.data) {
      _matrix = _encode(widget.data);
    }
  }

  qr.QrImage? _encode(String data) {
    if (data.isEmpty) return null;
    try {
      final code = qr.QrCode.fromData(
        data: data,
        errorCorrectLevel: qr.QrErrorCorrectLevel.H,
      );
      return qr.QrImage(code);
    } on Object {
      return null;
    }
  }

  Future<void> _loadLogo() async {
    final image = await (_loadingLogo ??= _decodeLogo());
    if (!mounted || image == null) return;
    setState(() => _logo = image);
  }

  @override
  Widget build(BuildContext context) {
    final matrix = _matrix;
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: matrix == null
          ? null
          : CustomPaint(
              painter: _BrandQrPainter(matrix: matrix, logo: _logo),
              size: Size.square(widget.size),
            ),
    );
  }
}

Future<ui.Image?> _decodeLogo() async {
  if (_cachedLogo != null) return _cachedLogo;
  try {
    final picture = await vg.loadPicture(const SvgAssetLoader(_logoAsset), null);
    final src = picture.size;
    const width = 320.0;
    final height = width * src.height / src.width;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.scale(width / src.width, height / src.height);
    canvas.drawPicture(picture.picture);
    final composed = recorder.endRecording();
    final image = await composed.toImage(width.toInt(), height.ceil());
    picture.picture.dispose();
    composed.dispose();
    _cachedLogo = image;
    return image;
  } on Object {
    return null;
  }
}

class _BrandQrPainter extends CustomPainter {
  const _BrandQrPainter({required this.matrix, required this.logo});

  final qr.QrImage matrix;
  final ui.Image? logo;

  @override
  void paint(Canvas canvas, Size size) {
    final count = matrix.moduleCount;
    final module = size.width / count;
    final center = Offset(size.width / 2, size.height / 2);
    final badgeWidth = size.width * 0.34;
    final badgeHeight = badgeWidth * 0.86;
    final corner = badgeHeight * 0.20;
    final badge = RRect.fromRectAndRadius(
      Rect.fromCenter(center: center, width: badgeWidth, height: badgeHeight),
      Radius.circular(corner),
    );
    final clear = RRect.fromRectAndRadius(
      badge.outerRect.inflate(module),
      Radius.circular(corner + module),
    );

    final dark = Paint()..color = const Color(0xFF241B4B);
    for (var row = 0; row < count; row++) {
      for (var col = 0; col < count; col++) {
        if (!matrix.isDark(row, col)) continue;
        final rect = Rect.fromLTWH(col * module, row * module, module, module);
        if (clear.contains(rect.center)) continue;
        canvas.drawRect(rect, dark);
      }
    }

    canvas.drawRRect(
      badge,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFFC57FD),
            Color(0xFF682BFC),
            Color(0xFF2297FD),
            Color(0xFF44F6FC),
          ],
          stops: [0, 0.25, 0.65, 1],
        ).createShader(badge.outerRect),
    );

    final mark = logo;
    if (mark == null) return;
    final aspect = mark.width / mark.height;
    var destWidth = badgeWidth * 0.72;
    var destHeight = destWidth / aspect;
    final maxHeight = badgeHeight * 0.72;
    if (destHeight > maxHeight) {
      destHeight = maxHeight;
      destWidth = destHeight * aspect;
    }
    canvas.save();
    canvas.clipRRect(badge);
    canvas.drawImageRect(
      mark,
      Rect.fromLTWH(0, 0, mark.width.toDouble(), mark.height.toDouble()),
      Rect.fromCenter(center: center, width: destWidth, height: destHeight),
      Paint()..filterQuality = FilterQuality.high,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_BrandQrPainter oldDelegate) {
    return oldDelegate.logo != logo || oldDelegate.matrix != matrix;
  }
}
