import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../../core/extensions/context_extensions.dart';
import '../../../../../core/routing/app_routes.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../chat_module/features/scan/models/qr_payload.dart';
import '../../session/viewmodels/session_controller.dart';
import 'profile_edit_screen.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final profile = ref.watch(sessionProvider).value?.profile;
    final image = profile?.profileImage;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.profileTitle),
        actions: [
          IconButton(
            tooltip: l10n.settingsTitle,
            onPressed: () => context.push(AppRoutes.settings),
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.lg + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          Center(
            child: Hero(
              tag: 'profile-avatar',
              child: CircleAvatar(
                radius: 42,
                backgroundImage: image != null && image.startsWith('https')
                    ? CachedNetworkImageProvider(image)
                    : null,
                child: image == null || !image.startsWith('https')
                    ? const Icon(Icons.person, size: 36)
                    : null,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            profile?.label ?? l10n.profileTitle,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: AppSpacing.lg),
          _Row(label: l10n.profileUsername, value: profile?.username ?? '—'),
          _Row(
            label: l10n.profileDisplayName,
            value: profile?.displayName ?? '—',
          ),
          _Row(
            label: l10n.profilePhone,
            value: '${profile?.countryCode ?? ''} ${profile?.phoneNumber ?? ''}'
                .trim(),
          ),
          _Row(
            label: l10n.profileEmail,
            value: profile?.email ?? l10n.profileEmailMissing,
          ),
          _Row(
            label: l10n.profileEmail,
            value: profile?.emailVerified == true
                ? l10n.profileEmailVerified
                : l10n.profileEmailUnverified,
          ),
          _Row(
            label: l10n.profileHomeCountry,
            value: profile?.homeCountry ?? '—',
          ),
          _Row(
            label: l10n.profileGender,
            value: genderLabel(l10n, profile?.gender),
          ),
          _Row(label: l10n.profileAddress, value: profile?.address ?? '—'),
          const SizedBox(height: AppSpacing.lg),
          FilledButton(
            onPressed: () => context.push(AppRoutes.profileEdit),
            child: Text(l10n.commonEdit),
          ),
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton.icon(
            onPressed: profile?.username == null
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
            icon: const Icon(Icons.qr_code),
            label: Text(l10n.scanMyCode),
          ),
          const SizedBox(height: AppSpacing.sm),
          TextButton.icon(
            onPressed: () => context.push(AppRoutes.scan),
            icon: const Icon(Icons.qr_code_scanner),
            label: Text(l10n.scanTitle),
          ),
          if (profile == null)
            TextButton(
              onPressed: () =>
                  ref.read(sessionProvider.notifier).reloadProfile(),
              child: Text(l10n.commonRefresh),
            ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 120, child: Text(label)),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}
