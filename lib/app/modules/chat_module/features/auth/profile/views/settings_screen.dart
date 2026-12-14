import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../../../../core/errors/failure_message.dart';
import '../../../../../../core/extensions/context_extensions.dart';
import '../../../../../../core/localization/models/supported_locale.dart';
import '../../../../../../core/localization/providers/locale_controller.dart';
import '../../../../../../core/routing/app_routes.dart';
import '../../../../../../core/theme/app_colors.dart';
import '../../../../../../core/utils/validators.dart';
import '../../../../../../core/widgets/app_widgets.dart';
import '../../../../../../modules/chat_module/features/conversations/widgets/chat_list_style.dart';
import '../../session/viewmodels/session_controller.dart';
import '../viewmodels/email_controller.dart';

const _settingsIcons = 'assets/iuqt_icons/chatModuleIcons/setting_screen';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final query = _search.text.trim().toLowerCase();
    final locale = ref.watch(localeControllerProvider);
    final language = SupportedLocale.fromCode(
      locale.countryCode == 'CN' ? 'zh_CN' : locale.languageCode,
    ).nativeLabel;
    final top = MediaQuery.viewPaddingOf(context).top;
    final bottom = MediaQuery.paddingOf(context).bottom;
    void later() => context.showMessage(l10n.featureNotReady);
    final account = [
      _SettingRow(
        asset: '$_settingsIcons/account.svg',
        color: const Color(0xFF7C6BF2),
        title: l10n.profileTitle,
        onTap: () => context.push(AppRoutes.personalInfo),
      ),
      _SettingRow(
        asset: '$_settingsIcons/setting_security.svg',
        color: const Color(0xFF3EC6E0),
        title: l10n.settingsSecurity,
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const _AccountSecurityScreen()),
          );
        },
      ),
      _SettingRow(
        asset: '$_settingsIcons/my_information.svg',
        color: const Color(0xFF8B7CFF),
        title: l10n.settingsMyInfo,
        onTap: later,
      ),
    ];
    final general = [
      _SettingRow(
        asset: '$_settingsIcons/notif9cation_icon.svg',
        color: const Color(0xFF7C6BF2),
        title: l10n.settingsNotifications,
        onTap: later,
      ),
      _SettingRow(
        color: const Color(0xFF5B8DEF),
        icon: Icons.translate,
        title: l10n.settingsLanguage,
        trailing: language,
        onTap: () => _pickLanguage(context, ref),
      ),
      _SettingRow(
        asset: '$_settingsIcons/friend_permission_icon.svg',
        color: const Color(0xFF9B8CFF),
        title: l10n.settingsFriendsPermissions,
        onTap: later,
      ),
      _SettingRow(
        asset: '$_settingsIcons/storage_icon.svg',
        color: const Color(0xFF3EC6E0),
        title: l10n.settingsStorage,
        onTap: later,
      ),
      _SettingRow(
        asset: '$_settingsIcons/more_icon.svg',
        color: const Color(0xFF5AD0E6),
        title: l10n.settingsMore,
        onTap: later,
      ),
    ];
    final features = [
      _SettingRow(
        asset: '$_settingsIcons/chats_icon.svg',
        color: const Color(0xFF8B7CFF),
        title: l10n.settingsChats,
        onTap: later,
      ),
      _SettingRow(
        asset: '$_settingsIcons/audio_icon.svg',
        color: const Color(0xFF7C6BF2),
        title: l10n.settingsCalls,
        onTap: later,
      ),
      _SettingRow(
        asset: '$_settingsIcons/chat_history.svg',
        color: const Color(0xFF6C63FF),
        title: l10n.settingsChatHistory,
        onTap: later,
      ),
      _SettingRow(
        asset: '$_settingsIcons/other_icon.svg',
        color: const Color(0xFF9B8CFF),
        title: l10n.settingsOtherFeatures,
        onTap: later,
      ),
    ];
    final help = [
      _SettingRow(
        asset: '$_settingsIcons/help_and_feedback.svg',
        color: const Color(0xFF7C6BF2),
        title: l10n.settingsFeedback,
        onTap: later,
      ),
      _SettingRow(
        asset: '$_settingsIcons/about.svg',
        color: const Color(0xFF3EC6E0),
        title: l10n.settingsAbout,
        trailing: l10n.settingsVersion('1.0.0'),
        onTap: later,
      ),
    ];
    final sections = [
      _Section(
        asset: '$_settingsIcons/account.svg',
        title: l10n.settingsAccount,
        rows: _match(account, query),
      ),
      _Section(
        asset: '$_settingsIcons/general_setting.svg',
        title: l10n.settingsGeneral,
        rows: _match(general, query),
      ),
      _Section(
        asset: '$_settingsIcons/feature.svg',
        title: l10n.settingsFeatures,
        rows: _match(features, query),
      ),
      _Section(
        asset: '$_settingsIcons/help_and_about_icon.svg',
        title: l10n.settingsHelp,
        rows: _match(help, query),
      ),
    ].where((section) => section.rows.isNotEmpty).toList();
    final showSwitch =
        query.isEmpty || l10n.settingsSwitchAccount.toLowerCase().contains(query);
    final showLogout =
        query.isEmpty || l10n.settingsLogout.toLowerCase().contains(query);
    return Scaffold(
      backgroundColor: const Color(0xFFF4F1FB),
      body: Column(
        children: [
          SizedBox(
            height: top + 72.h,
            width: double.infinity,
            child: DecoratedBox(
              decoration: const BoxDecoration(
                image: DecorationImage(
                  image: AssetImage(chatListHeaderBg),
                  fit: BoxFit.cover,
                  alignment: Alignment.topCenter,
                ),
              ),
              child: Padding(
                padding: EdgeInsets.fromLTRB(8.w, top + 16.h, 8.w, 0),
                child: SizedBox(
                  height: 40.h,
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => context.pop(),
                        icon: Icon(
                          Icons.arrow_back_ios_new,
                          color: Colors.white,
                          size: 18.r,
                        ),
                      ),
                      Expanded(
                        child: Text(
                          l10n.settingsTitle,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 20.sp,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      SizedBox(width: 48.r),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: ListView(
              padding: EdgeInsets.fromLTRB(16.w, 14.h, 16.w, bottom + 16.h),
              children: [
                TextField(
                  controller: _search,
                  onChanged: (_) => setState(() {}),
                  style: TextStyle(
                    color: const Color(0xFF2A2158),
                    fontSize: 15.sp,
                  ),
                  decoration: InputDecoration(
                    hintText: l10n.settingsSearch,
                    hintStyle: TextStyle(
                      color: const Color(0xFF9AA3B2),
                      fontSize: 15.sp,
                    ),
                    prefixIcon: Icon(
                      Icons.search,
                      color: const Color(0xFF9AA3B2),
                      size: 22.r,
                    ),
                    filled: true,
                    fillColor: Colors.white,
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(vertical: 12.h),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24.r),
                      borderSide: BorderSide.none,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24.r),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24.r),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                for (final section in sections) ...[
                  SizedBox(height: 18.h),
                  _SectionLabel(asset: section.asset, title: section.title),
                  SizedBox(height: 8.h),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18.r),
                    ),
                    child: Column(
                      children: [
                        for (var i = 0; i < section.rows.length; i++)
                          _SettingTile(
                            row: section.rows[i],
                            divider: i < section.rows.length - 1,
                          ),
                      ],
                    ),
                  ),
                ],
                if (showSwitch) ...[
                  SizedBox(height: 18.h),
                  _ActionBar(
                    asset: '$_settingsIcons/switch_account.svg',
                    label: l10n.settingsSwitchAccount,
                    color: const Color(0xFF7C3AED),
                    background: const Color(0xFFEDE7FF),
                    onTap: later,
                  ),
                ],
                if (showLogout) ...[
                  SizedBox(height: 12.h),
                  _ActionBar(
                    asset: '$_settingsIcons/log_out.svg',
                    label: l10n.settingsLogout,
                    color: const Color(0xFFF20E24),
                    background: const Color(0xFFFFE8EA),
                    onTap: () => _logout(context, ref),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<_SettingRow> _match(List<_SettingRow> rows, String query) {
    if (query.isEmpty) return rows;
    return [
      for (final row in rows)
        if (row.title.toLowerCase().contains(query)) row,
    ];
  }
}

class _Section {
  const _Section({
    required this.asset,
    required this.title,
    required this.rows,
  });

  final String asset;
  final String title;
  final List<_SettingRow> rows;
}

class _SettingRow {
  const _SettingRow({
    required this.color,
    required this.title,
    required this.onTap,
    this.asset,
    this.icon,
    this.trailing,
  });

  final String? asset;
  final IconData? icon;
  final Color color;
  final String title;
  final String? trailing;
  final VoidCallback onTap;
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.asset, required this.title});

  final String asset;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SvgPicture.asset(asset, width: 18.r, height: 18.r),
        SizedBox(width: 8.w),
        Text(
          title,
          style: TextStyle(
            color: const Color(0xFF6D4AFF),
            fontSize: 15.sp,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

class _SettingTile extends StatelessWidget {
  const _SettingTile({required this.row, required this.divider});

  final _SettingRow row;
  final bool divider;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        InkWell(
          onTap: row.onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
            child: Row(
              children: [
                Container(
                  width: 36.r,
                  height: 36.r,
                  decoration: BoxDecoration(
                    color: row.color,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: row.asset != null
                      ? SvgPicture.asset(
                          row.asset!,
                          width: 18.r,
                          height: 18.r,
                          colorFilter: const ColorFilter.mode(
                            Colors.white,
                            BlendMode.srcIn,
                          ),
                        )
                      : Icon(
                          row.icon ?? Icons.circle,
                          color: Colors.white,
                          size: 18.r,
                        ),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Text(
                    row.title,
                    style: TextStyle(
                      color: const Color(0xFF2A2158),
                      fontSize: 15.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (row.trailing != null)
                  Padding(
                    padding: EdgeInsets.only(right: 6.w),
                    child: Text(
                      row.trailing!,
                      style: TextStyle(
                        color: const Color(0xFF8B93A7),
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                Icon(
                  Icons.chevron_right,
                  color: const Color(0xFFC5CAD6),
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
            color: const Color(0xFFF0F1F5),
          ),
      ],
    );
  }
}

class _ActionBar extends StatelessWidget {
  const _ActionBar({
    required this.asset,
    required this.label,
    required this.color,
    required this.background,
    required this.onTap,
  });

  final String asset;
  final String label;
  final Color color;
  final Color background;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: background,
      borderRadius: BorderRadius.circular(16.r),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16.r),
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 14.h),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SvgPicture.asset(asset, width: 18.r, height: 18.r),
              SizedBox(width: 8.w),
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontSize: 16.sp,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> _pickLanguage(BuildContext context, WidgetRef ref) async {
  final current = ref.read(localeControllerProvider);
  final picked = await showModalBottomSheet<SupportedLocale>(
    context: context,
    backgroundColor: Colors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22.r)),
    ),
    builder: (context) {
      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final item in SupportedLocale.values)
              ListTile(
                title: Text(
                  item.nativeLabel,
                  style: const TextStyle(
                    color: Color(0xFF2A2158),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                trailing: item.locale.languageCode == current.languageCode
                    ? const Icon(Icons.check, color: AppColors.gradientViolet)
                    : null,
                onTap: () => Navigator.pop(context, item),
              ),
          ],
        ),
      );
    },
  );
  if (picked == null) return;
  await ref.read(localeControllerProvider.notifier).setLocale(picked);
}

Future<void> _logout(BuildContext context, WidgetRef ref) async {
  final l10n = context.l10n;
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
}

class _AccountSecurityScreen extends ConsumerStatefulWidget {
  const _AccountSecurityScreen();

  @override
  ConsumerState<_AccountSecurityScreen> createState() =>
      _AccountSecurityScreenState();
}

class _AccountSecurityScreenState extends ConsumerState<_AccountSecurityScreen> {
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
      appBar: AppBar(title: Text(l10n.settingsSecurity)),
      body: ListView(
        padding: EdgeInsets.all(16.w),
        children: [
          Text(profile?.email ?? l10n.profileEmailMissing),
          SizedBox(height: 12.h),
          AppTextField(
            controller: _email,
            label: l10n.profileEmail,
            keyboardType: TextInputType.emailAddress,
          ),
          SizedBox(height: 12.h),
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
          SizedBox(height: 12.h),
          AppTextField(
            controller: _code,
            label: l10n.settingsEmailCode,
            keyboardType: TextInputType.number,
          ),
          SizedBox(height: 12.h),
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
          SizedBox(height: 20.h),
          Text(l10n.settingsServer, style: Theme.of(context).textTheme.titleMedium),
          SizedBox(height: 8.h),
          AppButton(
            label: l10n.settingsServerCheck,
            secondary: true,
            busy: server.checking,
            onPressed: () => ref.read(serverStatusProvider.notifier).check(),
          ),
          if (server.message != null)
            Text(l10n.settingsServerOnline(server.message!)),
          if (serverError != null) Text(serverError),
        ],
      ),
    );
  }
}
