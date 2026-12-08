import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import 'package:iuqt/app/core/errors/failure_message.dart';
import 'package:iuqt/app/core/extensions/context_extensions.dart';
import 'package:iuqt/app/core/routing/app_routes.dart';
import 'package:iuqt/app/core/theme/app_colors.dart';
import 'package:iuqt/app/modules/chat_module/features/contacts/viewmodels/contacts_controller.dart';
import 'package:iuqt/app/modules/chat_module/features/conversations/viewmodels/conversation_list_controller.dart';
import 'package:iuqt/app/modules/chat_module/features/messages/group/models/group_models.dart';
import 'package:iuqt/app/modules/chat_module/features/messages/group/viewmodels/group_controller.dart';
import 'package:iuqt/app/modules/chat_module/features/messages/individual/viewmodels/thread_controller.dart';
import 'package:iuqt/app/modules/chat_module/features/scan/models/qr_payload.dart';
import 'package:iuqt/app/modules/chat_module/shared/services/chat_store.dart';
import 'chat_add_members_screen.dart';

const _headerBg =
    'assets/iuqt_icons/chatModuleIcons/bg_gradient_screens/chat_module_main_screens_bg.png';
const _infoIcons = 'assets/iuqt_icons/chatModuleIcons/group_info';

class ChatInfoScreen extends ConsumerWidget {
  const ChatInfoScreen({
    required this.conversationId,
    required this.isGroup,
    this.title = '',
    this.peerId,
    this.imageUrl,
    super.key,
  });

  final String conversationId;
  final bool isGroup;
  final String title;
  final String? peerId;
  final String? imageUrl;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final summary = ref
        .watch(conversationListProvider)
        .value
        ?.items
        .where((item) => item.conversationId == conversationId)
        .firstOrNull;
    if (!isGroup) {
      final person = summary?.participant;
      return _InfoBody(
        conversationId: conversationId,
        isGroup: false,
        title: person?.label ?? title,
        subtitle: person?.username == null ? null : '@${person!.username}',
        imageUrl: person?.profileImage ?? imageUrl,
        peerId: person?.userId ?? peerId,
        username: person?.username,
      );
    }
    final info = ref.watch(groupInfoProvider(conversationId));
    return info.when(
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (error, _) => Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(l10n.errorsUnknown)),
      ),
      data: (group) => _InfoBody(
        conversationId: conversationId,
        isGroup: true,
        title: group.name,
        subtitle: l10n.chatMemberCount(group.members.length),
        imageUrl: group.imageUrl,
        group: group,
      ),
    );
  }
}

class _InfoBody extends ConsumerWidget {
  const _InfoBody({
    required this.conversationId,
    required this.isGroup,
    required this.title,
    this.subtitle,
    this.imageUrl,
    this.peerId,
    this.username,
    this.group,
  });

  final String conversationId;
  final bool isGroup;
  final String title;
  final String? subtitle;
  final String? imageUrl;
  final String? peerId;
  final String? username;
  final GroupResponse? group;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final friends = ref.watch(contactsProvider).value?.friends ?? const [];
    String nameFor(String userId) {
      for (final friend in friends) {
        if (friend.id == userId) return friend.label;
      }
      return userId;
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FC),
      body: ListView(
        padding: EdgeInsets.only(bottom: 24.h),
        children: [
          _GradientHeader(
            title: isGroup ? l10n.chatGroupInfo : l10n.chatInfoPrivate,
            name: title,
            subtitle: subtitle,
            imageUrl: imageUrl,
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 0),
            child: _Card(
              children: [
                if (isGroup)
                  _Row(
                    icon: '$_infoIcons/group_notice.svg',
                    title: l10n.chatGroupNotice,
                    subtitle: (group?.description?.isNotEmpty ?? false)
                        ? group!.description!
                        : l10n.chatGroupNoticeHint,
                    onTap: group?.isAdmin == true
                        ? () => _editNotice(context, ref, group!)
                        : null,
                  ),
                _Row(
                  icon: '$_infoIcons/group_or_code.svg',
                  title: l10n.scanGroupCode,
                  subtitle: l10n.chatGroupQrHint,
                  onTap: () => _openQr(context),
                ),
                _Row(
                  icon: '$_infoIcons/group_media.svg',
                  title: l10n.chatGroupMedia,
                  subtitle: l10n.chatGroupMediaHint,
                ),
                _Row(
                  icon: '$_infoIcons/search_icon.svg',
                  title: l10n.chatSearchHistory,
                  subtitle: l10n.chatSearchHistoryHint,
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => _HistorySearch(conversationId: conversationId),
                      ),
                    );
                  },
                ),
                _Row(
                  icon: '$_infoIcons/storage_management.svg',
                  title: l10n.chatStorage,
                  subtitle: l10n.chatStorageHint,
                  onTap: () => _clear(context, ref),
                ),
              ],
            ),
          ),
          if (isGroup && group != null) ...[
            Padding(
              padding: EdgeInsets.fromLTRB(20.w, 18.h, 20.w, 8.h),
              child: Row(
                children: [
                  Text(
                    '${l10n.chatMembers} (${group!.members.length})',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15.sp),
                  ),
                  const Spacer(),
                  if (group!.isAdmin)
                    Text(
                      l10n.chatViewMembers,
                      style: TextStyle(color: AppColors.gradientViolet, fontSize: 13.sp),
                    ),
                ],
              ),
            ),
            SizedBox(
              height: 92.h,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.symmetric(horizontal: 16.w),
                children: [
                  for (final member in group!.members.take(8))
                    _Person(
                      label: nameFor(member.userId),
                      onTap: group!.isAdmin
                          ? () => _memberMenu(context, ref, group!, member.userId)
                          : null,
                    ),
                  if (group!.isAdmin)
                    _Person(
                      label: l10n.chatGroupAdd,
                      add: true,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => ChatAddMembersScreen(
                              conversationId: conversationId,
                              title: title,
                              imageUrl: imageUrl,
                              memberCount: group!.members.length,
                              memberIds: group!.members.map((item) => item.userId).toSet(),
                            ),
                          ),
                        );
                      },
                    ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 0),
              child: TextButton.icon(
                onPressed: () async {
                  final failure = await ref
                      .read(groupInfoProvider(conversationId).notifier)
                      .leave();
                  if (!context.mounted) return;
                  if (failure != null) {
                    context.showMessage(failureMessage(context.l10n, failure));
                    return;
                  }
                  context.go(AppRoutes.chats);
                },
                icon: SvgPicture.asset('$_infoIcons/leave_group.svg', width: 18.r, height: 18.r),
                label: Text(l10n.chatGroupLeave, style: const TextStyle(color: Color(0xFFE35D6A))),
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _openQr(BuildContext context) {
    final l10n = context.l10n;
    if (isGroup && group != null) {
      context.push(
        AppRoutes.qrCodeLocation(
          payload: groupQrPayload(id: group!.id, name: group!.name, image: group!.imageUrl),
          title: l10n.scanGroupCode,
          subtitle: group!.name,
          image: group!.imageUrl ?? '',
        ),
      );
      return;
    }
    final handle = username;
    if (handle == null || handle.isEmpty) return;
    context.push(
      AppRoutes.qrCodeLocation(
        payload: userQrPayload(handle, id: peerId, name: title, image: imageUrl),
        title: title,
        subtitle: '@$handle',
        image: imageUrl ?? '',
      ),
    );
  }

  Future<void> _clear(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.chatClearHistory),
        content: Text(l10n.chatClearHistoryBody),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.commonClose)),
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text(l10n.chatClearHistory)),
        ],
      ),
    );
    if (yes != true) return;
    await ref.read(chatStoreProvider).clearThread(conversationId);
    ref.invalidate(threadProvider(conversationId));
    ref.invalidate(conversationListProvider);
  }

  Future<void> _editNotice(BuildContext context, WidgetRef ref, GroupResponse group) async {
    final controller = TextEditingController(text: group.description ?? '');
    final saved = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.chatGroupNotice),
        content: TextField(controller: controller, maxLines: 3),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(context.l10n.commonClose)),
          TextButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: Text(context.l10n.commonSave),
          ),
        ],
      ),
    );
    controller.dispose();
    if (saved == null) return;
    final failure = await ref
        .read(groupInfoProvider(conversationId).notifier)
        .updateDetails(UpdateGroupRequest(name: group.name, description: saved));
    if (failure != null && context.mounted) {
      context.showMessage(failureMessage(context.l10n, failure));
    }
  }

  Future<void> _memberMenu(
    BuildContext context,
    WidgetRef ref,
    GroupResponse group,
    String userId,
  ) async {
    final l10n = context.l10n;
    final member = group.members.where((item) => item.userId == userId).firstOrNull;
    if (member == null) return;
    final choice = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(member.role == 'admin' ? l10n.chatGroupMakeMember : l10n.chatGroupMakeAdmin),
              onTap: () => Navigator.pop(context, member.role == 'admin' ? 'member' : 'admin'),
            ),
            ListTile(
              title: Text(l10n.chatGroupRemove),
              onTap: () => Navigator.pop(context, 'remove'),
            ),
          ],
        ),
      ),
    );
    if (choice == null) return;
    final notifier = ref.read(groupInfoProvider(conversationId).notifier);
    final failure = choice == 'remove'
        ? await notifier.removeMember(userId)
        : await notifier.setRole(userId, choice);
    if (failure != null && context.mounted) {
      context.showMessage(failureMessage(context.l10n, failure));
    }
  }
}

class _GradientHeader extends StatelessWidget {
  const _GradientHeader({
    required this.title,
    required this.name,
    this.subtitle,
    this.imageUrl,
  });

  final String title;
  final String name;
  final String? subtitle;
  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.viewPaddingOf(context).top;
    final image = imageUrl;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(8.w, top + 4.h, 8.w, 28.h),
      decoration: const BoxDecoration(
        image: DecorationImage(image: AssetImage(_headerBg), fit: BoxFit.cover),
      ),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                onPressed: () => context.pop(),
                icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
              ),
              Expanded(
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white, fontSize: 18.sp, fontWeight: FontWeight.w700),
                ),
              ),
              SizedBox(width: 48.w),
            ],
          ),
          SizedBox(height: 8.h),
          CircleAvatar(
            radius: 42.r,
            backgroundColor: Colors.white,
            backgroundImage: image != null && image.startsWith('https')
                ? CachedNetworkImageProvider(image)
                : null,
            child: image != null && image.startsWith('https')
                ? null
                : Icon(Icons.person, size: 36.r, color: AppColors.gradientViolet),
          ),
          SizedBox(height: 10.h),
          Text(
            name,
            style: TextStyle(color: AppColors.ink, fontSize: 20.sp, fontWeight: FontWeight.w800),
          ),
          if (subtitle != null)
            Text(subtitle!, style: TextStyle(color: AppColors.inkMuted, fontSize: 13.sp)),
        ],
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18.r),
      ),
      child: Column(children: children),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  final String icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: SvgPicture.asset(icon, width: 28.r, height: 28.r),
      title: Text(title, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15.sp)),
      subtitle: Text(
        subtitle,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(color: AppColors.inkMuted, fontSize: 12.sp),
      ),
    );
  }
}

class _Person extends StatelessWidget {
  const _Person({required this.label, this.onTap, this.add = false});

  final String label;
  final VoidCallback? onTap;
  final bool add;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(right: 12.w),
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          width: 64.w,
          child: Column(
            children: [
              CircleAvatar(
                radius: 24.r,
                backgroundColor: add ? const Color(0xFFF3E8FF) : const Color(0xFFE8EEF8),
                child: Icon(add ? Icons.add : Icons.person, color: AppColors.gradientViolet),
              ),
              SizedBox(height: 4.h),
              Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.sp)),
            ],
          ),
        ),
      ),
    );
  }
}

class _HistorySearch extends ConsumerStatefulWidget {
  const _HistorySearch({required this.conversationId});

  final String conversationId;

  @override
  ConsumerState<_HistorySearch> createState() => _HistorySearchState();
}

class _HistorySearchState extends ConsumerState<_HistorySearch> {
  final _query = TextEditingController();
  var _items = const <String>[];

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _search(String value) async {
    final text = value.trim().toLowerCase();
    if (text.isEmpty) {
      setState(() => _items = const []);
      return;
    }
    final messages = await ref.read(chatStoreProvider).latestMessages(widget.conversationId, 200);
    if (!mounted) return;
    setState(() {
      _items = [
        for (final message in messages)
          if ((message.content ?? '').toLowerCase().contains(text)) message.content!,
      ];
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.chatSearchHistory)),
      body: Column(
        children: [
          Padding(
            padding: EdgeInsets.all(16.w),
            child: TextField(
              controller: _query,
              autofocus: true,
              onChanged: _search,
              decoration: InputDecoration(hintText: l10n.chatSearchHint, prefixIcon: const Icon(Icons.search)),
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: _items.length,
              itemBuilder: (context, index) => ListTile(title: Text(_items[index])),
            ),
          ),
        ],
      ),
    );
  }
}
