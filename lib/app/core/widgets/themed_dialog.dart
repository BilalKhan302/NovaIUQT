import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:iuqt/app/core/theme/app_colors.dart';
import 'package:iuqt/app/core/theme/tone.dart';

class ThemedAction {
  const ThemedAction({required this.id, required this.label, this.danger = false});

  final String id;
  final String label;
  final bool danger;
}

Future<bool> showThemedConfirm(
  BuildContext context, {
  required String title,
  required String body,
  required String cancel,
  required String confirm,
}) async {
  final result = await showGeneralDialog<bool>(
    context: context,
    barrierDismissible: true,
    barrierLabel: title,
    barrierColor: Colors.black54,
    transitionDuration: const Duration(milliseconds: 180),
    pageBuilder: (context, _, _) => _ThemedCard(
      title: title,
      body: body,
      actions: [
        ThemedAction(id: 'cancel', label: cancel),
        ThemedAction(id: 'ok', label: confirm, danger: true),
      ],
    ),
    transitionBuilder: (context, animation, _, child) {
      return FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.96, end: 1).animate(animation),
          child: child,
        ),
      );
    },
  );
  return result == true;
}

Future<String?> showThemedActions(
  BuildContext context, {
  required String title,
  required String body,
  required List<ThemedAction> actions,
}) {
  return showGeneralDialog<String>(
    context: context,
    barrierDismissible: true,
    barrierLabel: title,
    barrierColor: Colors.black54,
    transitionDuration: const Duration(milliseconds: 180),
    pageBuilder: (context, _, _) => _ThemedCard(
      title: title,
      body: body,
      actions: actions,
    ),
    transitionBuilder: (context, animation, _, child) {
      return FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.96, end: 1).animate(animation),
          child: child,
        ),
      );
    },
  );
}

class _ThemedCard extends StatelessWidget {
  const _ThemedCard({
    required this.title,
    required this.body,
    required this.actions,
  });

  final String title;
  final String body;
  final List<ThemedAction> actions;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Material(
        color: Colors.transparent,
        child: Container(
          width: 320.w,
          margin: EdgeInsets.symmetric(horizontal: 24.w),
          padding: EdgeInsets.fromLTRB(20.w, 22.h, 20.w, 16.h),
          decoration: BoxDecoration(
            color: tonePage(context),
            borderRadius: BorderRadius.circular(22.r),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: toneInk(context, const Color(0xFF241B4B)),
                  fontSize: 18.sp,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (body.trim().isNotEmpty) ...[
                SizedBox(height: 10.h),
                Text(
                  body,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: toneMuted(context, const Color(0xFF8B93A7)),
                    fontSize: 14.sp,
                  ),
                ),
              ],
              SizedBox(height: 16.h),
              for (final action in actions) ...[
                SizedBox(height: 8.h),
                SizedBox(
                  width: double.infinity,
                  child: action.id == 'cancel'
                      ? OutlinedButton(
                          onPressed: () => Navigator.pop(context),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: toneInk(context, const Color(0xFF241B4B)),
                            side: const BorderSide(color: Color(0xFFE4E7EF)),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(22.r),
                            ),
                          ),
                          child: Text(action.label),
                        )
                      : DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: action.danger
                                ? const LinearGradient(
                                    colors: [Color(0xFFE11D48), Color(0xFFFB7185)],
                                  )
                                : AppColors.brandGradientHorizontal,
                            borderRadius: BorderRadius.circular(22.r),
                          ),
                          child: TextButton(
                            onPressed: () => Navigator.pop(
                              context,
                              action.id == 'ok' ? true : action.id,
                            ),
                            child: Text(
                              action.label,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
