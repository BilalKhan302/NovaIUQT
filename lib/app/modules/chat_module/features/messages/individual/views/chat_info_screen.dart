// Chat info is a ConsumerWidget, so context.mounted is the mounted check.
// ignore_for_file: use_build_context_synchronously

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import 'package:iuqt/app/core/config/app_config.dart';
import 'package:iuqt/app/core/errors/app_failure.dart';
import 'package:iuqt/app/core/errors/failure_message.dart';
import 'package:iuqt/app/core/extensions/context_extensions.dart';
import 'package:iuqt/app/core/routing/app_routes.dart';
import 'package:iuqt/app/core/theme/app_colors.dart';
import 'package:iuqt/app/core/theme/tone.dart';
import 'package:iuqt/app/core/widgets/cached_user_image.dart';
import 'package:iuqt/app/modules/chat_module/features/auth/session/viewmodels/session_controller.dart';
import 'package:iuqt/app/modules/chat_module/features/conversations/models/conversation_models.dart';
import 'package:iuqt/app/modules/chat_module/features/conversations/viewmodels/conversation_list_controller.dart';
import 'package:iuqt/app/modules/chat_module/features/conversations/viewmodels/photo_preview.dart';
import 'package:iuqt/app/modules/chat_module/features/messages/group/models/group_models.dart';
import 'package:iuqt/app/modules/chat_module/features/messages/group/viewmodels/group_controller.dart';
import 'package:iuqt/app/modules/chat_module/features/messages/group/views/group_form_screen.dart';
import 'package:iuqt/app/modules/chat_module/features/messages/individual/viewmodels/thread_controller.dart';
import 'package:iuqt/app/modules/chat_module/features/scan/models/qr_payload.dart';
import 'package:iuqt/app/modules/chat_module/shared/media/chat_media_repository.dart';
import 'package:iuqt/app/core/widgets/themed_dialog.dart';
import 'package:iuqt/app/modules/chat_module/features/contacts/apis/contact_repositories.dart';
import 'package:iuqt/app/modules/chat_module/features/contacts/viewmodels/contacts_controller.dart';
import 'package:iuqt/app/modules/chat_module/shared/services/chat_store.dart';
import 'chat_add_members_screen.dart';
import 'chat_thread_tools.dart';
import 'message_search_screen.dart';

void _openPhoto(
  BuildContext context, {
  String? filePath,
  String? url,
}) {
  final fileReady = filePath != null && filePath.isNotEmpty;
  final resolved = url;
  if (!fileReady && (resolved == null || resolved.isEmpty)) return;
  showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'photo',
    barrierColor: Colors.black,
    pageBuilder: (context, _, _) {
      return Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: Stack(
            children: [
              Center(
                child: InteractiveViewer(
                  child: fileReady
                      ? Image.file(File(filePath), fit: BoxFit.contain)
                      : Image(
                          image: cachedUserImage(resolved!),
                          fit: BoxFit.contain,
                        ),
                ),
              ),
              Positioned(
                top: 8,
                left: 8,
                child: IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close, color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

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
    final summary = _conversation(ref, conversationId);
    if (!isGroup) {
      final person = summary?.participant;
      final handle = person?.username;
      return _InfoBody(
        conversationId: conversationId,
        isGroup: false,
        title: person?.label ?? title,
        subtitle: handle == null || handle.isEmpty ? null : '@$handle',
        imageUrl: _photoUrl(person?.profileImage ?? imageUrl),
        peerId: person?.userId ?? peerId,
        username: person?.username,
      );
    }
    final info = ref.watch(groupInfoProvider(conversationId));
    return info.when(
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (error, _) => Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(l10n.errorsUnknown)),
      ),
      data: (group) => _InfoBody(
        conversationId: conversationId,
        isGroup: true,
        title: group.name,
        subtitle: l10n.chatMemberCount(group.members.length),
        imageUrl: _photoUrl(group.imageUrl) ??
            _photoUrl(
              group.imageMediaId == null || group.imageMediaId!.isEmpty
                  ? null
                  : '/api/v1/media/${group.imageMediaId}',
            ),
        group: group,
      ),
    );
  }
}

class _InfoBody extends ConsumerStatefulWidget {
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
  ConsumerState<_InfoBody> createState() => _InfoBodyState();
}

class _InfoBodyState extends ConsumerState<_InfoBody> {
  var _showAllMembers = false;
  String? _localPhoto;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final group = widget.group;
    final summary = _conversation(ref, widget.conversationId);
    final me = ref.watch(sessionProvider).value?.profile?.id;
    final canManage =
        group != null &&
        (group.isAdmin ||
            (me != null && group.createdBy == me) ||
            (me != null &&
                group.members.any(
                  (member) => member.userId == me && member.role == 'admin',
                )));
    return LightChrome(
      child: Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          _GradientHeader(
            title: widget.isGroup ? l10n.chatGroupInfo : l10n.chatInfoPrivate,
            name: widget.title,
            subtitle: widget.subtitle,
            imageUrl: widget.imageUrl,
            localPhoto: _localPhoto,
            showCamera: widget.isGroup && canManage,
            onCamera: canManage ? () => _pickGroupPhoto(group) : null,
            onEdit: canManage
                ? () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => GroupFormScreen(
                          conversationId: widget.conversationId,
                        ),
                      ),
                    );
                  }
                : null,
          ),
          Expanded(
            child: ListView(
              padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 24.h),
              children: [
                _Card(
                  children: [
                    if (widget.isGroup && group != null)
                      _Row(
                        iconData: Icons.campaign_outlined,
                        title: l10n.chatGroupNotice,
                        subtitle: group.description?.isNotEmpty == true
                            ? group.description!
                            : l10n.chatGroupNoticeHint,
                        onTap: canManage ? () => _editNotice(group) : null,
                      ),
                    if (widget.isGroup && group != null)
                      _Row(
                        iconData: Icons.badge_outlined,
                        title: l10n.chatGroupAlias,
                        subtitle: _myGroupAlias(group, me) ?? l10n.chatGroupAliasHint,
                        onTap: () => _setGroupAlias(group, me),
                      ),
                    if (widget.isGroup)
                      _Row(
                        icon: '$_infoIcons/group_or_code.svg',
                        title: l10n.scanGroupCode,
                        subtitle: l10n.chatGroupQrHint,
                        onTap: _openQr,
                      ),
                    _Row(
                      icon: '$_infoIcons/group_media.svg',
                      title: widget.isGroup
                          ? l10n.chatGroupMedia
                          : l10n.chatPrivateMedia,
                      subtitle: l10n.chatGroupMediaHint,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => ChatThreadMediaScreen(
                              conversationId: widget.conversationId,
                              isGroup: widget.isGroup,
                            ),
                          ),
                        );
                      },
                    ),
                    _Row(
                      icon: '$_infoIcons/search_icon.svg',
                      title: l10n.chatSearchHistory,
                      subtitle: l10n.chatSearchHistoryHint,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => MessageSearchScreen(
                              conversationId: widget.conversationId,
                              title: widget.title,
                              peerId: widget.peerId,
                              imageUrl: widget.imageUrl,
                              kind: widget.isGroup ? 'group' : null,
                            ),
                          ),
                        );
                      },
                    ),
                    if (!widget.isGroup && widget.peerId != null)
                      _Row(
                        iconData: Icons.badge_outlined,
                        title: l10n.chatNickname,
                        subtitle: summary?.participant?.nickname ?? l10n.chatNicknameHint,
                        onTap: () => _nickname(widget.peerId!),
                      ),
                    _Row(
                      iconData: Icons.history,
                      title: l10n.chatClearHistory,
                      subtitle: l10n.chatClearHistoryBody,
                      onTap: _clear,
                    ),
                    _Row(
                      icon: '$_infoIcons/storage_management.svg',
                      title: l10n.chatClearCache,
                      subtitle: l10n.chatClearCacheBody,
                      onTap: _clearCache,
                    ),
                  ],
                ),
                if (widget.isGroup && group != null) ...[
                  SizedBox(height: 12.h),
                  _MemberCard(
                    group: group,
                    expanded: _showAllMembers,
                    onToggle: () =>
                        setState(() => _showAllMembers = !_showAllMembers),
                    onMember: (member) => _openMember(member),
                    onMemberHold: canManage
                        ? (member) => _memberMenu(group, member.userId)
                        : null,
                    onAdd: canManage
                        ? () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => ChatAddMembersScreen(
                                  conversationId: widget.conversationId,
                                  title: widget.title,
                                  imageUrl: widget.imageUrl,
                                  memberCount: group.members.length,
                                  memberIds: group.members
                                      .map((item) => item.userId)
                                      .toSet(),
                                ),
                              ),
                            );
                          }
                        : null,
                  ),
                ],
                SizedBox(height: 12.h),
                _Card(
                  children: [
                    _FlagSwitch(
                      icon: '$_infoIcons/pin_icon.svg',
                      title: l10n.chatStickyOnTop,
                      subtitle: l10n.chatStickyHint,
                      value: summary?.pinned ?? false,
                      onChanged: (value) => _setFlag(
                        () => ref
                            .read(conversationListProvider.notifier)
                            .setPinned(widget.conversationId, value),
                      ),
                    ),
                    _FlagSwitch(
                      iconData: Icons.archive_outlined,
                      title: l10n.chatArchive,
                      subtitle: l10n.chatArchiveHint,
                      value: summary?.archived ?? false,
                      onChanged: (value) => _setFlag(
                        () => ref
                            .read(conversationListProvider.notifier)
                            .setArchived(widget.conversationId, value),
                      ),
                    ),
                  ],
                ),
                if (widget.isGroup && group != null) ...[
                  SizedBox(height: 16.h),
                  if (group.canMessage)
                    _LeaveButton(
                      label: l10n.chatGroupLeave,
                      onPressed: () async {
                        final failure = await ref
                            .read(
                              groupInfoProvider(widget.conversationId).notifier,
                            )
                            .leave();
                        if (!context.mounted) return;
                        if (failure != null) {
                          context.showMessage(
                            failureMessage(context.l10n, failure),
                          );
                          return;
                        }
                        context.go(AppRoutes.chats);
                      },
                    )
                  else if (group.active)
                    _LeaveButton(
                      label: l10n.chatJoinGroup,
                      onPressed: () async {
                        final failure = await ref
                            .read(
                              groupInfoProvider(widget.conversationId).notifier,
                            )
                            .join();
                        if (!context.mounted) return;
                        if (failure != null) {
                          context.showMessage(
                            failureMessage(context.l10n, failure),
                          );
                          return;
                        }
                        ref.invalidate(conversationListProvider);
                        if (!context.mounted) return;
                        context.push(
                          AppRoutes.conversationLocation(
                            widget.conversationId,
                            title: widget.title,
                            image: widget.imageUrl,
                            kind: 'group',
                          ),
                        );
                      },
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
    ),
    );
  }

  Future<void> _pickGroupPhoto(GroupResponse group) async {
    final previews = ref.read(photoPreviewProvider.notifier);
    var shown = false;
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );
      if (file == null || !mounted) return;
      final previous = widget.imageUrl;
      previews.show(widget.conversationId, file.path);
      shown = true;
      setState(() => _localPhoto = file.path);
      final uploaded = await ref
          .read(chatMediaRepositoryProvider)
          .upload(file.path, file.name);
      if (!mounted) return;
      final failure = await ref
          .read(groupInfoProvider(widget.conversationId).notifier)
          .updateDetails(
            UpdateGroupRequest(
              name: group.name,
              description: group.description,
              imageMediaId: uploaded.mediaId,
            ),
          );
      if (!mounted) return;
      if (failure != null) {
        previews.clear(widget.conversationId);
        if (!mounted) return;
        setState(() => _localPhoto = null);
        context.showMessage(failureMessage(context.l10n, failure));
        return;
      }
      await evictUserImage(previous);
      if (!mounted) return;
      context.showMessage(context.l10n.photoUpdated, success: true);
    } on AppFailure catch (failure) {
      if (shown) previews.clear(widget.conversationId);
      if (!mounted) return;
      setState(() => _localPhoto = null);
      context.showMessage(failureMessage(context.l10n, failure));
    } catch (_) {
      if (shown) previews.clear(widget.conversationId);
      if (!mounted) return;
      setState(() => _localPhoto = null);
      context.showMessage(context.l10n.errorsPermission);
    }
  }

  void _openQr() {
    final l10n = context.l10n;
    final group = widget.group;
    if (widget.isGroup && group != null) {
      context.push(
        AppRoutes.qrCodeLocation(
          payload: groupQrPayload(
            id: group.id,
            name: group.name,
            image: group.imageUrl,
          ),
          title: l10n.scanGroupCode,
          subtitle: group.name,
          image: group.imageUrl ?? '',
        ),
      );
    }
  }

  Future<void> _clear() async {
    final l10n = context.l10n;
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => _AppDialog(
        title: l10n.chatStorage,
        body: l10n.chatClearHistoryBody,
        cancel: l10n.commonClose,
        confirm: l10n.chatClearHistory,
      ),
    );
    if (yes != true || !context.mounted) return;
    final failure = await ref
        .read(threadProvider(widget.conversationId).notifier)
        .clearForMe();
    if (!context.mounted) return;
    if (failure != null) {
      context.showMessage(failureMessage(context.l10n, failure));
      return;
    }
    context.showMessage(context.l10n.chatClearHistory, success: true);
    Navigator.of(context).pop();
  }

  Future<void> _clearCache() async {
    final l10n = context.l10n;
    final yes = await showThemedConfirm(
      context,
      title: l10n.chatClearCache,
      body: l10n.chatClearCacheBody,
      cancel: l10n.commonCancel,
      confirm: l10n.chatClearCache,
    );
    if (!yes || !context.mounted) return;
    await ref.read(chatStoreProvider).clearCachedFiles(widget.conversationId);
    if (!context.mounted) return;
    context.showMessage(l10n.chatClearCacheDone, success: true);
  }

  Future<void> _nickname(String userId) async {
    final l10n = context.l10n;
    final current = _conversation(ref, widget.conversationId)?.participant?.nickname ?? '';
    final saved = await showDialog<String>(
      context: context,
      builder: (context) => _AppDialog(
        title: l10n.chatNickname,
        initialText: current,
        lines: 1,
        cancel: l10n.commonCancel,
        confirm: l10n.commonSave,
      ),
    );
    if (saved == null || !context.mounted) return;
    if (saved.length > 50) {
      context.showMessage(l10n.chatAliasTooLong);
      return;
    }
    try {
      if (saved.isEmpty) {
        await ref.read(friendRepositoryProvider).clearNickname(userId);
      } else {
        await ref.read(friendRepositoryProvider).setNickname(userId, saved);
      }
      await ref.read(chatStoreProvider).patchParticipant(
        userId,
        nickname: saved.isEmpty ? null : saved,
        clearNickname: saved.isEmpty,
      );
      final changed = ref.read(conversationListProvider).value?.items ?? const [];
      for (final item in changed) {
        if (item.participant?.userId != userId) continue;
        ref.read(conversationListProvider.notifier).replaceSummary(
          item.copyWith(
            participant: item.participant!.copyWith(
              nickname: saved.isEmpty ? null : saved,
              clearNickname: saved.isEmpty,
            ),
          ),
        );
      }
      if (ref.exists(threadProvider(widget.conversationId))) {
        ref
            .read(threadProvider(widget.conversationId).notifier)
            .applyPrivateAlias(userId, saved.isEmpty ? null : saved);
      }
      if (ref.exists(contactsProvider)) {
        ref.read(contactsProvider.notifier).applyNickname(
          userId,
          saved.isEmpty ? null : saved,
        );
      }
      if (!context.mounted) return;
      context.showMessage(
        saved.isEmpty ? l10n.chatNicknameCleared : l10n.chatNicknameSaved,
        success: true,
      );
    } on AppFailure catch (failure) {
      if (!context.mounted) return;
      context.showMessage(failureMessage(context.l10n, failure));
    }
  }

  String? _myGroupAlias(GroupResponse group, String? me) {
    if (me == null || me.isEmpty) return null;
    for (final member in group.members) {
      if (member.userId != me) continue;
      final nick = member.nickname;
      if (nick != null && nick.isNotEmpty) return nick;
    }
    return null;
  }

  Future<void> _setGroupAlias(GroupResponse group, String? me) async {
    final l10n = context.l10n;
    final saved = await showDialog<String>(
      context: context,
      builder: (context) => _AppDialog(
        title: l10n.chatGroupAlias,
        body: l10n.chatGroupAliasHint,
        initialText: _myGroupAlias(group, me) ?? '',
        lines: 1,
        cancel: l10n.commonCancel,
        confirm: l10n.commonSave,
      ),
    );
    if (saved == null || !mounted) return;
    if (saved.length > 50) {
      context.showMessage(l10n.chatAliasTooLong);
      return;
    }
    final failure = await ref
        .read(groupInfoProvider(widget.conversationId).notifier)
        .setMyNickname(saved);
    if (!mounted) return;
    if (failure != null) {
      context.showMessage(failureMessage(l10n, failure));
      return;
    }
    final named = ref.read(groupInfoProvider(widget.conversationId)).value;
    if (named != null && ref.exists(threadProvider(widget.conversationId))) {
      ref.read(threadProvider(widget.conversationId).notifier).applyMemberNames(named);
    }
    context.showMessage(
      saved.isEmpty ? l10n.chatNicknameCleared : l10n.chatNicknameSaved,
      success: true,
    );
  }

  Future<void> _editNotice(GroupResponse group) async {
    final saved = await showDialog<String>(
      context: context,
      builder: (context) => _AppDialog(
        title: context.l10n.chatGroupNotice,
        initialText: group.description ?? '',
        lines: 3,
        cancel: context.l10n.commonClose,
        confirm: context.l10n.commonSave,
      ),
    );
    if (saved == null) return;
    final failure = await ref
        .read(groupInfoProvider(widget.conversationId).notifier)
        .updateDetails(
          UpdateGroupRequest(name: group.name, description: saved),
        );
    if (failure != null && mounted) {
      context.showMessage(failureMessage(context.l10n, failure));
    }
  }

  void _openMember(GroupMember member) {
    final me = ref.read(sessionProvider).value?.profile?.id;
    if (member.userId.isEmpty || member.userId == me) return;
    final title = member.displayName?.isNotEmpty == true
        ? member.displayName!
        : (member.username?.isNotEmpty == true ? member.username! : member.label);
    context.push(
      AppRoutes.friendInfoLocation(
        member.userId,
        title: title,
        username: member.username,
        image: member.profileImage,
      ),
    );
  }

  Future<void> _memberMenu(GroupResponse group, String userId) async {
    final l10n = context.l10n;
    final me = ref.read(sessionProvider).value?.profile?.id;
    if (userId == me) return;
    final member = group.members
        .where((item) => item.userId == userId)
        .firstOrNull;
    if (member == null) return;
    final choice = await showThemedActions(
      context,
      title: member.label,
      body: '',
      actions: [
        ThemedAction(
          id: member.role == 'admin' ? 'member' : 'admin',
          label: member.role == 'admin'
              ? l10n.chatGroupMakeMember
              : l10n.chatGroupMakeAdmin,
        ),
        ThemedAction(id: 'remove', label: l10n.chatGroupRemove, danger: true),
      ],
    );
    if (choice == null) return;
    final notifier = ref.read(
      groupInfoProvider(widget.conversationId).notifier,
    );
    final failure = choice == 'remove'
        ? await notifier.removeMember(userId)
        : await notifier.setRole(userId, choice);
    if (failure != null && mounted) {
      context.showMessage(failureMessage(context.l10n, failure));
    }
  }

  Future<void> _setFlag(Future<void> Function() action) async {
    try {
      await action();
    } on AppFailure catch (failure) {
      if (mounted) context.showMessage(failureMessage(context.l10n, failure));
    }
  }
}

class _GradientHeader extends StatelessWidget {
  const _GradientHeader({
    required this.title,
    required this.name,
    this.subtitle,
    this.imageUrl,
    this.localPhoto,
    this.showCamera = false,
    this.onCamera,
    this.onEdit,
  });

  final String title;
  final String name;
  final String? subtitle;
  final String? imageUrl;
  final String? localPhoto;
  final bool showCamera;
  final VoidCallback? onCamera;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.viewPaddingOf(context).top;
    final image = imageUrl;
    return DecoratedBox(
      decoration: const BoxDecoration(
        image: DecorationImage(
          image: AssetImage(_headerBg),
          fit: BoxFit.cover,
          alignment: Alignment.topCenter,
        ),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(16.w, top + 8.h, 16.w, 22.h),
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
                    title,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18.sp,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (onEdit == null)
                  SizedBox(width: 48.r)
                else
                  Material(
                    color: Colors.white.withValues(alpha: 0.28),
                    shape: const CircleBorder(),
                    clipBehavior: Clip.antiAlias,
                    child: IconButton(
                      onPressed: onEdit,
                      icon: Icon(
                        Icons.edit_outlined,
                        color: Colors.white,
                        size: 18.r,
                      ),
                    ),
                  ),
              ],
            ),
            SizedBox(height: 12.h),
            SizedBox(
              width: 96.r,
              height: 96.r,
              child: Stack(
                children: [
                  Center(
                    child: GestureDetector(
                      onTap: localPhoto == null && image == null
                          ? null
                          : () => _openPhoto(
                                context,
                                filePath: localPhoto,
                                url: image,
                              ),
                      child: Container(
                      padding: EdgeInsets.all(3.r),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: const Color(0xFF7C3AED),
                          width: 2.5,
                        ),
                      ),
                      child: CircleAvatar(
                        radius: 40.r,
                        backgroundColor: tonePage(context),
                        backgroundImage: localPhoto != null
                            ? FileImage(File(localPhoto!))
                            : (image == null ? null : cachedUserImage(image)),
                        child: localPhoto == null && image == null
                            ? Icon(
                                Icons.person,
                                size: 36.r,
                                color: AppColors.gradientViolet,
                              )
                            : null,
                      ),
                    ),
                    ),
                  ),
                  if (showCamera)
                    Positioned(
                      right: 2.r,
                      bottom: 4.r,
                      child: Material(
                        color: const Color(0xFF7C3AED),
                        shape: const CircleBorder(),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: onCamera,
                          child: SizedBox(
                            width: 28.r,
                            height: 28.r,
                            child: Icon(
                              Icons.photo_camera_outlined,
                              color: Colors.white,
                              size: 16.r,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            SizedBox(height: 10.h),
            Text(
              name,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: toneInk(context, const Color(0xFF2A1B6B)),
                fontSize: 22.sp,
                fontWeight: FontWeight.w800,
              ),
            ),
            if (subtitle != null)
              Text(
                subtitle!,
                style: TextStyle(color: toneMuted(context, const Color(0xFF8B93A7)), fontSize: 13.sp),
              ),
          ],
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.children, this.divided = true});

  final List<Widget> children;
  final bool divided;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (divided && i > 0) {
        rows.add(
          Divider(height: 1, indent: 58.w, color: const Color(0xFFF0F1F5)),
        );
      }
      rows.add(children[i]);
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22.r),
      ),
      child: Column(children: rows),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.title,
    required this.subtitle,
    this.icon,
    this.iconData,
    this.onTap,
  });

  final String? icon;
  final IconData? iconData;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      contentPadding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 2.h),
      leading: iconData != null
          ? Icon(iconData, color: AppColors.gradientViolet, size: 26.r)
          : SvgPicture.asset(icon!, width: 28.r, height: 28.r),
      title: Text(
        title,
        style: TextStyle(
          color: toneInk(context, const Color(0xFF241B4B)),
          fontWeight: FontWeight.w700,
          fontSize: 15.sp,
        ),
      ),
      subtitle: Text(
        subtitle,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: toneMuted(context, const Color(0xFF8B93A7)),
          fontSize: 12.sp,
          fontWeight: FontWeight.w400,
        ),
      ),
      trailing: onTap == null
          ? null
          : Icon(Icons.chevron_right, color: const Color(0xFFB0B6C3)),
    );
  }
}

class _FlagSwitch extends StatelessWidget {
  const _FlagSwitch({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
    this.icon,
    this.iconData,
  });

  final String? icon;
  final IconData? iconData;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.symmetric(horizontal: 14.w),
      leading: icon != null
          ? SvgPicture.asset(icon!, width: 26.r, height: 26.r)
          : Icon(iconData, color: AppColors.gradientViolet, size: 26.r),
      title: Text(
        title,
        style: TextStyle(
          color: toneInk(context, const Color(0xFF241B4B)),
          fontWeight: FontWeight.w700,
          fontSize: 15.sp,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(color: toneMuted(context, const Color(0xFF8B93A7)), fontSize: 12.sp),
      ),
      trailing: Switch(
        value: value,
        activeThumbColor: Colors.white,
        activeTrackColor: AppColors.gradientViolet,
        inactiveThumbColor: Colors.white,
        inactiveTrackColor: const Color(0xFFE4E7EF),
        onChanged: onChanged,
      ),
    );
  }
}

class _MemberCard extends StatelessWidget {
  const _MemberCard({
    required this.group,
    required this.expanded,
    required this.onToggle,
    required this.onAdd,
    this.onMember,
    this.onMemberHold,
  });

  final GroupResponse group;
  final bool expanded;
  final VoidCallback onToggle;
  final VoidCallback? onAdd;
  final ValueChanged<GroupMember>? onMember;
  final ValueChanged<GroupMember>? onMemberHold;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final members = group.members;
    final shown = expanded || members.length <= 19
        ? members
        : members.take(19).toList();
    return _Card(
      divided: false,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(14.w, 14.h, 14.w, 8.h),
          child: Row(
            children: [
              Icon(
                Icons.person_outline,
                color: AppColors.gradientViolet,
                size: 22.r,
              ),
              SizedBox(width: 8.w),
              Text(
                l10n.chatMemberHeading(members.length),
                style: TextStyle(
                  color: toneInk(context, const Color(0xFF241B4B)),
                  fontWeight: FontWeight.w700,
                  fontSize: 15.sp,
                ),
              ),
              const Spacer(),
              if (members.length > 19)
                GestureDetector(
                  onTap: onToggle,
                  child: Text(
                    expanded ? l10n.chatShowFewerMembers : l10n.chatViewMembers,
                    style: TextStyle(
                      color: AppColors.gradientViolet,
                      fontWeight: FontWeight.w600,
                      fontSize: 13.sp,
                    ),
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(12.w, 4.h, 12.w, 8.h),
          child: GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: shown.length + (onAdd == null ? 0 : 1),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 5,
              mainAxisSpacing: 12.h,
              crossAxisSpacing: 8.w,
              childAspectRatio: 0.68,
            ),
            itemBuilder: (context, index) {
              if (index == shown.length) {
                return _AddMemberTile(onTap: onAdd!);
              }
              final member = shown[index];
              final label = member.hasName ? member.label : '';
              return _MemberTile(
                label: label,
                imageUrl: member.imageUrl.startsWith('http')
                    ? member.imageUrl
                    : null,
                onTap: onMember == null ? null : () => onMember!(member),
                onLongPress: onMemberHold == null
                    ? null
                    : () => onMemberHold!(member),
              );
            },
          ),
        ),
        if (members.length > 19)
          Padding(
            padding: EdgeInsets.only(bottom: 12.h),
            child: Center(
              child: TextButton(
                onPressed: onToggle,
                child: Text(
                  expanded
                      ? l10n.chatShowFewerMembers
                      : l10n.chatViewFullMembers,
                  style: TextStyle(
                    color: toneInk(context, const Color(0xFF241B4B)),
                    fontWeight: FontWeight.w700,
                    fontSize: 14.sp,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _MemberTile extends StatelessWidget {
  const _MemberTile({
    required this.label,
    this.imageUrl,
    this.onTap,
    this.onLongPress,
  });

  final String label;
  final String? imageUrl;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Column(
        children: [
          AspectRatio(
            aspectRatio: 1,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12.r),
              child: ColoredBox(
                color: const Color(0xFFE8EEF8),
                child: imageUrl == null
                    ? Icon(Icons.person, color: AppColors.gradientViolet)
                    : Image(
                        image: cachedUserImage(imageUrl!),
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Icon(
                          Icons.person,
                          color: AppColors.gradientViolet,
                        ),
                      ),
              ),
            ),
          ),
          SizedBox(height: 4.h),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: toneInk(context, const Color(0xFF241B4B)),
              fontSize: 11.sp,
            ),
          ),
        ],
      ),
    );
  }
}

class _AddMemberTile extends StatelessWidget {
  const _AddMemberTile({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Column(
        children: [
          AspectRatio(
            aspectRatio: 1,
            child: CustomPaint(
              painter: _DashedBoxPainter(),
              child: Center(
                child: SvgPicture.asset(
                  '$_infoIcons/plus.svg',
                  width: 18.r,
                  height: 18.r,
                ),
              ),
            ),
          ),
          SizedBox(height: 4.h),
          Text(
            context.l10n.chatGroupAdd,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(color: toneInk(context, const Color(0xFF241B4B)), fontSize: 11.sp),
          ),
        ],
      ),
    );
  }
}

class _DashedBoxPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFC4B5FD)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Offset.zero & size,
          const Radius.circular(12),
        ),
      );
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        canvas.drawPath(metric.extractPath(distance, distance + 5), paint);
        distance += 8;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _LeaveButton extends StatelessWidget {
  const _LeaveButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52.h,
      child: TextButton.icon(
        style: TextButton.styleFrom(
          backgroundColor: const Color(0xFFFFEEF2),
          foregroundColor: const Color(0xFFE2556A),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28.r),
          ),
        ),
        onPressed: onPressed,
        icon: SvgPicture.asset(
          '$_infoIcons/leave_group.svg',
          width: 18.r,
          height: 18.r,
        ),
        label: Text(
          label,
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16.sp),
        ),
      ),
    );
  }
}

class _AppDialog extends StatefulWidget {
  const _AppDialog({
    required this.title,
    required this.cancel,
    required this.confirm,
    this.body,
    this.initialText,
    this.lines = 1,
  });

  final String title;
  final String cancel;
  final String confirm;
  final String? body;
  final String? initialText;
  final int lines;

  @override
  State<_AppDialog> createState() => _AppDialogState();
}

class _AppDialogState extends State<_AppDialog> {
  TextEditingController? _field;
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    if (widget.initialText != null) {
      _field = TextEditingController(text: widget.initialText);
    }
  }

  @override
  void dispose() {
    _focus.dispose();
    _field?.dispose();
    super.dispose();
  }

  void _close(Object? value) {
    _focus.unfocus();
    FocusManager.instance.primaryFocus?.unfocus();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.pop(context, value);
    });
  }

  @override
  Widget build(BuildContext context) {
    final field = _field;
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return AnimatedPadding(
      duration: const Duration(milliseconds: 160),
      curve: Curves.easeOutCubic,
      padding: EdgeInsets.only(bottom: bottom),
      child: SingleChildScrollView(
        child: Dialog(
          backgroundColor: tonePage(context),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22.r)),
          child: Padding(
            padding: EdgeInsets.fromLTRB(20.w, 22.h, 20.w, 16.h),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  widget.title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: toneInk(context, const Color(0xFF241B4B)),
                    fontSize: 18.sp,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 12.h),
                if (widget.body != null)
                  Text(
                    widget.body!,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: toneMuted(context, const Color(0xFF8B93A7)),
                      fontSize: 14.sp,
                    ),
                  ),
                if (field != null)
                  TextField(
                    controller: field,
                    focusNode: _focus,
                    maxLines: widget.lines,
                    textInputAction: widget.lines == 1
                        ? TextInputAction.done
                        : TextInputAction.newline,
                    cursorColor: AppColors.gradientViolet,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: const Color(0xFFF7F8FC),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14.r),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                SizedBox(height: 18.h),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _close(null),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: toneInk(context, const Color(0xFF241B4B)),
                          side: const BorderSide(color: Color(0xFFE4E7EF)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(22.r),
                          ),
                        ),
                        child: Text(widget.cancel),
                      ),
                    ),
                    SizedBox(width: 10.w),
                    Expanded(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: AppColors.brandGradientHorizontal,
                          borderRadius: BorderRadius.circular(22.r),
                        ),
                        child: TextButton(
                          onPressed: () => _close(
                            field == null ? true : field.text.trim(),
                          ),
                          child: Text(
                            widget.confirm,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

ConversationSummary? _conversation(WidgetRef ref, String conversationId) {
  final inbox = ref.watch(conversationListProvider).value?.items;
  final archived = ref.watch(archivedChatsProvider).value;
  for (final item in inbox ?? const <ConversationSummary>[]) {
    if (item.conversationId == conversationId) return item;
  }
  for (final item in archived ?? const <ConversationSummary>[]) {
    if (item.conversationId == conversationId) return item;
  }
  return null;
}

String? _photoUrl(String? path) {
  if (path == null || path.isEmpty) return null;
  if (path.startsWith('http://') || path.startsWith('https://')) return path;
  if (path.startsWith('/')) return '${AppConfig.apiBaseUrl}$path';
  return null;
}
