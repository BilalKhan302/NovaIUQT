import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../../../core/errors/failure_message.dart';
import '../../../../../../core/extensions/context_extensions.dart';
import '../../../../../../core/theme/app_colors.dart';
import '../../../../../../core/utils/validators.dart';
import '../../session/viewmodels/session_controller.dart';
import '../../session/views/widgets/auth_gradient_button.dart';
import '../../session/views/widgets/auth_gradient_header.dart';
import '../models/profile_models.dart';
import '../viewmodels/profile_form_controller.dart';

class ProfileSetupScreen extends ConsumerStatefulWidget {
  const ProfileSetupScreen({super.key});

  @override
  ConsumerState<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends ConsumerState<ProfileSetupScreen> {
  final _username = TextEditingController();
  final _displayName = TextEditingController();
  String? _localError;

  @override
  void dispose() {
    _username.dispose();
    _displayName.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    final username = _username.text.trim().toLowerCase();
    if (!Validators.isUsername(username)) {
      setState(() => _localError = l10n.validationUsername);
      return;
    }
    if (_displayName.text.trim().isEmpty) {
      setState(() => _localError = l10n.validationDisplayName);
      return;
    }
    setState(() => _localError = null);
    await ref
        .read(profileFormProvider.notifier)
        .save(
          UpdateProfileRequest(
            username: username,
            displayName: _displayName.text.trim(),
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final form = ref.watch(profileFormProvider);
    final check = form.usernameCheck;
    final failure = form.failure == null
        ? null
        : failureMessage(l10n, form.failure!);
    final checkLabel = check == null
        ? null
        : check.isOwn
        ? l10n.profileUsernameOwn
        : check.available
        ? l10n.profileUsernameAvailable
        : l10n.profileUsernameTaken;
    return AuthScaffold(
      onBack: () => ref.read(sessionProvider.notifier).logout(),
      child: ListView(
        padding: EdgeInsets.fromLTRB(24.w, 8.h, 24.w, 24.h),
        children: [
          Text(
            l10n.profileSetupTitle,
            style: TextStyle(
              fontSize: 28.sp,
              fontWeight: FontWeight.w800,
              height: 1.15,
              color: AppColors.ink,
            ),
          ),
          SizedBox(height: 8.h),
          Text(
            l10n.profileSetupBody,
            style: TextStyle(color: AppColors.inkMuted, fontSize: 14.sp),
          ),
          SizedBox(height: 24.h),
          TextField(
            controller: _username,
            autocorrect: false,
            textInputAction: TextInputAction.next,
            style: TextStyle(color: Colors.black, fontSize: 16.sp),
            cursorColor: Colors.black,
            decoration: _field(l10n.profileUsername),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: form.isBusy
                  ? null
                  : () => ref
                        .read(profileFormProvider.notifier)
                        .checkUsername(_username.text),
              child: form.action == ProfileAction.checkUsername
                  ? SizedBox(
                      width: 18.r,
                      height: 18.r,
                      child: const CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(
                      l10n.profileCheckUsername,
                      style: const TextStyle(color: AppColors.gradientViolet),
                    ),
            ),
          ),
          if (checkLabel != null)
            Text(
              checkLabel,
              style: TextStyle(
                color: check?.available == true
                    ? const Color(0xFF1F8A4C)
                    : AppColors.danger,
                fontSize: 13.sp,
              ),
            ),
          SizedBox(height: 12.h),
          TextField(
            controller: _displayName,
            textInputAction: TextInputAction.done,
            style: TextStyle(color: Colors.black, fontSize: 16.sp),
            cursorColor: Colors.black,
            decoration: _field(l10n.profileDisplayName),
          ),
          if (_localError != null || failure != null) ...[
            SizedBox(height: 12.h),
            Text(
              _localError ?? failure!,
              style: TextStyle(color: AppColors.danger, fontSize: 13.sp),
            ),
          ],
          SizedBox(height: 24.h),
          AuthGradientButton(
            label: l10n.profileSave,
            loading: form.action == ProfileAction.save,
            onPressed: form.isBusy ? null : _save,
          ),
        ],
      ),
    );
  }
}

InputDecoration _field(String hint) {
  return InputDecoration(
    hintText: hint,
    hintStyle: TextStyle(color: AppColors.inkMuted, fontSize: 16.sp),
    filled: true,
    fillColor: const Color(0xFFF4F6FB),
    contentPadding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16.r),
      borderSide: BorderSide.none,
    ),
  );
}
