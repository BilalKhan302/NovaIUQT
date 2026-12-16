import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:path_provider/path_provider.dart';

import 'package:iuqt/app/core/extensions/context_extensions.dart';
import 'package:iuqt/app/core/theme/app_colors.dart';
import 'package:iuqt/app/modules/chat_module/features/scan/widgets/brand_qr.dart';
import 'package:iuqt/app/modules/chat_module/shared/media/chat_media_files.dart';
import '../models/qr_payload.dart';
import 'qr_widgets.dart';

const _headerBg =
    'assets/iuqt_icons/chatModuleIcons/bg_gradient_screens/chat_module_main_screens_bg.png';

class QrCodeScreen extends StatefulWidget {
  const QrCodeScreen({
    required this.payload,
    required this.title,
    required this.subtitle,
    this.imageUrl = '',
    super.key,
  });

  final String payload;
  final String title;
  final String subtitle;
  final String imageUrl;

  @override
  State<QrCodeScreen> createState() => _QrCodeScreenState();
}

class _QrCodeScreenState extends State<QrCodeScreen> {
  final _boundary = GlobalKey();

  Future<void> _save() async {
    final boundary = _boundary.currentContext?.findRenderObject();
    if (!mounted) return;
    if (boundary is! RenderRepaintBoundary) {
      context.showMessage(context.l10n.errorsUnknown);
      return;
    }
    try {
      final image = await boundary.toImage(pixelRatio: 3);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      if (bytes == null || !mounted) return;
      final directory = await getTemporaryDirectory();
      final file = File(
        '${directory.path}/iuqt-qr-${DateTime.now().millisecondsSinceEpoch}.png',
      );
      await file.writeAsBytes(bytes.buffer.asUint8List(), flush: true);
      await ChatMediaFiles.saveToGallery(file.path, video: false);
      if (!mounted) return;
      context.showMessage(context.l10n.mediaSaved, success: true);
    } on StateError {
      if (!mounted) return;
      context.showMessage(context.l10n.errorsPermission);
    } catch (_) {
      if (!mounted) return;
      context.showMessage(context.l10n.errorsUnknown);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final code = parseQrCode(widget.payload);
    final group = code is QrGroupCode;
    final top = MediaQuery.viewPaddingOf(context).top;
    final idLabel = group ? l10n.chatGroupIdLabel((code).id) : widget.subtitle;
    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FC),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(8.w, top + 4.h, 8.w, 18.h),
            decoration: const BoxDecoration(
              image: DecorationImage(image: AssetImage(_headerBg), fit: BoxFit.cover),
            ),
            child: Row(
              children: [
                IconButton(
                  onPressed: () => context.pop(),
                  icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
                ),
                Expanded(
                  child: Text(
                    group ? l10n.scanGroupCode : l10n.scanMyQr,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18.sp,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                SizedBox(width: 48.w),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: EdgeInsets.all(20.w),
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18.r),
                  ),
                  child: Padding(
                    padding: EdgeInsets.all(14.w),
                    child: Row(
                      children: [
                        ScanAvatar(name: widget.title, imageUrl: widget.imageUrl, radius: 24),
                        SizedBox(width: 12.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.subtitle.isEmpty ? widget.title : widget.subtitle,
                                style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.w700),
                              ),
                              Text(
                                idLabel,
                                style: TextStyle(color: AppColors.gradientViolet, fontSize: 13.sp),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: 28.h),
                Center(
                  child: RepaintBoundary(
                    key: _boundary,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18.r),
                      ),
                      child: Padding(
                        padding: EdgeInsets.all(16.w),
                        child: BrandQr(data: widget.payload, size: 220.r),
                      ),
                    ),
                  ),
                ),
                SizedBox(height: 18.h),
                Text(
                  group ? l10n.chatScanToJoin : l10n.chatScanToAdd,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.gradientViolet, fontSize: 15.sp),
                ),
                SizedBox(height: 24.h),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: AppColors.brandGradientHorizontal,
                    borderRadius: BorderRadius.circular(28.r),
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    height: 48.h,
                    child: TextButton.icon(
                      onPressed: _save,
                      icon: const Icon(Icons.download, color: Colors.white),
                      label: Text(
                        l10n.chatSaveQr,
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

String myUserQr(String? username) {
  if (username == null || username.isEmpty) return '';
  return userQrPayload(username);
}
