import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/errors/failure_message.dart';
import '../../../../../core/extensions/context_extensions.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/utils/validators.dart';
import '../../../../../core/widgets/app_widgets.dart';
import '../../session/viewmodels/session_controller.dart';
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
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.profileSetupTitle),
        actions: [
          TextButton(
            onPressed: () => ref.read(sessionProvider.notifier).logout(),
            child: Text(l10n.settingsLogout),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          Text(l10n.profileSetupBody),
          const SizedBox(height: AppSpacing.lg),
          AppTextField(controller: _username, label: l10n.profileUsername),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: form.isBusy
                  ? null
                  : () => ref
                        .read(profileFormProvider.notifier)
                        .checkUsername(_username.text),
              child: form.action == ProfileAction.checkUsername
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(l10n.profileCheckUsername),
            ),
          ),
          if (check != null)
            Text(
              check.isOwn
                  ? l10n.profileUsernameOwn
                  : check.available
                  ? l10n.profileUsernameAvailable
                  : l10n.profileUsernameTaken,
            ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            controller: _displayName,
            label: l10n.profileDisplayName,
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
            label: l10n.profileSave,
            busy: form.action == ProfileAction.save,
            onPressed: form.isBusy ? null : _save,
          ),
        ],
      ),
    );
  }
}
