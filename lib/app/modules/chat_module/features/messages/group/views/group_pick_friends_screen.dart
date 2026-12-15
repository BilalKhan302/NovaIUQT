import 'package:iuqt/app/core/widgets/cached_user_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:iuqt/app/core/config/app_config.dart';
import 'package:iuqt/app/core/extensions/context_extensions.dart';
import 'package:iuqt/app/core/theme/app_colors.dart';
import 'package:iuqt/app/core/theme/tone.dart';
import 'package:iuqt/app/modules/chat_module/features/contacts/models/friend_models.dart';
import 'package:iuqt/app/modules/chat_module/features/contacts/viewmodels/contacts_controller.dart';

const _headerBg =
    'assets/iuqt_icons/chatModuleIcons/bg_gradient_screens/chat_module_main_screens_bg.png';

/// Returns the friends to invite when the group is created.
class GroupPickFriendsScreen extends ConsumerStatefulWidget {
  const GroupPickFriendsScreen({required this.selectedIds, super.key});

  final Set<String> selectedIds;

  @override
  ConsumerState<GroupPickFriendsScreen> createState() =>
      _GroupPickFriendsScreenState();
}

class _GroupPickFriendsScreenState
    extends ConsumerState<GroupPickFriendsScreen> {
  late final Set<String> _picked = {...widget.selectedIds};

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final friends = ref.watch(contactsProvider).value?.friends ?? const [];
    final top = MediaQuery.viewPaddingOf(context).top;
    return LightChrome(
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
              child: Row(
                children: [
                  _CircleButton(
                    icon: Icons.arrow_back_ios_new,
                    onPressed: () => Navigator.pop(context),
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
                  SizedBox(width: 42.r),
                ],
              ),
            ),
          ),
          Expanded(
            child: friends.isEmpty
                ? Center(child: Text(l10n.contactsEmptyFriends))
                : ListView(
                    children: [
                      for (final friend in friends)
                        ListTile(
                          onTap: () => setState(() {
                            if (_picked.contains(friend.id)) {
                              _picked.remove(friend.id);
                            } else if (_picked.length < 49) {
                              _picked.add(friend.id);
                            }
                          }),
                          leading: _Avatar(friend: friend),
                          title: Text(
                            friend.label,
                            style: TextStyle(
                              color: toneInk(context, const Color(0xFF241B4B)),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          trailing: Icon(
                            _picked.contains(friend.id)
                                ? Icons.check_box_rounded
                                : Icons.check_box_outline_blank_rounded,
                            color: _picked.contains(friend.id)
                                ? AppColors.gradientViolet
                                : const Color(0xFFC5CAD6),
                          ),
                        ),
                    ],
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
                  height: 52.h,
                  child: TextButton(
                    onPressed: () {
                      final chosen = [
                        for (final friend in friends)
                          if (_picked.contains(friend.id)) friend,
                      ];
                      Navigator.pop(context, chosen);
                    },
                    child: Text(
                      l10n.commonDone,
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
    );
  }
}

class _CircleButton extends StatelessWidget {
  const _CircleButton({required this.icon, required this.onPressed});

  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.28),
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: IconButton(
        onPressed: onPressed,
        icon: Icon(icon, color: Colors.white, size: 18.r),
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.friend});

  final FriendSummary friend;

  @override
  Widget build(BuildContext context) {
    final image = _photo(friend.profileImage);
    return CircleAvatar(
      backgroundColor: const Color(0xFFE8EEF8),
      backgroundImage: image == null ? null : cachedUserImage(image),
      child: image == null
          ? const Icon(Icons.person, color: AppColors.gradientViolet)
          : null,
    );
  }
}

String? _photo(String? path) {
  if (path == null || path.isEmpty) return null;
  if (path.startsWith('http')) return path;
  if (path.startsWith('/')) return '${AppConfig.apiBaseUrl}$path';
  return null;
}
