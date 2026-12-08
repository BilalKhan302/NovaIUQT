import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import 'package:iuqt/app/core/errors/failure_message.dart';
import 'package:iuqt/app/core/extensions/context_extensions.dart';
import 'package:iuqt/app/core/theme/app_colors.dart';
import 'package:iuqt/app/modules/chat_module/features/contacts/models/friend_models.dart';
import 'package:iuqt/app/modules/chat_module/features/contacts/viewmodels/contacts_controller.dart';
import 'package:iuqt/app/modules/chat_module/features/messages/group/viewmodels/group_controller.dart';

const _headerBg =
    'assets/iuqt_icons/chatModuleIcons/bg_gradient_screens/chat_module_main_screens_bg.png';

class ChatAddMembersScreen extends ConsumerStatefulWidget {
  const ChatAddMembersScreen({
    required this.conversationId,
    required this.title,
    required this.memberIds,
    this.imageUrl,
    this.memberCount = 0,
    super.key,
  });

  final String conversationId;
  final String title;
  final Set<String> memberIds;
  final String? imageUrl;
  final int memberCount;

  @override
  ConsumerState<ChatAddMembersScreen> createState() => _ChatAddMembersScreenState();
}

class _ChatAddMembersScreenState extends ConsumerState<ChatAddMembersScreen> {
  final _query = TextEditingController();
  final _picked = <String>{};
  var _saving = false;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    if (_picked.isEmpty || _saving) return;
    setState(() => _saving = true);
    final failure = await ref
        .read(groupInfoProvider(widget.conversationId).notifier)
        .addMembers(_picked.toList());
    if (!mounted) return;
    setState(() => _saving = false);
    if (failure != null) {
      context.showMessage(failureMessage(context.l10n, failure));
      return;
    }
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final friends = ref.watch(contactsProvider).value?.friends ?? const <FriendSummary>[];
    final query = _query.text.trim().toLowerCase();
    final visible = [
      for (final friend in friends)
        if (query.isEmpty || friend.label.toLowerCase().contains(query)) friend,
    ]..sort((a, b) => a.label.toLowerCase().compareTo(b.label.toLowerCase()));
    final image = widget.imageUrl;
    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FC),
      body: Column(
        children: [
          _Header(
            title: l10n.chatGroupAdd,
            child: Row(
              children: [
                CircleAvatar(
                  radius: 22.r,
                  backgroundImage: image != null && image.startsWith('https')
                      ? CachedNetworkImageProvider(image)
                      : null,
                  child: image != null && image.startsWith('https')
                      ? null
                      : const Icon(Icons.groups, color: Colors.white),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppColors.ink,
                          fontSize: 16.sp,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        l10n.chatMemberCount(widget.memberCount),
                        style: TextStyle(color: AppColors.inkMuted, fontSize: 12.sp),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 8.h),
            child: TextField(
              controller: _query,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: l10n.chatSearchHint,
                prefixIcon: const Icon(Icons.search),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 4.h),
            child: Row(
              children: [
                Text(
                  l10n.chatGroupPickFriends,
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.sp),
                ),
                const Spacer(),
                Text(
                  l10n.chatSelectedCount(_picked.length),
                  style: TextStyle(color: AppColors.gradientViolet, fontSize: 13.sp),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: visible.length,
              itemBuilder: (context, index) {
                final friend = visible[index];
                final locked = widget.memberIds.contains(friend.id);
                final checked = locked || _picked.contains(friend.id);
                final letter = friend.label.isEmpty
                    ? '#'
                    : friend.label.characters.first.toUpperCase();
                final previous = index == 0
                    ? ''
                    : visible[index - 1].label.characters.first.toUpperCase();
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (letter != previous)
                      Padding(
                        padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 4.h),
                        child: Text(
                          letter,
                          style: TextStyle(
                            color: AppColors.inkMuted,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ListTile(
                      leading: CircleAvatar(
                        backgroundImage:
                            friend.profileImage != null &&
                                friend.profileImage!.startsWith('https')
                            ? CachedNetworkImageProvider(friend.profileImage!)
                            : null,
                        child:
                            friend.profileImage != null &&
                                friend.profileImage!.startsWith('https')
                            ? null
                            : Text(letter),
                      ),
                      title: Text(friend.label),
                      trailing: Checkbox(
                        value: checked,
                        activeColor: AppColors.gradientViolet,
                        onChanged: locked
                            ? null
                            : (value) {
                                setState(() {
                                  if (value ?? false) {
                                    _picked.add(friend.id);
                                  } else {
                                    _picked.remove(friend.id);
                                  }
                                });
                              },
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 12.h),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: AppColors.brandGradientHorizontal,
                  borderRadius: BorderRadius.circular(28.r),
                ),
                child: SizedBox(
                  width: double.infinity,
                  height: 48.h,
                  child: TextButton(
                    onPressed: _picked.isEmpty || _saving ? null : _add,
                    child: _saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : Text(
                            l10n.chatAddMembersCount(_picked.length),
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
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

class _Header extends StatelessWidget {
  const _Header({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.viewPaddingOf(context).top;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(8.w, top + 4.h, 16.w, 16.h),
      decoration: const BoxDecoration(
        image: DecorationImage(image: AssetImage(_headerBg), fit: BoxFit.cover),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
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
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18.sp,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              SizedBox(width: 48.w),
            ],
          ),
          Container(
            margin: EdgeInsets.only(top: 8.h),
            padding: EdgeInsets.all(12.w),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16.r),
            ),
            child: child,
          ),
        ],
      ),
    );
  }
}
