import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import 'package:iuqt/app/core/errors/failure_message.dart';
import 'package:iuqt/app/core/extensions/context_extensions.dart';
import 'package:iuqt/app/core/routing/app_routes.dart';
import 'package:iuqt/app/core/theme/app_colors.dart';
import 'package:iuqt/app/core/theme/tone.dart';
import 'package:iuqt/app/core/utils/validators.dart';
import 'package:iuqt/app/modules/chat_module/features/scan/widgets/brand_qr.dart';
import 'package:iuqt/app/core/widgets/dismiss_keyboard.dart';
import 'package:iuqt/app/modules/chat_module/features/auth/session/viewmodels/session_controller.dart';
import 'package:iuqt/app/modules/chat_module/features/scan/models/qr_payload.dart';
import '../viewmodels/contacts_controller.dart';

const _headerBg =
    'assets/iuqt_icons/chatModuleIcons/bg_gradient_screens/chat_module_main_screens_bg.png';

class NewFriendsScreen extends ConsumerStatefulWidget {
  const NewFriendsScreen({super.key});

  @override
  ConsumerState<NewFriendsScreen> createState() => _NewFriendsScreenState();
}

class _NewFriendsScreenState extends ConsumerState<NewFriendsScreen> {
  final _query = TextEditingController();
  final _searchFocus = FocusNode();

  @override
  void deactivate() {
    _searchFocus.unfocus();
    super.deactivate();
  }

  @override
  void dispose() {
    _query.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final l10n = context.l10n;
    final raw = _query.text.trim();
    if (raw.isEmpty) return;
    _searchFocus.unfocus();
    final digits = RegExp(r'^\+?[\d\s-]{7,}$').hasMatch(raw);
    if (digits && Validators.isPhone(raw)) {
      var code = ref.read(sessionProvider).value?.profile?.countryCode ?? '';
      code = code.trim();
      if (code.isNotEmpty && !code.startsWith('+')) code = '+$code';
      if (!Validators.isCountryCode(code)) {
        context.showMessage(l10n.authPhoneInvalid);
        return;
      }
      await ref.read(userSearchProvider.notifier).searchPhone(
        countryCode: code,
        phoneNumber: Validators.normalizePhone(raw),
      );
    } else {
      await ref.read(userSearchProvider.notifier).searchUsername(raw);
    }
    if (!mounted) return;
    final result = ref.read(userSearchProvider);
    final user = result.user;
    if (user == null) {
      final failure = result.failure;
      if (failure != null) context.showMessage(failureMessage(l10n, failure));
      return;
    }
    await context.push(
      AppRoutes.friendInfoLocation(
        user.id,
        title: user.label,
        username: user.username,
        image: user.profileImage,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final top = MediaQuery.viewPaddingOf(context).top;
    final profile = ref.watch(sessionProvider).value?.profile;
    final username = profile?.username ?? '';
    final searching = ref.watch(userSearchProvider).searching;
    final payload = username.isEmpty
        ? ''
        : userQrPayload(
            username,
            id: profile?.id,
            name: profile?.label,
            image: profile?.profileImage,
          );
    return DismissKeyboard(
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        backgroundColor: const Color(0xFFF7F8FC),
        body: Column(
          children: [
            Container(
              width: double.infinity,
              padding: EdgeInsets.fromLTRB(8.w, top + 4.h, 8.w, 18.h),
              decoration: const BoxDecoration(
                image: DecorationImage(
                  image: AssetImage(_headerBg),
                  fit: BoxFit.cover,
                  alignment: Alignment.topCenter,
                ),
              ),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => context.pop(),
                    icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
                  ),
                  Expanded(
                    child: Text(
                      l10n.contactsAddTitle,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20.sp,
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
                padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 24.h),
                children: [
                  TextField(
                    controller: _query,
                    focusNode: _searchFocus,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => _search(),
                    cursorColor: AppColors.gradientViolet,
                    decoration: InputDecoration(
                      hintText: l10n.contactsSearchAccount,
                      hintStyle: const TextStyle(color: Color(0xFFB0B6C4)),
                      prefixIcon: searching
                          ? Padding(
                              padding: EdgeInsets.all(12.r),
                              child: SizedBox(
                                width: 18.r,
                                height: 18.r,
                                child: const CircularProgressIndicator(strokeWidth: 2),
                              ),
                            )
                          : const Icon(Icons.search, color: Color(0xFFB0B6C4)),
                      filled: true,
                      fillColor: toneCard(context),
                      isDense: true,
                      contentPadding: EdgeInsets.symmetric(vertical: 14.h),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(28.r),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(28.r),
                        borderSide: BorderSide.none,
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(28.r),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  SizedBox(height: 14.h),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: toneCard(context),
                      borderRadius: BorderRadius.circular(18.r),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x147C3AED),
                          blurRadius: 16,
                          offset: Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        _AddRow(
                          icon: Icons.qr_code_scanner,
                          title: l10n.contactsScanQr,
                          subtitle: l10n.contactsScanQrHint,
                          onTap: () {
                            _searchFocus.unfocus();
                            context.push(AppRoutes.scan);
                          },
                        ),
                        const Divider(height: 1, indent: 68),
                        _AddRow(
                          icon: Icons.contact_phone_outlined,
                          title: l10n.contactsMobile,
                          subtitle: l10n.contactsMobileHint,
                          onTap: () => _searchFocus.requestFocus(),
                        ),
                        const Divider(height: 1, indent: 68),
                        _AddRow(
                          icon: Icons.groups_outlined,
                          title: l10n.contactsFaceToFace,
                          subtitle: l10n.contactsFaceToFaceHint,
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 18.h),
                  if (payload.isNotEmpty)
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: toneCard(context),
                        borderRadius: BorderRadius.circular(18.r),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x147C3AED),
                            blurRadius: 16,
                            offset: Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(16.w, 22.h, 16.w, 18.h),
                        child: Column(
                          children: [
                            BrandQr(data: payload, size: 220.r),
                            SizedBox(height: 14.h),
                            Text(
                              l10n.contactsMyId(username),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: toneMuted(context, const Color(0xFF8B93A7)),
                                fontSize: 14.sp,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddRow extends StatelessWidget {
  const _AddRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18.r),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 14.h),
        child: Row(
          children: [
            Container(
              width: 42.r,
              height: 42.r,
              decoration: BoxDecoration(
                color: toneDark(context)
                    ? const Color(0xFF2A2048)
                    : const Color(0xFFF3E8FF),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: AppColors.gradientViolet, size: 22.r),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: toneInk(context, const Color(0xFF3D2E86)),
                      fontWeight: FontWeight.w800,
                      fontSize: 15.sp,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: toneMuted(context, const Color(0xFF8B93A7)),
                      fontSize: 12.sp,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: const Color(0xFFC5CAD6), size: 22.r),
          ],
        ),
      ),
    );
  }
}
