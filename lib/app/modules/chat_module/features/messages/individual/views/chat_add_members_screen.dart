import 'package:iuqt/app/core/widgets/cached_user_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import 'package:iuqt/app/core/config/app_config.dart';
import 'package:iuqt/app/core/errors/failure_message.dart';
import 'package:iuqt/app/core/extensions/context_extensions.dart';
import 'package:iuqt/app/core/theme/app_colors.dart';
import 'package:iuqt/app/core/theme/tone.dart';
import 'package:iuqt/app/core/widgets/dismiss_keyboard.dart';
import 'package:iuqt/app/modules/chat_module/features/contacts/models/friend_models.dart';
import 'package:iuqt/app/modules/chat_module/features/contacts/viewmodels/contacts_controller.dart';
import 'package:iuqt/app/modules/chat_module/features/messages/group/viewmodels/group_controller.dart';

const _headerBg =
    'assets/iuqt_icons/chatModuleIcons/bg_gradient_screens/chat_module_main_screens_bg.png';

const _avatarColors = <Color>[
  Color(0xFFFF5A7A),
  Color(0xFF7A3FF2),
  Color(0xFF3B82F6),
  Color(0xFF22C55E),
  Color(0xFFA855F7),
  Color(0xFF14B8A6),
];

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
  ConsumerState<ChatAddMembersScreen> createState() =>
      _ChatAddMembersScreenState();
}

class _ChatAddMembersScreenState extends ConsumerState<ChatAddMembersScreen> {
  final _query = TextEditingController();
  final _picked = <String>{};
  var _saving = false;

  @override
  void deactivate() {
    FocusManager.instance.primaryFocus?.unfocus();
    super.deactivate();
  }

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
    final contacts = ref.watch(contactsProvider);
    final friends = contacts.value?.friends ?? const <FriendSummary>[];
    final query = _query.text.trim().toLowerCase();
    final visible = [
      for (final friend in friends)
        if (query.isEmpty || friend.label.toLowerCase().contains(query))
          friend,
    ]..sort((a, b) => a.label.toLowerCase().compareTo(b.label.toLowerCase()));
    final top = MediaQuery.viewPaddingOf(context).top;
    return LightChrome(
      child: DismissKeyboard(
      child: Scaffold(
      backgroundColor: const Color(0xFFF7F8FC),
      body: Column(
        children: [
          DecoratedBox(
            decoration: const BoxDecoration(
              image: DecorationImage(
                image: AssetImage(_headerBg),
                fit: BoxFit.cover,
                alignment: Alignment.topCenter,
              ),
            ),
            child: Padding(
              padding: EdgeInsets.fromLTRB(16.w, top + 8.h, 16.w, 18.h),
              child: Column(
                children: [
                  Row(
                    children: [
                      Material(
                        color: Colors.white.withValues(alpha: 0.28),
                        shape: const CircleBorder(),
                        clipBehavior: Clip.antiAlias,
                        child: IconButton(
                          onPressed: () => context.pop(),
                          icon: Icon(
                            Icons.arrow_back_ios_new,
                            color: Colors.white,
                            size: 18.r,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          l10n.chatGroupAdd,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18.sp,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      SizedBox(width: 48.r),
                    ],
                  ),
                  SizedBox(height: 16.h),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18.r),
                    ),
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 14.w,
                        vertical: 12.h,
                      ),
                      child: Row(
                        children: [
                          _GroupMark(imageUrl: widget.imageUrl),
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
                                    color: const Color(0xFF241B4B),
                                    fontSize: 16.sp,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  l10n.chatMemberCount(widget.memberCount),
                                  style: TextStyle(
                                    color: const Color(0xFF8B93A7),
                                    fontSize: 12.sp,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              color: const Color(0xFFF3E8FF),
                              borderRadius: BorderRadius.circular(12.r),
                            ),
                            child: Padding(
                              padding: EdgeInsets.all(8.r),
                              child: Icon(
                                Icons.groups_outlined,
                                color: AppColors.gradientViolet,
                                size: 22.r,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(16.w, 14.h, 16.w, 8.h),
            child: TextField(
              controller: _query,
              onChanged: (_) => setState(() {}),
              cursorColor: AppColors.gradientViolet,
              decoration: InputDecoration(
                hintText: l10n.chatSearchHint,
                hintStyle: const TextStyle(color: Color(0xFF9AA3B2)),
                prefixIcon: const Icon(Icons.search, color: Color(0xFF9AA3B2)),
                filled: true,
                fillColor: toneCard(context),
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
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 8.h),
            child: Row(
              children: [
                Text(
                  l10n.chatSelectMembers,
                  style: TextStyle(
                    color: toneInk(context, const Color(0xFF241B4B)),
                    fontWeight: FontWeight.w800,
                    fontSize: 16.sp,
                  ),
                ),
                const Spacer(),
                Text(
                  l10n.chatSelectedCount(_picked.length),
                  style: TextStyle(
                    color: AppColors.gradientViolet,
                    fontWeight: FontWeight.w700,
                    fontSize: 14.sp,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: contacts.isLoading && friends.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : ListView.builder(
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
                          : (visible[index - 1].label.isEmpty
                                ? '#'
                                : visible[index - 1].label.characters.first
                                      .toUpperCase());
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (letter != previous)
                            Container(
                              width: double.infinity,
                              color: toneDark(context)
                                  ? const Color(0xFF241C38)
                                  : const Color(0xFFF3F0FF),
                              padding: EdgeInsets.symmetric(
                                horizontal: 16.w,
                                vertical: 6.h,
                              ),
                              child: Text(
                                letter,
                                style: TextStyle(
                                  color: toneMuted(
                                    context,
                                    const Color(0xFF8B93A7),
                                  ),
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13.sp,
                                ),
                              ),
                            ),
                          ListTile(
                            onTap: locked
                                ? null
                                : () {
                                    setState(() {
                                      if (_picked.contains(friend.id)) {
                                        _picked.remove(friend.id);
                                      } else {
                                        _picked.add(friend.id);
                                      }
                                    });
                                  },
                            leading: _FriendAvatar(friend: friend),
                            title: Text(
                              friend.label,
                              style: TextStyle(
                                color: toneInk(context, const Color(0xFF241B4B)),
                                fontWeight: FontWeight.w600,
                                fontSize: 15.sp,
                              ),
                            ),
                            trailing: Icon(
                              checked
                                  ? Icons.check_box_rounded
                                  : Icons.check_box_outline_blank_rounded,
                              color: checked
                                  ? AppColors.gradientViolet
                                  : const Color(0xFFC5CAD6),
                              size: 26.r,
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
                  gradient: _picked.isEmpty
                      ? null
                      : AppColors.brandGradientHorizontal,
                  color: _picked.isEmpty ? const Color(0xFFD9DDE8) : null,
                  borderRadius: BorderRadius.circular(28.r),
                ),
                child: SizedBox(
                  width: double.infinity,
                  height: 52.h,
                  child: TextButton.icon(
                    onPressed: _picked.isEmpty || _saving ? null : _add,
                    icon: _saving
                        ? const SizedBox.shrink()
                        : Icon(
                            Icons.group_add_outlined,
                            color: Colors.white,
                            size: 20.r,
                          ),
                    label: _saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            l10n.chatAddMembersCount(_picked.length),
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 16.sp,
                            ),
                          ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
      ),
    );
  }
}

class _GroupMark extends StatelessWidget {
  const _GroupMark({this.imageUrl});

  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    final image = _photoUrl(imageUrl);
    return CircleAvatar(
      radius: 22.r,
      backgroundColor: const Color(0xFFE8EEF8),
      backgroundImage: image == null ? null : cachedUserImage(image),
      child: image == null
          ? Icon(Icons.groups, color: AppColors.gradientViolet, size: 22.r)
          : null,
    );
  }
}

class _FriendAvatar extends StatelessWidget {
  const _FriendAvatar({required this.friend});

  final FriendSummary friend;

  @override
  Widget build(BuildContext context) {
    final image = _photoUrl(friend.profileImage);
    final color =
        _avatarColors[friend.label.hashCode.abs() % _avatarColors.length];
    return CircleAvatar(
      radius: 22.r,
      backgroundColor: color,
      backgroundImage: image == null ? null : cachedUserImage(image),
      child: image == null
          ? Icon(Icons.person, color: Colors.white, size: 22.r)
          : null,
    );
  }
}

String? _photoUrl(String? path) {
  if (path == null || path.isEmpty) return null;
  if (path.startsWith('http://') || path.startsWith('https://')) return path;
  if (path.startsWith('/')) return '${AppConfig.apiBaseUrl}$path';
  return null;
}
