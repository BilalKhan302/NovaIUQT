import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import 'package:iuqt/app/core/errors/failure_message.dart';
import 'package:iuqt/app/core/extensions/context_extensions.dart';
import 'package:iuqt/app/core/localization/generated/app_localizations.dart';
import 'package:iuqt/app/core/routing/app_routes.dart';
import 'package:iuqt/app/core/widgets/cached_user_image.dart';
import 'package:iuqt/app/core/theme/app_colors.dart';
import 'package:iuqt/app/core/theme/tone.dart';
import 'package:iuqt/app/core/utils/validators.dart';
import 'package:iuqt/app/modules/chat_module/features/scan/models/qr_payload.dart';
import 'package:iuqt/app/shared/models/user_profile.dart';
import 'package:iuqt/app/shared/widgets/module_page.dart';
import '../../session/viewmodels/session_controller.dart';
import '../models/profile_models.dart';
import '../viewmodels/profile_form_controller.dart';
import 'profile_edit_screen.dart';
import 'profile_photo.dart';

class PersonalInformationScreen extends ConsumerWidget {
  const PersonalInformationScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final profile = ref.watch(sessionProvider).value?.profile;
    final localPhoto = ref.watch(profileLocalPhotoProvider);
    return ModulePage(
      title: l10n.personalTitle,
      centerTitle: true,
      leading: IconButton(
        onPressed: () => context.pop(),
        padding: EdgeInsets.zero,
        visualDensity: VisualDensity.compact,
        constraints: BoxConstraints.tight(Size(38.r, 36.r)),
        icon: Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 18.r),
      ),
      children: [
        ModuleCard(
          child: Column(
            children: [
              _InfoLine(
                icon: Icons.person,
                label: l10n.personalAvatar,
                leading: _hasAvatar(profile?.profileImage, localPhoto)
                    ? _AvatarThumb(
                        image: profile?.profileImage,
                        local: localPhoto,
                      )
                    : null,
                onTap: () => pickProfilePhoto(context, ref),
              ),
              _InfoLine(
                icon: Icons.person_outline,
                label: l10n.personalName,
                value: _orDash(profile?.displayName),
                onTap: () => _editName(context, ref, profile),
              ),
              _InfoLine(
                icon: Icons.male,
                label: l10n.profileGender,
                value: genderLabel(l10n, profile?.gender),
                onTap: () => _editGender(context, ref, profile),
              ),
              _InfoLine(
                icon: Icons.location_on_outlined,
                label: l10n.personalArea,
                value: _area(l10n, profile?.address),
                onTap: () => _editArea(context, ref, profile),
              ),
              _InfoLine(
                icon: Icons.phone_outlined,
                label: l10n.personalPhone,
                value: _maskPhone(profile?.phoneNumber),
                onTap: () => context.showMessage(l10n.featureNotReady),
              ),
              _InfoLine(
                icon: Icons.badge_outlined,
                label: l10n.personalUserId,
                value: _orDash(profile?.username),
                chevron: false,
                onTap: () => _editUsername(context, ref, profile),
              ),
              _InfoLine(
                icon: Icons.qr_code_2,
                label: l10n.personalQr,
                trailing: Icon(
                  Icons.qr_code_2,
                  color: const Color(0xFF2A2158),
                  size: 28.r,
                ),
                onTap: () => _openQr(context, profile),
              ),
              _InfoLine(
                icon: Icons.edit_outlined,
                label: l10n.personalSign,
                value: l10n.personalSignEmpty,
                divider: false,
                onTap: () => context.showMessage(l10n.featureNotReady),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _editName(
    BuildContext context,
    WidgetRef ref,
    UserProfile? profile,
  ) async {
    final l10n = context.l10n;
    final next = await _textSheet(
      context,
      title: l10n.personalName,
      initial: profile?.displayName ?? '',
    );
    if (next == null || !context.mounted) return;
    if (next.trim().isEmpty) {
      context.showMessage(l10n.validationDisplayName);
      return;
    }
    await _save(context, ref, UpdateProfileRequest(displayName: next.trim()));
  }

  Future<void> _editArea(
    BuildContext context,
    WidgetRef ref,
    UserProfile? profile,
  ) async {
    final next = await _textSheet(
      context,
      title: context.l10n.personalArea,
      initial: profile?.address ?? '',
      maxLines: 2,
    );
    if (next == null || !context.mounted) return;
    await _save(
      context,
      ref,
      UpdateProfileRequest(address: next.trim(), includeAddress: true),
    );
  }

  Future<void> _editUsername(
    BuildContext context,
    WidgetRef ref,
    UserProfile? profile,
  ) async {
    final l10n = context.l10n;
    final next = await _textSheet(
      context,
      title: l10n.personalUserId,
      initial: profile?.username ?? '',
    );
    if (next == null || !context.mounted) return;
    final username = next.trim().toLowerCase();
    if (username == (profile?.username ?? '')) return;
    if (!Validators.isUsername(username)) {
      context.showMessage(l10n.validationUsername);
      return;
    }
    await ref.read(profileFormProvider.notifier).checkUsername(username);
    if (!context.mounted) return;
    final form = ref.read(profileFormProvider);
    if (form.failure != null) {
      context.showMessage(failureMessage(l10n, form.failure!));
      return;
    }
    final check = form.usernameCheck;
    if (check == null || (!check.available && !check.isOwn)) {
      context.showMessage(l10n.profileUsernameTaken);
      return;
    }
    await _save(context, ref, UpdateProfileRequest(username: username));
  }

  Future<void> _editGender(
    BuildContext context,
    WidgetRef ref,
    UserProfile? profile,
  ) async {
    final l10n = context.l10n;
    final picked = await showModalBottomSheet<_GenderPick>(
      context: context,
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22.r)),
      ),
      builder: (context) {
        final options = <(String?, String)>[
          (null, l10n.profileGenderNone),
          ('male', l10n.profileGenderMale),
          ('female', l10n.profileGenderFemale),
          ('non_binary', l10n.profileGenderNonBinary),
          ('prefer_not_to_say', l10n.profileGenderPreferNot),
          ('other', l10n.profileGenderOther),
        ];
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final option in options)
                ListTile(
                  title: Text(
                    option.$2,
                    style: TextStyle(
                      color: const Color(0xFF2A2158),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  trailing:
                      profile?.gender == option.$1 ||
                          (profile?.gender == null && option.$1 == null)
                      ? const Icon(Icons.check, color: AppColors.gradientViolet)
                      : null,
                  onTap: () => Navigator.pop(context, _GenderPick(option.$1)),
                ),
            ],
          ),
        );
      },
    );
    if (picked == null || !context.mounted) return;
    if (picked.value == profile?.gender) return;
    await _save(
      context,
      ref,
      UpdateProfileRequest(gender: picked.value, includeGender: true),
    );
  }

  void _openQr(BuildContext context, UserProfile? profile) {
    final username = profile?.username;
    if (username == null || username.isEmpty) {
      context.showMessage(context.l10n.featureNotReady);
      return;
    }
    context.push(
      AppRoutes.qrCodeLocation(
        payload: userQrPayload(
          username,
          id: profile!.id,
          name: profile.label,
          image: profile.profileImage,
        ),
        title: profile.label,
        subtitle: '@$username',
        image: profile.profileImage ?? '',
      ),
    );
  }

  Future<bool> _save(
    BuildContext context,
    WidgetRef ref,
    UpdateProfileRequest request,
  ) async {
    final ok = await ref.read(profileFormProvider.notifier).save(request);
    if (!ok && context.mounted) {
      final failure = ref.read(profileFormProvider).failure;
      if (failure != null) {
        context.showMessage(failureMessage(context.l10n, failure));
      }
    }
    return ok;
  }
}

class _GenderPick {
  const _GenderPick(this.value);

  final String? value;
}

bool _hasAvatar(String? image, String? local) {
  if (local != null && local.isNotEmpty) return true;
  return image != null && image.isNotEmpty;
}

class _AvatarThumb extends StatelessWidget {
  const _AvatarThumb({this.image, this.local});

  final String? image;
  final String? local;

  @override
  Widget build(BuildContext context) {
    final file = local != null && local!.isNotEmpty;
    final photo = file
        ? FileImage(File(local!))
        : cachedUserImage(image!);
    return ClipRRect(
      borderRadius: BorderRadius.circular(10.r),
      child: Image(
        image: photo,
        width: 36.r,
        height: 36.r,
        fit: BoxFit.cover,
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({
    required this.icon,
    required this.label,
    this.value,
    this.leading,
    this.trailing,
    this.onTap,
    this.chevron = true,
    this.divider = true,
  });

  final IconData icon;
  final String label;
  final String? value;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool chevron;
  final bool divider;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        InkWell(
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 14.h),
            child: Row(
              children: [
                leading ??
                    Container(
                      width: 36.r,
                      height: 36.r,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF2F3F8),
                        borderRadius: BorderRadius.circular(10.r),
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        icon,
                        color: const Color(0xFF5B67F1),
                        size: 18.r,
                      ),
                    ),
                SizedBox(width: 12.w),
                Text(
                  label,
                  style: TextStyle(
                    color: const Color(0xFF2A2158),
                    fontSize: 15.sp,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Text(
                    value ?? '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                    style: TextStyle(
                      color: const Color(0xFF8B93A7),
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                ?trailing,
                if (chevron)
                  Icon(
                    Icons.chevron_right,
                    color: const Color(0xFFB7C0D4),
                    size: 20.r,
                  ),
              ],
            ),
          ),
        ),
        if (divider)
          Divider(
            height: 1,
            indent: 62.w,
            endIndent: 16.w,
            color: toneLine(context),
          ),
      ],
    );
  }
}

Future<String?> _textSheet(
  BuildContext context, {
  required String title,
  required String initial,
  int maxLines = 1,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22.r)),
    ),
    builder: (context) =>
        _FieldSheet(title: title, initial: initial, maxLines: maxLines),
  );
}

class _FieldSheet extends StatefulWidget {
  const _FieldSheet({
    required this.title,
    required this.initial,
    required this.maxLines,
  });

  final String title;
  final String initial;
  final int maxLines;

  @override
  State<_FieldSheet> createState() => _FieldSheetState();
}

class _FieldSheetState extends State<_FieldSheet> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initial,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(16.w, 18.h, 16.w, bottom + 16.h),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.title,
            style: TextStyle(
              color: const Color(0xFF2A2158),
              fontSize: 18.sp,
              fontWeight: FontWeight.w800,
            ),
          ),
          SizedBox(height: 14.h),
          TextField(
            controller: _controller,
            autofocus: true,
            maxLines: widget.maxLines,
            cursorColor: AppColors.gradientViolet,
            style: TextStyle(color: const Color(0xFF2A2158), fontSize: 16.sp),
            decoration: InputDecoration(
              filled: true,
              fillColor: const Color(0xFFF4F6FB),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16.r),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          SizedBox(height: 16.h),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: AppColors.brandGradientHorizontal,
              borderRadius: BorderRadius.circular(24.r),
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => Navigator.pop(context, _controller.text),
                borderRadius: BorderRadius.circular(24.r),
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 14.h),
                  child: Text(
                    context.l10n.commonSave,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String _orDash(String? value) {
  if (value == null || value.trim().isEmpty) return '—';
  return value;
}

String _area(AppLocalizations l10n, String? value) {
  if (value == null || value.trim().isEmpty) return l10n.personalNoAddress;
  return value;
}

String _maskPhone(String? raw) {
  final digits = (raw ?? '').replaceAll(RegExp(r'\D'), '');
  if (digits.isEmpty) return '—';
  if (digits.length <= 5) return digits;
  final hidden = digits.length - 5;
  return '${digits.substring(0, 3)}${'*' * hidden}${digits.substring(digits.length - 2)}';
}
