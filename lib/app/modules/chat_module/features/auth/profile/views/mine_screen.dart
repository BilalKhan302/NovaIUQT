import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import 'package:iuqt/app/core/extensions/context_extensions.dart';
import 'package:iuqt/app/core/routing/app_routes.dart';
import 'package:iuqt/app/core/storage/preferences_service.dart';
import 'package:iuqt/app/core/theme/theme_controller.dart';
import 'package:iuqt/app/core/theme/tone.dart';
import 'package:iuqt/app/core/widgets/cached_user_image.dart';
import 'package:iuqt/app/modules/chat_module/features/scan/models/qr_payload.dart';
import 'package:iuqt/app/shared/models/user_profile.dart';
import 'package:iuqt/app/shared/widgets/module_page.dart';
import '../../session/viewmodels/session_controller.dart';
import 'profile_edit_screen.dart';
import 'profile_photo.dart';

class MineScreen extends ConsumerWidget {
  const MineScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final profile = ref.watch(sessionProvider).value?.profile;
    final localPhoto = ref.watch(profileLocalPhotoProvider);
    final mode = ref.watch(themeControllerProvider);
    final platformDark =
        MediaQuery.platformBrightnessOf(context) == Brightness.dark;
    final dark =
        mode == ThemeMode.dark || (mode == ThemeMode.system && platformDark);
    void later() => context.showMessage(l10n.featureNotReady);
    return TabGradientPage(
      title: l10n.navMine,
      children: [
        ModuleCard(
          child: _ProfileCard(
            profile: profile,
            localPhoto: localPhoto,
            onOpen: () => context.push(AppRoutes.personalInfo),
            onCamera: () => pickProfilePhoto(context, ref),
            onQr: profile?.username == null
                ? null
                : () => context.push(
                    AppRoutes.qrCodeLocation(
                      payload: userQrPayload(
                        profile!.username!,
                        id: profile.id,
                        name: profile.label,
                        image: profile.profileImage,
                      ),
                      title: profile.label,
                      subtitle: '@${profile.username}',
                      image: profile.profileImage ?? '',
                    ),
                  ),
          ),
        ),
        ModuleCard(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
            child: Row(
              children: [
                Container(
                  width: 44.r,
                  height: 44.r,
                  decoration: const BoxDecoration(
                    color: Color(0xFFFFF3D6),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.wb_sunny_outlined,
                    color: const Color(0xFFFF9F1A),
                    size: 22.r,
                  ),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.mineTheme,
                        style: TextStyle(
                          color: toneInk(context, const Color(0xFF2A2158)),
                          fontSize: 15.sp,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: 2.h),
                      Text(
                        l10n.mineThemeBody,
                        style: TextStyle(
                          color: toneMuted(context, const Color(0xFF8B93A7)),
                          fontSize: 12.sp,
                        ),
                      ),
                    ],
                  ),
                ),
                _ThemeSwitch(
                  dark: dark,
                  onChanged: (next) {
                    ref
                        .read(themeControllerProvider.notifier)
                        .setPreference(
                          next ? ThemePreference.dark : ThemePreference.light,
                        );
                  },
                ),
              ],
            ),
          ),
        ),
        ModuleCard(
          child: Column(
            children: [
              ModuleMenuRow(
                color: const Color(0xFF3B82F6),
                icon: Icons.diamond_outlined,
                title: l10n.mineDiamonds,
                onTap: later,
                showDivider: true,
              ),
              ModuleMenuRow(
                color: const Color(0xFFFF8C32),
                icon: Icons.image_outlined,
                title: l10n.minePosts,
                onTap: later,
                showDivider: true,
              ),
              ModuleMenuRow(
                color: const Color(0xFF34D399),
                icon: Icons.credit_card,
                title: l10n.mineCard,
                onTap: later,
                showDivider: true,
              ),
              ModuleMenuRow(
                color: const Color(0xFF8B5CF6),
                icon: Icons.headset_mic_outlined,
                title: l10n.mineSupport,
                onTap: later,
              ),
            ],
          ),
        ),
        ModuleCard(
          child: ModuleMenuRow(
            color: const Color(0xFF3B82F6),
            icon: Icons.settings,
            title: l10n.settingsTitle,
            onTap: () => context.push(AppRoutes.settings),
          ),
        ),
      ],
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({
    required this.profile,
    required this.localPhoto,
    required this.onOpen,
    required this.onCamera,
    required this.onQr,
  });

  final UserProfile? profile;
  final String? localPhoto;
  final VoidCallback onOpen;
  final VoidCallback onCamera;
  final VoidCallback? onQr;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final image = profile?.profileImage;
    final username = profile?.username;
    return InkWell(
      onTap: onOpen,
      borderRadius: BorderRadius.circular(22.r),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 16.h),
        child: Row(
          children: [
            GestureDetector(
              onTap: onCamera,
              behavior: HitTestBehavior.opaque,
              child: _Avatar(image: image, localPhoto: localPhoto),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    profile?.label ?? l10n.navMine,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: toneInk(context, const Color(0xFF2A2158)),
                      fontSize: 18.sp,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    l10n.mineId(
                      username == null || username.isEmpty ? '—' : username,
                    ),
                    style: TextStyle(
                      color: toneMuted(context, const Color(0xFF8B93A7)),
                      fontSize: 12.sp,
                    ),
                  ),
                  SizedBox(height: 2.h),
                  Text(
                    l10n.mineGenderLine(genderLabel(l10n, profile?.gender)),
                    style: TextStyle(
                      color: toneMuted(context, const Color(0xFF8B93A7)),
                      fontSize: 12.sp,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: onQr,
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: BoxConstraints(minWidth: 44.r, minHeight: 44.r),
              icon: Icon(
                Icons.qr_code_2,
                color: toneInk(context, const Color(0xFF2A2158)),
                size: 34.r,
              ),
            ),
            Icon(
              Icons.chevron_right,
              color: toneMuted(context, const Color(0xFFB7C0D4)),
              size: 22.r,
            ),
          ],
        ),
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.image, required this.localPhoto});

  final String? image;
  final String? localPhoto;

  @override
  Widget build(BuildContext context) {
    final file = localPhoto != null && localPhoto!.isNotEmpty;
    final photo = file || (image != null && image!.isNotEmpty);
    return SizedBox(
      width: 72.r,
      height: 72.r,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: photo
                    ? null
                    : const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFFC4B5FD), Color(0xFF7C3AED)],
                      ),
                image: file
                    ? DecorationImage(
                        image: FileImage(File(localPhoto!)),
                        fit: BoxFit.cover,
                      )
                    : (photo
                          ? DecorationImage(
                              image: cachedUserImage(image!),
                              fit: BoxFit.cover,
                            )
                          : null),
              ),
              child: photo
                  ? null
                  : Icon(Icons.person, color: Colors.white, size: 36.r),
            ),
          ),
          Positioned(
            right: -2.w,
            bottom: -2.h,
            child: Container(
              width: 26.r,
              height: 26.r,
              decoration: BoxDecoration(
                color: const Color(0xFF7C3AED),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
              ),
              alignment: Alignment.center,
              child: Icon(
                Icons.photo_camera,
                color: Colors.white,
                size: 13.r,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ThemeSwitch extends StatefulWidget {
  const _ThemeSwitch({required this.dark, required this.onChanged});

  final bool dark;
  final ValueChanged<bool> onChanged;

  @override
  State<_ThemeSwitch> createState() => _ThemeSwitchState();
}

class _ThemeSwitchState extends State<_ThemeSwitch>
    with SingleTickerProviderStateMixin {
  late final AnimationController _motion;

  @override
  void initState() {
    super.initState();
    _motion = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 240),
      value: widget.dark ? 0 : 1,
    );
  }

  @override
  void didUpdateWidget(_ThemeSwitch oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.dark == widget.dark) return;
    if (widget.dark) {
      _motion.reverse();
    } else {
      _motion.forward();
    }
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final knob = 28.r;
    return GestureDetector(
      onTap: () {
        if (widget.dark) {
          _motion.forward();
        } else {
          _motion.reverse();
        }
        widget.onChanged(!widget.dark);
      },
      child: Container(
        width: 74.w,
        height: 34.h,
        padding: EdgeInsets.all(3.r),
        decoration: BoxDecoration(
          color: const Color(0xFFE9E0FF),
          borderRadius: BorderRadius.circular(20.r),
        ),
        child: AnimatedBuilder(
          animation: _motion,
          builder: (context, _) {
            final light = _motion.value >= 0.5;
            return Align(
              alignment: Alignment.lerp(
                Alignment.centerLeft,
                Alignment.centerRight,
                _motion.value,
              )!,
              child: Container(
                width: knob,
                height: knob,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: Color(0xFF7A3FF2),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  light ? Icons.wb_sunny_rounded : Icons.nightlight_round,
                  size: 16.r,
                  color: light ? const Color(0xFFFFD54F) : Colors.white,
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
