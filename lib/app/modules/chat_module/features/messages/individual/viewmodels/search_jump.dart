import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:iuqt/app/core/extensions/context_extensions.dart';
import 'package:iuqt/app/core/theme/app_colors.dart';
import 'package:iuqt/app/core/theme/tone.dart';

/// The search hits the open chat can step through.
/// Index 0 is the newest match. Before moves to an older hit.
class SearchJump {
  const SearchJump({
    required this.conversationId,
    required this.messageIds,
    required this.index,
  });

  final String conversationId;
  final List<String> messageIds;
  final int index;

  String get messageId => messageIds[index];
  bool get canBefore => index < messageIds.length - 1;
  bool get canAfter => index > 0;
}

class SearchJumpController extends Notifier<SearchJump?> {
  @override
  SearchJump? build() => null;

  void show({
    required String conversationId,
    required List<String> messageIds,
    required int index,
  }) {
    if (messageIds.isEmpty) {
      state = null;
      return;
    }
    final spot = index.clamp(0, messageIds.length - 1);
    state = SearchJump(
      conversationId: conversationId,
      messageIds: messageIds,
      index: spot,
    );
  }

  void clear() => state = null;

  /// Positive moves to an older hit. Negative moves to a newer hit.
  void step(int delta) {
    final current = state;
    if (current == null) return;
    final next = current.index + delta;
    if (next < 0 || next >= current.messageIds.length) return;
    state = SearchJump(
      conversationId: current.conversationId,
      messageIds: current.messageIds,
      index: next,
    );
  }
}

final searchJumpProvider = NotifierProvider<SearchJumpController, SearchJump?>(
  SearchJumpController.new,
);

class SearchJumpBar extends StatelessWidget {
  const SearchJumpBar({
    required this.index,
    required this.total,
    required this.onBefore,
    required this.onAfter,
    this.onClose,
    super.key,
  });

  final int index;
  final int total;
  final VoidCallback? onBefore;
  final VoidCallback? onAfter;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final ink = toneInk(context, const Color(0xFF241B4B));
    return Material(
      color: toneCard(context),
      child: Padding(
        padding: EdgeInsets.fromLTRB(8.w, 6.h, 4.w, 6.h),
        child: Row(
          children: [
            _JumpButton(
              icon: Icons.keyboard_arrow_up,
              label: l10n.chatJumpBefore,
              onTap: onBefore,
            ),
            SizedBox(width: 4.w),
            _JumpButton(
              icon: Icons.keyboard_arrow_down,
              label: l10n.chatJumpAfter,
              onTap: onAfter,
            ),
            Expanded(
              child: Text(
                l10n.chatJumpCount(index + 1, total),
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: ink,
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (onClose != null)
              IconButton(
                onPressed: onClose,
                icon: Icon(Icons.close, color: ink, size: 20.r),
              ),
          ],
        ),
      ),
    );
  }
}

class _JumpButton extends StatelessWidget {
  const _JumpButton({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    final color = enabled ? AppColors.gradientViolet : const Color(0xFFC5CAD3);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16.r),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 22.r),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 11.sp,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
