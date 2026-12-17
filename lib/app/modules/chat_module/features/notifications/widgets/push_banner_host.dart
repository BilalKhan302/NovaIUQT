import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/tone.dart';
import '../../auth/session/views/widgets/auth_assets.dart';
import '../viewmodels/push_controller.dart';

class PushBannerHost extends ConsumerWidget {
  const PushBannerHost({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notice = ref.watch(pushControllerProvider).notice;
    if (notice == null) return const SizedBox.shrink();
    final payload = notice.payload;
    final dark = toneDark(context);
    return Stack(
      children: [
        Positioned(
          top: MediaQuery.paddingOf(context).top + 8.h,
          left: 12.w,
          right: 12.w,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(18.r),
              onTap: () => ref.read(pushControllerProvider.notifier).openNotice(),
              child: Ink(
                decoration: BoxDecoration(
                  color: toneCard(context),
                  borderRadius: BorderRadius.circular(18.r),
                  border: Border.all(color: toneLine(context)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: dark ? 0.35 : 0.12),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18.r),
                  child: IntrinsicHeight(
                    child: Row(
                      children: [
                        const _Accent(),
                        SizedBox(width: 12.w),
                        Padding(
                          padding: EdgeInsets.symmetric(vertical: 12.h),
                          child: SvgPicture.asset(
                            AuthAssets.logo,
                            width: 36.r,
                            height: 36.r,
                          ),
                        ),
                        SizedBox(width: 10.w),
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.symmetric(vertical: 12.h),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (payload.headline.isNotEmpty)
                                  Text(
                                    payload.headline,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: toneInk(context, AppColors.ink),
                                      fontSize: 14.sp,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                if (payload.body.isNotEmpty) ...[
                                  SizedBox(height: 2.h),
                                  Text(
                                    payload.body,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: toneMuted(
                                        context,
                                        AppColors.inkMuted,
                                      ),
                                      fontSize: 13.sp,
                                      height: 1.3,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => ref
                              .read(pushControllerProvider.notifier)
                              .dismissNotice(),
                          icon: Icon(
                            Icons.close,
                            size: 18.r,
                            color: toneMuted(context, AppColors.inkMuted),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Accent extends StatelessWidget {
  const _Accent();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: 5,
      child: DecoratedBox(
        decoration: BoxDecoration(gradient: AppColors.brandGradient),
      ),
    );
  }
}
