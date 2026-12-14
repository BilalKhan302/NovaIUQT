import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../../../core/errors/failure_message.dart';
import '../../../../../../core/extensions/context_extensions.dart';
import '../../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../../core/theme/app_spacing.dart';
import '../../../../../../core/utils/validators.dart';
import '../../../../../../core/widgets/app_widgets.dart';
import '../../../../../../core/widgets/cached_user_image.dart';
import '../../session/viewmodels/session_controller.dart';
import '../models/profile_models.dart';
import '../viewmodels/profile_form_controller.dart';

class ProfileEditScreen extends ConsumerStatefulWidget {
  const ProfileEditScreen({super.key});

  @override
  ConsumerState<ProfileEditScreen> createState() => _ProfileEditScreenState();
}

class _ProfileEditScreenState extends ConsumerState<ProfileEditScreen> {
  late final TextEditingController _username;
  late final TextEditingController _displayName;
  late final TextEditingController _image;
  late final TextEditingController _address;
  String? _gender;
  String? _localError;

  @override
  void initState() {
    super.initState();
    final profile = ref.read(sessionProvider).value?.profile;
    _username = TextEditingController(text: profile?.username ?? '');
    _displayName = TextEditingController(text: profile?.displayName ?? '');
    _image = TextEditingController(text: profile?.profileImage ?? '');
    _address = TextEditingController(text: profile?.address ?? '');
    _gender = profile?.gender;
  }

  @override
  void dispose() {
    _username.dispose();
    _displayName.dispose();
    _image.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    final username = _username.text.trim().toLowerCase();
    if (username.isNotEmpty && !Validators.isUsername(username)) {
      setState(() => _localError = l10n.validationUsername);
      return;
    }
    if (!Validators.isProfileImageUrl(_image.text)) {
      setState(() => _localError = l10n.validationProfileImageUrl);
      return;
    }
    setState(() => _localError = null);
    final previous = ref.read(sessionProvider).value?.profile?.profileImage;
    final saved = await ref
        .read(profileFormProvider.notifier)
        .save(
          UpdateProfileRequest(
            username: username.isEmpty ? null : username,
            displayName: _displayName.text.trim().isEmpty
                ? null
                : _displayName.text.trim(),
            profileImage: _image.text.trim(),
            gender: _gender,
            address: _address.text.trim(),
            includeProfileImage: true,
            includeGender: true,
            includeAddress: true,
          ),
        );
    if (saved && mounted) {
      await evictUserImage(previous);
      await evictUserImage(_image.text.trim());
      if (mounted) context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final form = ref.watch(profileFormProvider);
    final failure = form.failure == null
        ? null
        : failureMessage(l10n, form.failure!);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.profileEditTitle)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          AppTextField(controller: _username, label: l10n.profileUsername),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            controller: _displayName,
            label: l10n.profileDisplayName,
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(controller: _image, label: l10n.profileImageUrl),
          Text(
            l10n.profileImageUrlHelp,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: AppSpacing.md),
          DropdownButtonFormField<String?>(
            initialValue: _gender,
            decoration: InputDecoration(labelText: l10n.profileGender),
            items: [
              DropdownMenuItem(
                value: null,
                child: Text(l10n.profileGenderNone),
              ),
              DropdownMenuItem(
                value: 'male',
                child: Text(l10n.profileGenderMale),
              ),
              DropdownMenuItem(
                value: 'female',
                child: Text(l10n.profileGenderFemale),
              ),
              DropdownMenuItem(
                value: 'non_binary',
                child: Text(l10n.profileGenderNonBinary),
              ),
              DropdownMenuItem(
                value: 'prefer_not_to_say',
                child: Text(l10n.profileGenderPreferNot),
              ),
              DropdownMenuItem(
                value: 'other',
                child: Text(l10n.profileGenderOther),
              ),
            ],
            onChanged: (value) => setState(() => _gender = value),
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            controller: _address,
            label: l10n.profileAddress,
            maxLines: 2,
          ),
          if (_localError != null || failure != null) ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              _localError ?? failure!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          AppButton(
            label: l10n.commonSave,
            busy: form.action == ProfileAction.save,
            onPressed: _save,
          ),
        ],
      ),
    );
  }
}

String genderLabel(AppLocalizations l10n, String? value) {
  return switch (value) {
    'male' => l10n.profileGenderMale,
    'female' => l10n.profileGenderFemale,
    'non_binary' => l10n.profileGenderNonBinary,
    'prefer_not_to_say' => l10n.profileGenderPreferNot,
    'other' => l10n.profileGenderOther,
    _ => l10n.profileGenderNone,
  };
}
