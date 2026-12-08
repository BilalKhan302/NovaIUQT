import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../../core/errors/app_failure.dart';
import '../../../../../core/errors/failure_message.dart';
import '../../../../../core/extensions/context_extensions.dart';
import '../../../../../core/routing/app_routes.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/utils/validators.dart';
import '../../../../../core/widgets/app_widgets.dart';
import '../../conversations/apis/chat_repository.dart';
import '../viewmodels/contacts_controller.dart';

class ContactsScreen extends ConsumerStatefulWidget {
  const ContactsScreen({super.key});

  @override
  ConsumerState<ContactsScreen> createState() => _ContactsScreenState();
}

class _ContactsScreenState extends ConsumerState<ContactsScreen> {
  final _query = TextEditingController();
  final _country = TextEditingController(text: '+');
  bool _byPhone = false;

  @override
  void dispose() {
    _query.dispose();
    _country.dispose();
    super.dispose();
  }

  Future<void> _openChat(String userId, String title, String? image) async {
    try {
      final created = await ref
          .read(chatRepositoryProvider)
          .createConversation(userId);
      if (!mounted) return;
      context.push(
        AppRoutes.conversationLocation(
          created.id,
          title: title,
          peerId: userId,
          image: image,
        ),
      );
    } on AppFailure catch (failure) {
      if (!mounted) return;
      context.showMessage(failureMessage(context.l10n, failure));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final contacts = ref.watch(contactsProvider);
    final search = ref.watch(userSearchProvider);
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.navContacts),
          actions: [
            IconButton(
              tooltip: l10n.scanTitle,
              onPressed: () => context.push(AppRoutes.scan),
              icon: const Icon(Icons.qr_code_scanner),
            ),
          ],
          bottom: TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: l10n.contactsFriends),
              Tab(text: l10n.contactsReceived),
              Tab(text: l10n.contactsSent),
              Tab(text: l10n.contactsSearchTitle),
            ],
          ),
        ),
        body: contacts.when(
          loading: () => const LoadingBlock(),
          error: (error, _) => ErrorBlock(
            message: error is AppFailure
                ? failureMessage(l10n, error)
                : l10n.errorsUnknown,
            retryLabel: l10n.commonRetry,
            onRetry: () => ref.read(contactsProvider.notifier).refresh(),
          ),
          data: (state) => TabBarView(
            children: [
              _FriendsTab(state: state, onMessage: _openChat),
              _ReceivedTab(state: state),
              _SentTab(state: state),
              _SearchTab(
                query: _query,
                country: _country,
                byPhone: _byPhone,
                search: search,
                onMode: (value) => setState(() => _byPhone = value),
                onMessage: _openChat,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FriendsTab extends ConsumerWidget {
  const _FriendsTab({required this.state, required this.onMessage});

  final ContactsState state;
  final Future<void> Function(String userId, String title, String? image)
  onMessage;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    if (state.friends.isEmpty) {
      return FeatureNotice(
        icon: Icons.people_outline,
        title: l10n.contactsFriends,
        body: l10n.contactsEmptyFriends,
      );
    }
    return ListView.builder(
      itemCount: state.friends.length + 1,
      itemBuilder: (context, index) {
        if (index == state.friends.length) {
          if (!state.hasMore) return const SizedBox(height: AppSpacing.lg);
          return TextButton(
            onPressed: () => ref.read(contactsProvider.notifier).loadMore(),
            child: Text(l10n.commonLoadMore),
          );
        }
        final friend = state.friends[index];
        return ListTile(
          onTap: () => context.push(
            AppRoutes.friendInfoLocation(
              friend.id,
              title: friend.label,
              username: friend.username,
              image: friend.profileImage,
            ),
          ),
          title: Text(friend.label),
          subtitle: friend.friendsSince == null
              ? null
              : Text(
                  l10n.contactsFriendsSince(
                    formatTimestamp(
                      friend.friendsSince!,
                      Localizations.localeOf(context).toString(),
                    ),
                  ),
                ),
          trailing: Wrap(
            spacing: 4,
            children: [
              IconButton(
                tooltip: l10n.contactsMessage,
                onPressed: () =>
                    onMessage(friend.id, friend.label, friend.profileImage),
                icon: const Icon(Icons.chat_outlined),
              ),
              IconButton(
                tooltip: l10n.contactsUnfriend,
                onPressed: () async {
                  final confirmed = await showDialog<bool>(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: Text(l10n.contactsUnfriendTitle),
                      content: Text(l10n.contactsUnfriendBody),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context, false),
                          child: Text(l10n.commonCancel),
                        ),
                        FilledButton(
                          onPressed: () => Navigator.pop(context, true),
                          child: Text(l10n.contactsUnfriend),
                        ),
                      ],
                    ),
                  );
                  if (confirmed == true) {
                    await ref.read(contactsProvider.notifier).remove(friend.id);
                  }
                },
                icon: const Icon(Icons.person_remove_outlined),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ReceivedTab extends ConsumerWidget {
  const _ReceivedTab({required this.state});

  final ContactsState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    if (state.received.isEmpty) {
      return FeatureNotice(
        icon: Icons.inbox_outlined,
        title: l10n.contactsReceived,
        body: l10n.contactsEmptyRequests,
      );
    }
    return ListView(
      children: [
        for (final request in state.received)
          ListTile(
            title: Text(request.username ?? ''),
            subtitle: Text(l10n.contactsStatusReceived),
            trailing: Wrap(
              children: [
                TextButton(
                  onPressed: () =>
                      ref.read(contactsProvider.notifier).accept(request.id),
                  child: Text(l10n.contactsAccept),
                ),
                TextButton(
                  onPressed: () =>
                      ref.read(contactsProvider.notifier).reject(request.id),
                  child: Text(l10n.contactsReject),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _SentTab extends ConsumerWidget {
  const _SentTab({required this.state});

  final ContactsState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    if (state.sent.isEmpty) {
      return FeatureNotice(
        icon: Icons.outbox_outlined,
        title: l10n.contactsSent,
        body: l10n.contactsEmptyRequests,
      );
    }
    return ListView(
      children: [
        for (final request in state.sent)
          ListTile(
            title: Text(request.label),
            subtitle: Text(l10n.contactsStatusSent),
            trailing: TextButton(
              onPressed: () =>
                  ref.read(contactsProvider.notifier).cancel(request.id),
              child: Text(l10n.contactsCancelRequest),
            ),
          ),
      ],
    );
  }
}

class _SearchTab extends ConsumerWidget {
  const _SearchTab({
    required this.query,
    required this.country,
    required this.byPhone,
    required this.search,
    required this.onMode,
    required this.onMessage,
  });

  final TextEditingController query;
  final TextEditingController country;
  final bool byPhone;
  final UserSearchState search;
  final ValueChanged<bool> onMode;
  final Future<void> Function(String userId, String title, String? image)
  onMessage;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final failure = search.failure;
    return ListView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        SegmentedButton<bool>(
          segments: [
            ButtonSegment(
              value: false,
              label: Text(l10n.contactsSearchModeUsername),
            ),
            ButtonSegment(
              value: true,
              label: Text(l10n.contactsSearchModePhone),
            ),
          ],
          selected: {byPhone},
          onSelectionChanged: (value) => onMode(value.first),
        ),
        const SizedBox(height: AppSpacing.md),
        if (byPhone) ...[
          AppTextField(controller: country, label: l10n.authCountryCodeLabel),
          const SizedBox(height: AppSpacing.sm),
        ],
        AppTextField(
          controller: query,
          label: byPhone
              ? l10n.contactsSearchPhone
              : l10n.contactsSearchUsername,
        ),
        const SizedBox(height: AppSpacing.sm),
        AppButton(
          label: l10n.commonSearch,
          busy: search.searching,
          onPressed: () {
            if (byPhone) {
              if (!Validators.isCountryCode(country.text) ||
                  !Validators.isPhone(query.text)) {
                context.showMessage(l10n.validationPhone);
                return;
              }
              ref
                  .read(userSearchProvider.notifier)
                  .searchPhone(
                    countryCode: country.text.trim(),
                    phoneNumber: Validators.normalizePhone(query.text),
                  );
              return;
            }
            if (!Validators.isUsername(query.text.trim().toLowerCase())) {
              context.showMessage(l10n.validationUsername);
              return;
            }
            ref.read(userSearchProvider.notifier).searchUsername(query.text);
          },
        ),
        if (failure != null) ...[
          const SizedBox(height: AppSpacing.md),
          Text(failureMessage(l10n, failure)),
          if (failure.isIncomingFriendRequest)
            TextButton(
              onPressed: () =>
                  ref.read(userSearchProvider.notifier).acceptIncoming(),
              child: Text(l10n.contactsAcceptIncoming),
            ),
          if (failure.code == FailureCode.notFound) Text(l10n.contactsNoUser),
        ],
        if (search.user != null) ...[
          const SizedBox(height: AppSpacing.md),
          ListTile(
            title: Text(search.user!.label),
            subtitle: Text(_statusLabel(l10n, search.status?.status)),
            trailing: search.status?.status == 'friends'
                ? IconButton(
                    tooltip: l10n.contactsMessage,
                    onPressed: () => onMessage(
                      search.user!.id,
                      search.user!.label,
                      search.user!.profileImage,
                    ),
                    icon: const Icon(Icons.chat_outlined),
                  )
                : TextButton(
                    onPressed: search.busy
                        ? null
                        : () => ref
                              .read(userSearchProvider.notifier)
                              .sendRequest(),
                    child: Text(l10n.contactsAddFriend),
                  ),
          ),
        ],
      ],
    );
  }

  String _statusLabel(dynamic l10n, String? status) {
    return switch (status) {
      'friends' => l10n.contactsStatusFriends as String,
      'request_sent' => l10n.contactsStatusSent as String,
      'request_received' => l10n.contactsStatusReceived as String,
      _ => l10n.contactsStatusNone as String,
    };
  }
}
