import 'dart:async';

import 'package:iuqt/app/core/widgets/cached_user_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import 'package:iuqt/app/core/config/app_config.dart';
import 'package:iuqt/app/core/errors/app_failure.dart';
import 'package:iuqt/app/core/errors/failure_message.dart';
import 'package:iuqt/app/core/extensions/context_extensions.dart';
import 'package:iuqt/app/core/routing/app_routes.dart';
import 'package:iuqt/app/core/theme/app_colors.dart';
import 'package:iuqt/app/core/theme/tone.dart';
import 'package:iuqt/app/modules/chat_module/features/calling/viewmodels/call_controller.dart';
import 'package:iuqt/app/modules/chat_module/features/conversations/apis/chat_repository.dart';
import '../../conversations/viewmodels/conversation_list_controller.dart';
import '../apis/contact_repositories.dart';
import '../models/friend_models.dart';
import '../viewmodels/contacts_controller.dart';

const _loginBg =
    'assets/iuqt_icons/chatModuleIcons/bg_gradient_screens/login_bg.png';

class FriendInfoScreen extends ConsumerStatefulWidget {
  const FriendInfoScreen({
    required this.userId,
    required this.title,
    this.username,
    this.imageUrl,
    this.knownFriend = false,
    super.key,
  });

  final String userId;
  final String title;
  final String? username;
  final String? imageUrl;
  final bool knownFriend;

  @override
  ConsumerState<FriendInfoScreen> createState() => _FriendInfoScreenState();
}

class _FriendInfoScreenState extends ConsumerState<FriendInfoScreen> {
  FriendshipStatus? _status;
  var _loaded = false;
  var _blocked = false;

  @override
  void initState() {
    super.initState();
    _status = _knownStatus();
    _blocked = _status?.status == 'blocked';
    _loaded = true;
    _loadStatus();
  }

  FriendshipStatus _knownStatus() {
    if (widget.knownFriend) {
      return FriendshipStatus(userId: widget.userId, status: 'friends');
    }
    final cached = FriendRelationCache.read(widget.userId);
    if (cached != null) return cached;
    if (ref.exists(contactsProvider)) {
      final contacts = ref.read(contactsProvider).value;
      if (contacts != null) {
        for (final friend in contacts.friends) {
          if (friend.id == widget.userId) {
            return FriendshipStatus(userId: widget.userId, status: 'friends');
          }
        }
        for (final sent in contacts.sent) {
          if (sent.receiverId == widget.userId) {
            return FriendshipStatus(userId: widget.userId, status: 'request_sent');
          }
        }
        for (final received in contacts.received) {
          if (received.senderId == widget.userId) {
            return FriendshipStatus(
              userId: widget.userId,
              status: 'request_received',
              requestId: received.id,
            );
          }
        }
      }
    }
    if (ref.exists(conversationListProvider)) {
      final chats = ref.read(conversationListProvider).value?.items;
      if (chats != null) {
        for (final item in chats) {
          if (item.isGroup || item.participant?.userId != widget.userId) continue;
          if (item.canMessage) {
            return FriendshipStatus(userId: widget.userId, status: 'friends');
          }
        }
      }
    }
    return FriendshipStatus(userId: widget.userId, status: 'none');
  }

  Future<void> _loadStatus() async {
    try {
      final status = await ref.read(friendRepositoryProvider).status(widget.userId);
      FriendRelationCache.save(status);
      if (!mounted) return;
      setState(() {
        _status = status;
        _blocked = status.status == 'blocked';
        _loaded = true;
      });
    } on AppFailure {
      if (!mounted) return;
      setState(() => _loaded = true);
    }
  }

  bool get _friends => _status?.status == 'friends';
  bool get _sent => _status?.status == 'request_sent';
  bool get _incoming => _status?.status == 'request_received';
  bool get _blockedByMe => _status?.status == 'blocked';
  bool get _blockedByThem => _status?.status == 'blocked_by';

  Future<void> _message() async {
    try {
      final created = await ref
          .read(chatRepositoryProvider)
          .createConversation(widget.userId);
      if (!mounted) return;
      context.push(
        AppRoutes.conversationLocation(
          created.id,
          title: widget.title,
          peerId: widget.userId,
          image: widget.imageUrl,
        ),
      );
    } on AppFailure catch (failure) {
      if (!mounted) return;
      context.showMessage(failureMessage(context.l10n, failure));
    }
  }

  Future<void> _unfriend() async {
    final l10n = context.l10n;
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
    if (confirmed != true || !mounted) return;
    final failure = await ref.read(contactsProvider.notifier).remove(widget.userId);
    if (!mounted) return;
    if (failure != null) {
      context.showMessage(failureMessage(l10n, failure));
      return;
    }
    context.pop();
  }

  Future<void> _add() async {
    if (_sent) return;
    final previous = _status;
    setState(() {
      _status = FriendshipStatus(userId: widget.userId, status: 'request_sent');
      _loaded = true;
    });
    try {
      final request = await ref.read(friendRepositoryProvider).send(widget.userId);
      ref.read(contactsProvider.notifier).rememberSent(
        SentFriendRequest(
          id: request.id,
          receiverId: widget.userId,
          username: widget.username,
          displayName: widget.title,
          profileImage: widget.imageUrl,
          createdAt: request.createdAt ?? DateTime.now(),
        ),
      );
      unawaited(ref.read(contactsProvider.notifier).refreshRequests(force: true));
      if (!mounted) return;
      context.showMessage(context.l10n.contactsStatusSent);
    } on AppFailure catch (failure) {
      if (!mounted) return;
      if (failure.isIncomingFriendRequest && failure.requestId != null) {
        setState(() {
          _status = FriendshipStatus(
            userId: widget.userId,
            status: 'request_received',
            requestId: failure.requestId,
          );
        });
        return;
      }
      setState(() => _status = previous);
      context.showMessage(failureMessage(context.l10n, failure));
    }
  }

  Future<void> _accept() async {
    final requestId = _status?.requestId;
    if (requestId == null) return;
    final previous = _status;
    setState(() {
      _status = FriendshipStatus(userId: widget.userId, status: 'friends');
    });
    final failure = await ref.read(contactsProvider.notifier).accept(requestId);
    if (!mounted) return;
    if (failure != null) {
      setState(() => _status = previous);
      context.showMessage(failureMessage(context.l10n, failure));
      return;
    }
    await ref
        .read(conversationListProvider.notifier)
        .setPeerMessaging(widget.userId, true);
    if (!mounted) return;
    context.showMessage(context.l10n.commonDone);
  }

  Future<bool> _applyBlock(bool value) async {
    final previous = _blocked;
    setState(() => _blocked = value);
    try {
      final repository = ref.read(friendRepositoryProvider);
      if (value) {
        await repository.block(widget.userId);
      } else {
        await repository.unblock(widget.userId);
      }
      if (!mounted) return true;
      if (value) {
        setState(() {
          _status = FriendshipStatus(userId: widget.userId, status: 'blocked');
          _blocked = true;
        });
        await ref
            .read(conversationListProvider.notifier)
            .setPeerMessaging(widget.userId, false);
      } else {
        FriendshipStatus? fresh;
        try {
          fresh = await ref.read(friendRepositoryProvider).status(widget.userId);
        } on AppFailure {
          fresh = null;
        }
        if (!mounted) return true;
        final next = fresh ??
            FriendshipStatus(userId: widget.userId, status: 'none');
        setState(() {
          _status = next;
          _blocked = next.status == 'blocked';
        });
        await ref
            .read(conversationListProvider.notifier)
            .setPeerMessaging(widget.userId, next.status == 'friends');
      }
      unawaited(ref.read(contactsProvider.notifier).refresh());
      return true;
    } on AppFailure catch (failure) {
      if (!mounted) return false;
      if (value && failure.code == FailureCode.conflict) return true;
      setState(() => _blocked = previous);
      context.showMessage(failureMessage(context.l10n, failure));
      return false;
    }
  }

  Future<void> _sheet() async {
    var blocked = _blocked;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: tonePage(context),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22.r)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheet) {
            final l10n = context.l10n;
            return SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(8.w, 8.h, 8.w, 8.h),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        SizedBox(width: 40.r),
                        Expanded(
                          child: Text(
                            widget.title,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: toneInk(context, const Color(0xFF241B4B)),
                              fontSize: 16.sp,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(sheetContext),
                          icon: const Icon(Icons.close, color: Color(0xFF8B93A7)),
                        ),
                      ],
                    ),
                    if (_friends)
                      _SheetAction(
                        label: l10n.contactsUnfriend,
                        onTap: () {
                          Navigator.pop(sheetContext);
                          _unfriend();
                        },
                      ),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16.w),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              l10n.contactsBlockUser,
                              style: TextStyle(
                                color: toneInk(context, const Color(0xFF241B4B)),
                                fontSize: 16.sp,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          Switch(
                            value: blocked,
                            activeThumbColor: Colors.white,
                            activeTrackColor: const Color(0xFFD1D5DE),
                            inactiveThumbColor: Colors.white,
                            inactiveTrackColor: const Color(0xFFE6E8EE),
                            onChanged: (value) async {
                              setSheet(() => blocked = value);
                              final ok = await _applyBlock(value);
                              if (!ok) setSheet(() => blocked = !value);
                            },
                          ),
                        ],
                      ),
                    ),
                    _SheetAction(
                      label: l10n.contactsBlockReport,
                      onTap: () {
                        Navigator.pop(sheetContext);
                        this.context.showMessage(l10n.contactsActionUnavailable);
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final top = MediaQuery.viewPaddingOf(context).top;
    final patch = ref.watch(profilePatchesProvider)[widget.userId];
    final image = _photo(patch?.profileImage ?? widget.imageUrl);
    final name = (patch?.displayName != null && patch!.displayName!.isNotEmpty)
        ? patch.displayName!
        : widget.title;
    final handle = (patch?.username != null && patch!.username!.isNotEmpty)
        ? patch.username!
        : widget.username;
    final id = (handle != null && handle.isNotEmpty) ? handle : widget.userId;
    final headerHeight = MediaQuery.sizeOf(context).height * 0.42;
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          Column(
            children: [
              SizedBox(
                height: headerHeight,
                width: double.infinity,
                child: const DecoratedBox(
                  decoration: BoxDecoration(
                    image: DecorationImage(
                      image: AssetImage(_loginBg),
                      fit: BoxFit.cover,
                      alignment: Alignment.topCenter,
                    ),
                  ),
                ),
              ),
              const Expanded(child: ColoredBox(color: Colors.white)),
            ],
          ),
          ListView(
            padding: EdgeInsets.fromLTRB(16.w, top + 8.h, 16.w, 24.h),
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
                  const Spacer(),
                  Material(
                    color: Colors.white.withValues(alpha: 0.28),
                    shape: const CircleBorder(),
                    clipBehavior: Clip.antiAlias,
                    child: IconButton(
                      onPressed: _sheet,
                      icon: Icon(Icons.more_horiz, color: Colors.white, size: 22.r),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 12.h),
              Center(
                child: Container(
                  padding: EdgeInsets.all(3.r),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 3),
                  ),
                  child: CircleAvatar(
                    radius: 48.r,
                    backgroundColor: const Color(0xFFE8EEF8),
                    backgroundImage: image == null
                        ? null
                        : cachedUserImage(image),
                    child: image == null
                        ? Icon(Icons.person, size: 40.r, color: Colors.white)
                        : null,
                  ),
                ),
              ),
              SizedBox(height: 12.h),
              Text(
                name,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: toneInk(context, const Color(0xFF241B4B)),
                  fontSize: 22.sp,
                  fontWeight: FontWeight.w800,
                ),
              ),
              SizedBox(height: 4.h),
              Text(
                '${l10n.friendInfoId(id)}  |  ${l10n.friendInfoRegion(l10n.friendInfoRegionUnknown)}',
                textAlign: TextAlign.center,
                style: TextStyle(color: toneMuted(context, const Color(0xFF8B93A7)), fontSize: 12.sp),
              ),
              SizedBox(height: 18.h),
              _InfoCard(
                icon: Icons.person_outline,
                title: l10n.friendInfoProfile,
                subtitle: l10n.friendInfoProfileHint,
              ),
              SizedBox(height: 10.h),
              _InfoCard(
                icon: Icons.photo_outlined,
                title: l10n.friendInfoMoments,
                subtitle: '',
              ),
              SizedBox(height: 18.h),
              if (!_loaded)
                const _ActionShimmer()
              else if (_blockedByThem)
                Text(
                  l10n.chatBlockedTheirs,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: toneMuted(context, const Color(0xFF8B93A7)),
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w600,
                  ),
                )
              else
              _PrimaryAction(
                busy: false,
                enabled: !_sent,
                icon: _blockedByMe
                    ? Icons.lock_open
                    : _friends
                    ? Icons.chat_bubble_outline
                    : Icons.person_add_alt_1,
                label: _blockedByMe
                    ? l10n.contactsUnblock
                    : _friends
                    ? l10n.friendInfoSendMessage
                    : _incoming
                    ? l10n.contactsAccept
                    : _sent
                    ? l10n.contactsStatusSent
                    : l10n.contactsAddFriend,
                onPressed: _sent
                    ? null
                    : _blockedByMe
                    ? () => _applyBlock(false)
                    : _friends
                    ? _message
                    : _incoming
                    ? _accept
                    : _add,
              ),
              if (_friends) ...[
                SizedBox(height: 12.h),
                Row(
                  children: [
                    Expanded(
                      child: _CallButton(
                        icon: Icons.videocam_outlined,
                        label: l10n.friendInfoVideoCall,
                        onPressed: () => ref.read(callControllerProvider.notifier).startPrivate(
                          calleeId: widget.userId,
                          mediaMode: 'video',
                          title: widget.title,
                          imageUrl: image,
                        ),
                      ),
                    ),
                    SizedBox(width: 10.w),
                    Expanded(
                      child: _CallButton(
                        icon: Icons.call_outlined,
                        label: l10n.friendInfoVoiceCall,
                        onPressed: () => ref.read(callControllerProvider.notifier).startPrivate(
                          calleeId: widget.userId,
                          mediaMode: 'voice',
                          title: widget.title,
                          imageUrl: image,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _PrimaryAction extends StatelessWidget {
  const _PrimaryAction({
    required this.label,
    required this.icon,
    required this.busy,
    required this.enabled,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final bool busy;
  final bool enabled;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: enabled
            ? const LinearGradient(colors: [Color(0xFF3B82F6), Color(0xFF7C3AED)])
            : null,
        color: enabled ? null : const Color(0xFFD9DDE8),
        borderRadius: BorderRadius.circular(28.r),
      ),
      child: SizedBox(
        height: 52.h,
        width: double.infinity,
        child: TextButton.icon(
          onPressed: onPressed,
          icon: busy
              ? SizedBox(
                  width: 18.r,
                  height: 18.r,
                  child: const CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : Icon(icon, color: Colors.white),
          label: Text(
            label,
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 16.sp,
            ),
          ),
        ),
      ),
    );
  }
}

class _SheetAction extends StatelessWidget {
  const _SheetAction({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Text(
            label,
            style: TextStyle(
              color: toneInk(context, const Color(0xFF241B4B)),
              fontSize: 16.sp,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 1,
      shadowColor: const Color(0x227C3AED),
      borderRadius: BorderRadius.circular(18.r),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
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
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: toneInk(context, const Color(0xFF241B4B)),
                      fontWeight: FontWeight.w800,
                      fontSize: 15.sp,
                    ),
                  ),
                  if (subtitle.isNotEmpty)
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
            Icon(Icons.chevron_right, color: const Color(0xFFC5CAD6), size: 20.r),
          ],
        ),
      ),
    );
  }
}

class _CallButton extends StatelessWidget {
  const _CallButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        minimumSize: Size.fromHeight(48.h),
        backgroundColor: tonePage(context),
        side: const BorderSide(color: Color(0xFFD9C8FF)),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28.r),
        ),
      ),
      icon: Icon(icon, color: AppColors.gradientViolet, size: 18.r),
      label: Text(
        label,
        style: TextStyle(
          color: AppColors.gradientViolet,
          fontWeight: FontWeight.w700,
          fontSize: 13.sp,
        ),
      ),
    );
  }
}

class _ActionShimmer extends StatefulWidget {
  const _ActionShimmer();

  @override
  State<_ActionShimmer> createState() => _ActionShimmerState();
}

class _ActionShimmerState extends State<_ActionShimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return Container(
          height: 52.h,
          width: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28.r),
            gradient: LinearGradient(
              begin: Alignment(-1 + _controller.value * 2, 0),
              end: Alignment(_controller.value * 2, 0),
              colors: const [
                Color(0xFFE7E9F2),
                Color(0xFFF7F8FC),
                Color(0xFFE7E9F2),
              ],
            ),
          ),
        );
      },
    );
  }
}

String? _photo(String? path) {
  if (path == null || path.isEmpty) return null;
  if (path.startsWith('http')) return path;
  if (path.startsWith('/')) return '${AppConfig.apiBaseUrl}$path';
  return null;
}
