import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import 'package:iuqt/app/core/extensions/context_extensions.dart';
import 'package:iuqt/app/core/routing/app_routes.dart';
import 'package:iuqt/app/core/theme/app_colors.dart';
import 'package:iuqt/app/core/theme/tone.dart';
import 'package:iuqt/app/modules/chat_module/features/auth/session/viewmodels/session_controller.dart';
import '../models/qr_payload.dart';

const _headerBg =
    'assets/iuqt_icons/chatModuleIcons/bg_gradient_screens/chat_module_main_screens_bg.png';

class QrScanScreen extends ConsumerStatefulWidget {
  const QrScanScreen({super.key});

  @override
  ConsumerState<QrScanScreen> createState() => _QrScanScreenState();
}

class _QrScanScreenState extends ConsumerState<QrScanScreen> {
  final _scanner = MobileScannerController();
  var _handled = false;

  @override
  void dispose() {
    _scanner.dispose();
    super.dispose();
  }

  Future<void> _open(String value) async {
    if (_handled || value.trim().isEmpty) return;
    _handled = true;
    await context.push(AppRoutes.scanResultLocation(value.trim()));
    _handled = false;
  }

  Future<void> _mine() async {
    final profile = ref.read(sessionProvider).value?.profile;
    final username = profile?.username;
    if (profile == null || username == null || username.isEmpty) return;
    final payload = userQrPayload(
      username,
      id: profile.id,
      name: profile.displayName,
      image: profile.profileImage,
    );
    await context.push(
      AppRoutes.qrCodeLocation(
        payload: payload,
        title: profile.displayName ?? username,
        image: profile.profileImage ?? '',
      ),
    );
  }

  Future<void> _album() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (picked == null || !mounted) return;
    BarcodeCapture? capture;
    try {
      capture = await _scanner.analyzeImage(picked.path);
    } catch (_) {
      if (mounted) context.showMessage(context.l10n.scanNoQr);
      return;
    }
    if (!mounted) return;
    final value = capture?.barcodes
        .map((item) => item.rawValue)
        .whereType<String>()
        .where((item) => item.trim().isNotEmpty)
        .firstOrNull;
    if (value == null) {
      context.showMessage(context.l10n.scanNoQr);
      return;
    }
    if (parseQrCode(value) == null) {
      context.showMessage(context.l10n.scanInvalid);
      return;
    }
    await _open(value);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final top = MediaQuery.paddingOf(context).top;
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          DecoratedBox(
            decoration: const BoxDecoration(
              image: DecorationImage(
                image: AssetImage(_headerBg),
                fit: BoxFit.cover,
                alignment: Alignment.topCenter,
              ),
            ),
            child: Padding(
              padding: EdgeInsets.fromLTRB(8.w, top + 4.h, 8.w, 18.h),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => context.pop(),
                    icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
                  ),
                  Expanded(
                    child: Text(
                      l10n.scanScannerTitle,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20.sp,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  // IconButton(
                  //   onPressed: () => context.pop(),
                  //   icon: const Icon(Icons.close, color: Colors.white),
                  // ),
                ],
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: EdgeInsets.fromLTRB(20.w, 18.h, 20.w, 16.h),
              child: Column(
                children: [
                  Text(
                    l10n.scanScannerSubtitle,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: toneMuted(context, const Color(0xFF8B93A7)),
                      fontSize: 14.sp,
                    ),
                  ),
                  SizedBox(height: 16.h),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(28.r),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          MobileScanner(
                            controller: _scanner,
                            onDetect: (capture) {
                              final value = capture.barcodes
                                  .map((item) => item.rawValue)
                                  .whereType<String>()
                                  .where((item) => item.trim().isNotEmpty)
                                  .firstOrNull;
                              if (value == null) return;
                              _open(value);
                            },
                          ),
                          const IgnorePointer(child: _ScanCorners()),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: 16.h),
                  Text(
                    l10n.scanPosition,
                    style: TextStyle(
                      color: toneInk(context, const Color(0xFF241B4B)),
                      fontSize: 15.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(height: 18.h),
                  Row(
                    children: [
                      Expanded(
                        child: _ScanPill(
                          icon: Icons.qr_code_2,
                          label: l10n.scanMyQr,
                          onTap: _mine,
                        ),
                      ),
                      SizedBox(width: 12.w),
                      Expanded(
                        child: _ScanPill(
                          icon: Icons.image_outlined,
                          label: l10n.scanAlbum,
                          onTap: _album,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: MediaQuery.paddingOf(context).bottom),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ScanPill extends StatelessWidget {
  const _ScanPill({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: toneDark(context)
          ? const Color(0xFF241C38)
          : const Color(0xFFF4F1FF),
      borderRadius: BorderRadius.circular(28.r),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(28.r),
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 16.h),
          child: Column(
            children: [
              Icon(icon, color: AppColors.gradientViolet, size: 26.r),
              SizedBox(height: 6.h),
              Text(
                label,
                style: TextStyle(
                  color: AppColors.gradientViolet,
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScanCorners extends StatelessWidget {
  const _ScanCorners();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.all(22.r),
      child: const CustomPaint(painter: _CornerPainter(), child: SizedBox.expand()),
    );
  }
}

class _CornerPainter extends CustomPainter {
  const _CornerPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF7C5CFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    const length = 28.0;
    final path = Path()
      ..moveTo(0, length)
      ..lineTo(0, 0)
      ..lineTo(length, 0)
      ..moveTo(size.width - length, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, length)
      ..moveTo(0, size.height - length)
      ..lineTo(0, size.height)
      ..lineTo(length, size.height)
      ..moveTo(size.width - length, size.height)
      ..lineTo(size.width, size.height)
      ..lineTo(size.width, size.height - length);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
