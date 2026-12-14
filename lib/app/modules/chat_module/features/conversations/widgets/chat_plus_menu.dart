import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../../core/extensions/context_extensions.dart';
import '../../../../../core/theme/tone.dart';
import 'chat_list_style.dart';

class ChatPlusMenu extends StatelessWidget {
  const ChatPlusMenu({
    required this.onCreateGroup,
    required this.onContacts,
    required this.onScan,
    this.requestCount = 0,
    super.key,
  });

  final VoidCallback onCreateGroup;
  final VoidCallback onContacts;
  final VoidCallback onScan;
  final int requestCount;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final arrow = 10.r;
    return Material(
      color: toneCard(context),
      elevation: 10,
      shadowColor: Colors.black.withValues(alpha: 0.16),
      shape: _MenuBubbleBorder(arrowHeight: arrow, radius: 22.r),
      child: Padding(
        padding: EdgeInsets.only(top: arrow),
        child: SizedBox(
          width: 210.w,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _MenuRow(
                color: const Color(0xFF3D9BFF),
                asset: '$chatListIcons/create_group_icon.svg',
                label: l10n.chatCreateGroup,
                onTap: onCreateGroup,
              ),
              const Divider(height: 1, color: Color(0xFFE8EAF0)),
              _MenuRow(
                color: const Color(0xFFB44CFF),
                asset: '$chatListIcons/contact_icon.svg',
                label: l10n.navContacts,
                count: requestCount,
                onTap: onContacts,
              ),
              const Divider(height: 1, color: Color(0xFFE8EAF0)),
              _MenuRow(
                color: const Color(0xFFFF9A2E),
                asset: '$chatListIcons/scan_icon.svg',
                label: l10n.scanTitle,
                onTap: onScan,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MenuBubbleBorder extends ShapeBorder {
  const _MenuBubbleBorder({required this.arrowHeight, required this.radius});

  final double arrowHeight;
  final double radius;

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) {
    return getOuterPath(rect, textDirection: textDirection);
  }

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    final top = rect.top + arrowHeight;
    final body = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(rect.left, top, rect.right, rect.bottom),
          Radius.circular(radius),
        ),
      );
    final tip = rect.right - 28;
    final arrow = Path()
      ..moveTo(tip - 9, top)
      ..lineTo(tip, rect.top)
      ..lineTo(tip + 9, top)
      ..close();
    return Path.combine(PathOperation.union, body, arrow);
  }

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {}

  @override
  ShapeBorder scale(double t) => this;
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({
    required this.color,
    required this.asset,
    required this.label,
    required this.onTap,
    this.count = 0,
  });

  final Color color;
  final String asset;
  final String label;
  final VoidCallback onTap;
  final int count;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
        child: Row(
          children: [
            Container(
              width: 36.r,
              height: 36.r,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              alignment: Alignment.center,
              child: SvgPicture.asset(asset, width: 16.r, height: 16.r),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  color: toneInk(context, chatInk),
                  fontSize: 16.sp,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (count > 0)
              Container(
                constraints: BoxConstraints(minWidth: 18.r, minHeight: 18.r),
                padding: EdgeInsets.symmetric(horizontal: 5.w),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0xFFE5484D),
                  borderRadius: BorderRadius.circular(10.r),
                ),
                child: Text(
                  count > 99 ? '99+' : '$count',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10.sp,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
