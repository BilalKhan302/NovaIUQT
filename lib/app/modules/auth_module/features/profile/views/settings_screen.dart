import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/errors/failure_message.dart';
import '../../../../../core/extensions/context_extensions.dart';
import '../../../../../core/localization/models/supported_locale.dart';
import '../../../../../core/localization/providers/locale_controller.dart';
import '../../../../../core/storage/preferences_service.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/theme/theme_controller.dart';
import '../../../../../core/utils/validators.dart';
import '../../../../../core/widgets/app_widgets.dart';
import '../../session/viewmodels/session_controller.dart';
import '../viewmodels/email_controller.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final _email = TextEditingController();
  final _code = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final themeMode = ref.watch(themeControllerProvider);
    final locale = ref.watch(localeControllerProvider);
    final email = ref.watch(emailFormProvider);
    final server = ref.watch(serverStatusProvider);
    final profile = ref.watch(sessionProvider).value?.profile;
    final emailError = email.failure == null
        ? null
        : failureMessage(l10n, email.failure!);
    final serverError = server.failure == null
        ? null
        : failureMessage(l10n, server.failure!);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsTitle)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          Text(
            l10n.settingsAppearance,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.sm),
          SegmentedButton<ThemeMode>(
            segments: [
              ButtonSegment(
                value: ThemeMode.system,
                label: Text(l10n.settingsThemeSystem),
              ),
              ButtonSegment(
                value: ThemeMode.light,
                label: Text(l10n.settingsThemeLight),
              ),
              ButtonSegment(
                value: ThemeMode.dark,
                label: Text(l10n.settingsThemeDark),
              ),
            ],
            selected: {themeMode},
            onSelectionChanged: (value) {
              final mode = value.first;
              final preference = switch (mode) {
                ThemeMode.light => ThemePreference.light,
                ThemeMode.dark => ThemePreference.dark,
                ThemeMode.system => ThemePreference.system,
              };
              ref
                  .read(themeControllerProvider.notifier)
                  .setPreference(preference);
            },
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            l10n.settingsLanguage,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.sm),
          SegmentedButton<SupportedLocale>(
            segments: [
              for (final item in SupportedLocale.values)
                ButtonSegment(value: item, label: Text(item.nativeLabel)),
            ],
            selected: {
              SupportedLocale.fromCode(
                locale.countryCode == 'CN' ? 'zh_CN' : 'en',
              ),
            },
            onSelectionChanged: (value) {
              ref
                  .read(localeControllerProvider.notifier)
                  .setLocale(value.first);
            },
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            l10n.settingsAccount,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(profile?.email ?? l10n.profileEmailMissing),
          const SizedBox(height: AppSpacing.sm),
          AppTextField(
            controller: _email,
            label: l10n.profileEmail,
            keyboardType: TextInputType.emailAddress,
          ),
          const SizedBox(height: AppSpacing.sm),
          AppButton(
            label: l10n.settingsEmailBind,
            busy: email.action == EmailAction.bind,
            onPressed: email.isBusy
                ? null
                : () {
                    if (!Validators.isEmail(_email.text)) {
                      context.showMessage(l10n.validationEmail);
                      return;
                    }
                    ref.read(emailFormProvider.notifier).bind(_email.text);
                  },
          ),
          const SizedBox(height: AppSpacing.sm),
          AppTextField(
            controller: _code,
            label: l10n.settingsEmailCode,
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: AppSpacing.sm),
          AppButton(
            label: l10n.settingsEmailVerify,
            secondary: true,
            busy: email.action == EmailAction.verify,
            onPressed: email.isBusy
                ? null
                : () => ref.read(emailFormProvider.notifier).verify(_code.text),
          ),
          TextButton(
            onPressed: email.isBusy
                ? null
                : () => ref.read(emailFormProvider.notifier).resend(),
            child: email.action == EmailAction.resend
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(l10n.settingsEmailResend),
          ),
          if (email.notice != null) Text(email.notice!),
          if (emailError != null)
            Text(
              emailError,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            l10n.settingsServer,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.sm),
          AppButton(
            label: l10n.settingsServerCheck,
            secondary: true,
            busy: server.checking,
            onPressed: () => ref.read(serverStatusProvider.notifier).check(),
          ),
          if (server.message != null)
            Text(l10n.settingsServerOnline(server.message!)),
          if (serverError != null) Text(serverError),
          const SizedBox(height: AppSpacing.xl),
          AppButton(
            label: l10n.settingsLogout,
            onPressed: () async {
              final confirmed = await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  title: Text(l10n.settingsLogoutTitle),
                  content: Text(l10n.settingsLogoutBody),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: Text(l10n.commonCancel),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: Text(l10n.settingsLogout),
                    ),
                  ],
                ),
              );
              if (confirmed == true) {
                await ref.read(sessionProvider.notifier).logout();
              }
            },
          ),
        ],
      ),
    );
  }
}
