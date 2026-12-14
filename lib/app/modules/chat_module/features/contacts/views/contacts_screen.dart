import 'package:iuqt/app/core/widgets/cached_user_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import 'package:iuqt/app/core/config/app_config.dart';
import 'package:iuqt/app/core/theme/tone.dart';
import 'package:iuqt/app/core/errors/app_failure.dart';
import 'package:iuqt/app/core/errors/failure_message.dart';
import 'package:iuqt/app/core/extensions/context_extensions.dart';
import 'package:iuqt/app/core/routing/app_routes.dart';
import 'package:iuqt/app/core/theme/app_colors.dart';
import 'package:iuqt/app/core/widgets/dismiss_keyboard.dart';
import '../models/friend_models.dart';
import '../viewmodels/contacts_controller.dart';

const _headerBg =
    'assets/iuqt_icons/chatModuleIcons/bg_gradient_screens/chat_module_main_screens_bg.png';

const _avatarColors = <Color>[
  Color(0xFFFF5A7A),
  Color(0xFF7A3FF2),
  Color(0xFF3B82F6),
  Color(0xFF22C55E),
  Color(0xFFA855F7),
  Color(0xFF14B8A6),
  Color(0xFFF59E0B),
];

const _letters = [
  'A', 'B', 'C', 'D', 'E', 'F', 'G', 'H', 'I', 'J', 'K', 'L', 'M',
  'N', 'O', 'P', 'Q', 'R', 'S', 'T', 'U', 'V', 'W', 'X', 'Y', 'Z', '#',
];

class ContactsScreen extends ConsumerStatefulWidget {
  const ContactsScreen({super.key});

  @override
  ConsumerState<ContactsScreen> createState() => _ContactsScreenState();
}

class _ContactsScreenState extends ConsumerState<ContactsScreen> {
  final _query = TextEditingController();
  final _sectionKeys = <String, GlobalKey>{};
  String? _bubble;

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

  GlobalKey _keyFor(String letter) {
    return _sectionKeys.putIfAbsent(letter, GlobalKey.new);
  }

  void _jump(String letter, Map<String, List<FriendSummary>> groups) {
    final target = _nearest(letter, groups);
    final key = target == null ? null : _sectionKeys[target];
    final current = key?.currentContext;
    if (current != null) {
      Scrollable.ensureVisible(
        current,
        alignment: 0,
        duration: const Duration(milliseconds: 120),
      );
    }
    setState(() => _bubble = letter);
  }

  String? _nearest(String letter, Map<String, List<FriendSummary>> groups) {
    if (groups.containsKey(letter)) return letter;
    final index = _letters.indexOf(letter);
    for (var next = index + 1; next < _letters.length; next++) {
      if (groups.containsKey(_letters[next])) return _letters[next];
    }
    for (var previous = index - 1; previous >= 0; previous--) {
      if (groups.containsKey(_letters[previous])) return _letters[previous];
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final contacts = ref.watch(contactsProvider);
    final top = MediaQuery.viewPaddingOf(context).top;
    final received = contacts.value?.received.length ?? 0;
    return DismissKeyboard(
      child: Scaffold(
      backgroundColor: Colors.white,
      resizeToAvoidBottomInset: false,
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
              padding: EdgeInsets.fromLTRB(16.w, top + 8.h, 8.w, 16.h),
              child: Row(
                children: [
                  _Frosted(
                    icon: Icons.arrow_back_ios_new,
                    onPressed: () {
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.go(AppRoutes.chats);
                      }
                    },
                  ),
                  Expanded(
                    child: Text(
                      l10n.navContacts,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20.sp,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      _Frosted(
                        icon: Icons.more_horiz,
                        onPressed: () => context.push(AppRoutes.friendRequests),
                      ),
                      if (received > 0)
                        Positioned(
                          right: 2,
                          top: 2,
                          child: _Count(received),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: contacts.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => Center(
                child: Text(
                  error is AppFailure
                      ? failureMessage(l10n, error)
                      : l10n.errorsUnknown,
                ),
              ),
              data: (state) {
                final query = _query.text.trim().toLowerCase();
                final friends = [
                  for (final friend in state.friends)
                    if (query.isEmpty ||
                        friend.label.toLowerCase().contains(query))
                      friend,
                ]..sort(
                  (a, b) => a.label.toLowerCase().compareTo(b.label.toLowerCase()),
                );
                final groups = <String, List<FriendSummary>>{};
                for (final friend in friends) {
                  groups.putIfAbsent(_section(friend.label), () => []).add(friend);
                }
                return Stack(
                  children: [
                    ListView(
                      padding: EdgeInsets.only(right: 28.w, bottom: 24.h),
                      children: [
                        Padding(
                          padding: EdgeInsets.fromLTRB(16.w, 8.h, 8.w, 0),
                          child: Row(
                            children: [
                              Expanded(
                                child: _ActionCard(
                                  icon: Icons.groups_outlined,
                                  title: l10n.contactsGroupChat,
                                  subtitle: l10n.contactsGroupChatHint,
                                  onTap: () => context.push(AppRoutes.group),
                                ),
                              ),
                              SizedBox(width: 10.w),
                              Expanded(
                                child: _ActionCard(
                                  icon: Icons.person_add_alt_1,
                                  title: l10n.contactsNewFriends,
                                  subtitle: l10n.contactsNewFriendsHint,
                                  onTap: () => context.push(AppRoutes.newFriends),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Padding(
                          padding: EdgeInsets.fromLTRB(16.w, 10.h, 8.w, 8.h),
                          child: _FaceCard(
                            title: l10n.contactsFaceToFace,
                            subtitle: l10n.contactsFaceToFaceHint,
                          ),
                        ),
                        Padding(
                          padding: EdgeInsets.fromLTRB(16.w, 4.h, 8.w, 8.h),
                          child: TextField(
                            controller: _query,
                            onChanged: (_) => setState(() {}),
                            cursorColor: AppColors.gradientViolet,
                            decoration: InputDecoration(
                              hintText: l10n.contactsSearchChats,
                              hintStyle: const TextStyle(color: Color(0xFF9AA3B2)),
                              prefixIcon: const Icon(
                                Icons.search,
                                color: Color(0xFF9AA3B2),
                              ),
                              filled: true,
                              fillColor: const Color(0xFFF4F6FB),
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
                        if (friends.isEmpty)
                          Padding(
                            padding: EdgeInsets.all(24.w),
                            child: Text(
                              l10n.contactsEmptyFriends,
                              textAlign: TextAlign.center,
                              style: TextStyle(color: toneMuted(context, const Color(0xFF8B93A7))),
                            ),
                          ),
                        for (final letter in _letters)
                          if (groups[letter] != null) ...[
                            Container(
                              key: _keyFor(letter),
                              width: double.infinity,
                              color: const Color(0xFFF7F8FC),
                              padding: EdgeInsets.symmetric(
                                horizontal: 16.w,
                                vertical: 4.h,
                              ),
                              child: Text(
                                letter,
                                style: TextStyle(
                                  color: toneMuted(context, const Color(0xFF8B93A7)),
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13.sp,
                                ),
                              ),
                            ),
                            for (final friend in groups[letter]!)
                              _FriendRow(friend: friend),
                          ],
                        if (state.hasMore)
                          TextButton(
                            onPressed: () =>
                                ref.read(contactsProvider.notifier).loadMore(),
                            child: Text(l10n.commonLoadMore),
                          ),
                      ],
                    ),
                    Positioned(
                      right: 20.w,
                      top: 0,
                      bottom: 0,
                      child: Center(
                        child: _IndexBar(
                        active: groups.keys.toSet(),
                        onLetter: (letter) => _jump(letter, groups),
                        onEnd: () => setState(() => _bubble = null),
                        ),
                      ),
                    ),
                    if (_bubble != null)
                      Center(
                        child: Material(
                          color: AppColors.gradientViolet.withValues(alpha: 0.9),
                          borderRadius: BorderRadius.circular(12.r),
                          child: SizedBox(
                            width: 64.r,
                            height: 64.r,
                            child: Center(
                              child: Text(
                                _bubble!,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 28.sp,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    ),
    );
  }
}

String _section(String label) {
  final trimmed = label.trim();
  if (trimmed.isEmpty) return '#';
  final first = trimmed.characters.first.toUpperCase();
  if (RegExp(r'^[A-Z]$').hasMatch(first)) return first;
  return '#';
}

class _IndexBar extends StatelessWidget {
  const _IndexBar({
    required this.active,
    required this.onLetter,
    required this.onEnd,
  });

  final Set<String> active;
  final ValueChanged<String> onLetter;
  final VoidCallback onEnd;

  void _hit(double dy, double height) {
    if (height <= 0) return;
    final index = (dy / height * _letters.length).floor().clamp(0, _letters.length - 1);
    onLetter(_letters[index]);
  }

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.sizeOf(context).height * 0.48;
    final letterHeight = height / _letters.length;
    return SizedBox(
      width: 16,
      height: height,
      child: GestureDetector(
        onTapDown: (details) => _hit(details.localPosition.dy, height),
        onVerticalDragDown: (details) => _hit(details.localPosition.dy, height),
        onVerticalDragUpdate: (details) => _hit(details.localPosition.dy, height),
        onVerticalDragEnd: (_) => onEnd(),
        onTapUp: (_) => onEnd(),
        onTapCancel: onEnd,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final letter in _letters)
              SizedBox(
                height: letterHeight,
                child: Center(
                  child: Text(
                    letter,
                    style: TextStyle(
                      fontSize: 10,
                      height: 1,
                      fontWeight: FontWeight.w700,
                      color: active.contains(letter)
                          ? AppColors.gradientViolet
                          : const Color(0xFF8B93A7),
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

class _FriendRow extends StatelessWidget {
  const _FriendRow({required this.friend});

  final FriendSummary friend;

  @override
  Widget build(BuildContext context) {
    final image = _photo(friend.profileImage);
    final color = _avatarColors[friend.label.hashCode.abs() % _avatarColors.length];
    return InkWell(
      onTap: () => context.push(
        AppRoutes.friendInfoLocation(
          friend.id,
          title: friend.label,
          username: friend.username,
          image: friend.profileImage,
          friend: true,
        ),
      ),
      child: Padding(
        padding: EdgeInsets.only(left: 16.w),
        child: Row(
          children: [
            CircleAvatar(
              radius: 22.r,
              backgroundColor: color,
              backgroundImage: image == null ? null : cachedUserImage(image),
              child: image == null
                  ? Icon(Icons.person, color: Colors.white, size: 22.r)
                  : null,
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Container(
                padding: EdgeInsets.symmetric(vertical: 16.h),
                decoration: const BoxDecoration(
                  border: Border(bottom: BorderSide(color: Color(0xFFEEF1F6))),
                ),
                child: Text(
                  friend.label,
                  style: TextStyle(
                    color: toneInk(context, const Color(0xFF241B4B)),
                    fontWeight: FontWeight.w600,
                    fontSize: 16.sp,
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

class _ActionCard extends StatelessWidget {
  const _ActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 1,
      shadowColor: const Color(0x337C3AED),
      borderRadius: BorderRadius.circular(18.r),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18.r),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 12.h),
          child: Row(
            children: [
              Container(
                width: 36.r,
                height: 36.r,
                decoration: const BoxDecoration(
                  color: Color(0xFFF3E8FF),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: AppColors.gradientViolet, size: 20.r),
              ),
              SizedBox(width: 8.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: toneInk(context, const Color(0xFF241B4B)),
                        fontWeight: FontWeight.w800,
                        fontSize: 13.sp,
                      ),
                    ),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: toneMuted(context, const Color(0xFF8B93A7)),
                        fontSize: 11.sp,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: const Color(0xFFC5CAD6), size: 18.r),
            ],
          ),
        ),
      ),
    );
  }
}

class _FaceCard extends StatelessWidget {
  const _FaceCard({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 1,
      shadowColor: const Color(0x337C3AED),
      borderRadius: BorderRadius.circular(18.r),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 12.h),
        child: Row(
          children: [
            Container(
              width: 36.r,
              height: 36.r,
              decoration: const BoxDecoration(
                color: Color(0xFFF3E8FF),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.qr_code_scanner,
                color: AppColors.gradientViolet,
                size: 20.r,
              ),
            ),
            SizedBox(width: 10.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: toneInk(context, const Color(0xFF241B4B)),
                      fontWeight: FontWeight.w800,
                      fontSize: 14.sp,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: toneMuted(context, const Color(0xFF8B93A7)),
                      fontSize: 12.sp,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: const Color(0xFFC5CAD6), size: 18.r),
          ],
        ),
      ),
    );
  }
}

class _Frosted extends StatelessWidget {
  const _Frosted({required this.icon, required this.onPressed});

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

class _Count extends StatelessWidget {
  const _Count(this.count);

  final int count;

  @override
  Widget build(BuildContext context) {
    final label = count > 99 ? '99+' : '$count';
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 1.h),
      constraints: BoxConstraints(minWidth: 16.r, minHeight: 16.r),
      decoration: const BoxDecoration(
        color: Color(0xFFFF3B30),
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        label,
        style: TextStyle(
          color: Colors.white,
          fontSize: 9.sp,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

String? _photo(String? path) {
  if (path == null || path.isEmpty) return null;
  if (path.startsWith('http')) return path;
  if (path.startsWith('/')) return '${AppConfig.apiBaseUrl}$path';
  return null;
}
