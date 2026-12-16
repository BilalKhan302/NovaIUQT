import 'dart:io';

import 'package:iuqt/app/core/widgets/cached_user_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import 'package:iuqt/app/core/config/app_config.dart';
import 'package:iuqt/app/core/errors/app_failure.dart';
import 'package:iuqt/app/core/errors/failure_message.dart';
import 'package:iuqt/app/core/extensions/context_extensions.dart';
import 'package:iuqt/app/core/routing/app_routes.dart';
import 'package:iuqt/app/core/theme/app_colors.dart';
import 'package:iuqt/app/core/theme/tone.dart';
import 'package:iuqt/app/modules/chat_module/features/auth/session/viewmodels/session_controller.dart';
import 'package:iuqt/app/modules/chat_module/features/contacts/models/friend_models.dart';
import 'package:iuqt/app/modules/chat_module/features/messages/individual/views/chat_add_members_screen.dart';
import 'package:iuqt/app/modules/chat_module/shared/media/chat_media_repository.dart';
import 'package:iuqt/app/modules/chat_module/features/conversations/viewmodels/photo_preview.dart';
import 'package:iuqt/app/modules/chat_module/shared/services/chat_store.dart';
import '../apis/group_repository.dart';
import '../models/group_models.dart';
import '../viewmodels/group_controller.dart';
import 'group_pick_friends_screen.dart';

const _headerBg =
    'assets/iuqt_icons/chatModuleIcons/bg_gradient_screens/chat_module_main_screens_bg.png';

class GroupFormScreen extends ConsumerStatefulWidget {
  const GroupFormScreen({this.conversationId, super.key});

  final String? conversationId;

  @override
  ConsumerState<GroupFormScreen> createState() => _GroupFormScreenState();
}

class _GroupFormScreenState extends ConsumerState<GroupFormScreen> {
  final _name = TextEditingController();
  final _notice = TextEditingController();
  final _alias = TextEditingController();
  var _filled = false;
  var _saving = false;
  var _background = false;
  var _photoKept = false;
  String? _photoPath;
  String? _photoName;
  String? _photoMediaId;
  Future<String?>? _photoUpload;
  final _picked = <FriendSummary>[];

  bool get _editing => widget.conversationId != null;

  @override
  void dispose() {
    _name.dispose();
    _notice.dispose();
    _alias.dispose();
    super.dispose();
  }

  void _fill(GroupResponse? group) {
    if (_filled) return;
    _filled = true;
    _name.text = group?.name ?? '';
    _notice.text = group?.description ?? '';
    final me = ref.read(sessionProvider).value?.profile?.id;
    final mine = [
      for (final member in group?.members ?? const <GroupMember>[])
        if (me != null && member.userId == me) member,
    ];
    _alias.text = mine.isEmpty ? '' : (mine.first.nickname ?? '');
  }

  Future<void> _pickPhoto() async {
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );
      if (file == null || !mounted) return;
      final conversationId = widget.conversationId;
      if (conversationId != null) {
        ref.read(photoPreviewProvider.notifier).show(conversationId, file.path);
      }
      setState(() {
        _photoPath = file.path;
        _photoName = file.name;
        _photoMediaId = null;
      });
      final upload = _uploadPhoto(file.path, file.name);
      _photoUpload = upload;
      final id = await upload;
      if (!mounted || _photoPath != file.path) return;
      setState(() => _photoMediaId = id);
    } catch (_) {
      if (mounted) context.showMessage(context.l10n.errorsPermission);
    }
  }

  Future<void> _addMembers(GroupResponse? group) async {
    if (_editing && group != null) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ChatAddMembersScreen(
            conversationId: group.id,
            title: group.name,
            imageUrl: group.imageUrl,
            memberCount: group.members.length,
            memberIds: group.members.map((item) => item.userId).toSet(),
          ),
        ),
      );
      return;
    }
    final chosen = await Navigator.of(context).push<List<FriendSummary>>(
      MaterialPageRoute(
        builder: (_) => GroupPickFriendsScreen(
          selectedIds: _picked.map((item) => item.id).toSet(),
        ),
      ),
    );
    if (chosen == null || !mounted) return;
    setState(() {
      _picked
        ..clear()
        ..addAll(chosen);
    });
  }

  Future<String?> _uploadPhoto(String path, String filename) async {
    try {
      final uploaded = await ref
          .read(chatMediaRepositoryProvider)
          .upload(path, filename);
      return uploaded.mediaId;
    } on AppFailure catch (failure) {
      if (mounted) {
        context.showMessage(failureMessage(context.l10n, failure));
      }
      return null;
    }
  }

  Future<void> _submit(GroupResponse? group) async {
    final l10n = context.l10n;
    final name = _name.text.trim();
    if (name.isEmpty || name.length > 100) {
      context.showMessage(l10n.chatGroupNameRequired);
      return;
    }
    final alias = _alias.text.trim();
    if (alias.length > 50) {
      context.showMessage(l10n.chatAliasTooLong);
      return;
    }
    setState(() => _saving = true);
    try {
      String? mediaId = _photoMediaId;
      if (_photoPath != null && mediaId == null) {
        mediaId = await (_photoUpload ?? _uploadPhoto(_photoPath!, _photoName ?? 'group.jpg'));
      }
      if (!mounted) return;
      if (_editing && group != null) {
        final failure = await ref
            .read(groupInfoProvider(group.id).notifier)
            .updateDetails(
              UpdateGroupRequest(
                name: name,
                description: _notice.text.trim(),
                imageMediaId: mediaId,
              ),
            );
        if (!mounted) return;
        setState(() => _saving = false);
        if (failure != null) {
          final id = widget.conversationId;
          if (id != null) {
            ref.read(photoPreviewProvider.notifier).clear(id);
          }
          context.showMessage(failureMessage(l10n, failure));
          return;
        }
        final nickFailure = await ref
            .read(groupInfoProvider(group.id).notifier)
            .setMyNickname(alias);
        if (!mounted) return;
        if (nickFailure != null) {
          context.showMessage(failureMessage(l10n, nickFailure));
          return;
        }
        await evictUserImage(group.imageUrl);
        if (!mounted) return;
        if (_photoPath != null) {
          ref.read(photoPreviewProvider.notifier).show(group.id, _photoPath!);
          _photoKept = true;
          context.showMessage(l10n.photoUpdated, success: true);
        } else {
          context.showMessage(l10n.commonDone);
        }
        Navigator.pop(context);
        return;
      }
      final created = await ref.read(groupCreateProvider.notifier).create(
        name: name,
        memberIds: _picked.map((item) => item.id).toList(),
        description: _notice.text.trim(),
        imageMediaId: mediaId,
      );
      if (!mounted) return;
      setState(() => _saving = false);
      if (created == null) {
        final failure = ref.read(groupCreateProvider).failure;
        if (failure != null) {
          context.showMessage(failureMessage(l10n, failure));
        }
        return;
      }
      if (alias.isNotEmpty) {
        try {
          final named = await ref
              .read(groupRepositoryProvider)
              .setNickname(created.id, alias);
          if (!mounted) return;
          await ref.read(chatStoreProvider).saveGroup(named);
        } on AppFailure catch (failure) {
          if (mounted) context.showMessage(failureMessage(l10n, failure));
        }
      }
      if (!mounted) return;
      final router = GoRouter.of(context);
      final location = AppRoutes.conversationLocation(
        created.id,
        title: created.name,
        kind: 'group',
        image: created.imageUrl,
      );
      router.go(AppRoutes.chats);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        router.push(location);
      });
    } on AppFailure catch (failure) {
      if (!mounted) return;
      setState(() => _saving = false);
      context.showMessage(failureMessage(context.l10n, failure));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_editing) {
      final group = ref.watch(groupInfoProvider(widget.conversationId!));
      group.whenData((value) {
        if (_filled) return;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _fill(value);
        });
      });
      return group.when(
        loading: () => const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        ),
        error: (error, _) => Scaffold(
          body: Center(
            child: Text(
              error is AppFailure
                  ? failureMessage(context.l10n, error)
                  : context.l10n.errorsUnknown,
            ),
          ),
        ),
        data: _page,
      );
    }
    if (!_filled) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _fill(null);
      });
    }
    return _page(null);
  }

  Widget _page(GroupResponse? group) {
    final l10n = context.l10n;
    final top = MediaQuery.viewPaddingOf(context).top;
    final image = _photoPath != null
        ? null
        : _remote(group?.imageUrl);
    return LightChrome(
      child: PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop || _photoKept) return;
        final id = widget.conversationId;
        if (id == null) return;
        ref.read(photoPreviewProvider.notifier).clear(id);
      },
      child: Scaffold(
      backgroundColor: Colors.white,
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
              padding: EdgeInsets.fromLTRB(16.w, top + 8.h, 16.w, 28.h),
              child: Column(
                children: [
                  Row(
                    children: [
                      _FrostedIcon(
                        icon: Icons.arrow_back_ios_new,
                        onPressed: () => Navigator.pop(context),
                      ),
                      Expanded(
                        child: Text(
                          _editing
                              ? l10n.chatGroupUpdateTitle
                              : l10n.chatGroupCreateTitle,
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
                  SizedBox(height: 18.h),
                  GestureDetector(
                    onTap: _saving ? null : _pickPhoto,
                    child: SizedBox(
                      width: 108.r,
                      height: 108.r,
                      child: Stack(
                        children: [
                          Center(
                            child: Container(
                              padding: EdgeInsets.all(3.r),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: const Color(0xFF8B5CF6),
                                  width: 3,
                                ),
                              ),
                              child: CircleAvatar(
                                radius: 44.r,
                                backgroundColor: const Color(0xFFEDE7FF),
                                backgroundImage: _photoPath != null
                                    ? FileImage(File(_photoPath!))
                                    : (image == null
                                          ? null
                                          : cachedUserImage(image)),
                                child: _photoPath == null && image == null
                                    ? Icon(
                                        Icons.groups,
                                        color: AppColors.gradientViolet,
                                        size: 36.r,
                                      )
                                    : null,
                              ),
                            ),
                          ),
                          Positioned(
                            right: 4.r,
                            bottom: 4.r,
                            child: Container(
                              width: 28.r,
                              height: 28.r,
                              decoration: const BoxDecoration(
                                color: Color(0xFF7C3AED),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.photo_camera,
                                color: Colors.white,
                                size: 15.r,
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
          Expanded(
            child: ListView(
              padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 12.h),
              children: [
                _Card(
                  icon: Icons.groups_outlined,
                  title: l10n.chatGroupName,
                  subtitle: l10n.chatGroupNameHint,
                  child: _Field(controller: _name, maxLength: 100),
                ),
                _Card(
                  icon: Icons.campaign_outlined,
                  title: l10n.chatGroupNotice,
                  subtitle: l10n.chatGroupNoticeRules,
                  child: _Field(
                    controller: _notice,
                    maxLength: 500,
                    lines: 3,
                    showCounter: true,
                  ),
                ),
                _Card(
                  icon: Icons.image_outlined,
                  title: l10n.chatGroupBackground,
                  subtitle: l10n.chatGroupBackgroundHint,
                  trailing: _GradientSwitch(
                    value: _background,
                    onChanged: (value) => setState(() => _background = value),
                  ),
                ),
                _Card(
                  icon: Icons.person_outline,
                  title: l10n.chatGroupAlias,
                  subtitle: l10n.chatGroupAliasHint,
                  child: _Field(controller: _alias),
                ),
                _Card(
                  icon: Icons.person_add_alt_1_outlined,
                  title: l10n.chatGroupAddMemberTitle,
                  subtitle: l10n.chatGroupAddMemberHint,
                  child: _Members(
                    people: _editing
                        ? [
                            for (final member
                                in group?.members ?? const <GroupMember>[])
                              _Person(
                                label: member.label,
                                imageUrl: member.imageUrl.startsWith('http')
                                    ? member.imageUrl
                                    : _remote(member.profileImage),
                              ),
                          ]
                        : [
                            for (final friend in _picked)
                              _Person(
                                label: friend.label,
                                imageUrl: _remote(friend.profileImage),
                              ),
                          ],
                    onAdd: () => _addMembers(group),
                  ),
                ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 12.h),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _saving ? null : () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        minimumSize: Size.fromHeight(48.h),
                        side: const BorderSide(color: Color(0xFFD9C8FF)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(28.r),
                        ),
                      ),
                      child: Text(
                        l10n.commonCancel,
                        style: TextStyle(
                          color: AppColors.gradientViolet,
                          fontWeight: FontWeight.w700,
                          fontSize: 16.sp,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF3B82F6), Color(0xFF7C3AED)],
                        ),
                        borderRadius: BorderRadius.circular(28.r),
                      ),
                      child: SizedBox(
                        height: 48.h,
                        child: TextButton(
                          onPressed: _saving ? null : () => _submit(group),
                          child: _saving
                              ? SizedBox(
                                  width: 18.r,
                                  height: 18.r,
                                  child: const CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : Text(
                                  _editing
                                      ? l10n.commonSave
                                      : l10n.chatGroupCreateButton,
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
                ],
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

class _Person {
  const _Person({required this.label, this.imageUrl});

  final String label;
  final String? imageUrl;
}

class _Members extends StatelessWidget {
  const _Members({required this.people, required this.onAdd});

  final List<_Person> people;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    if (people.isEmpty) {
      return Padding(
        padding: EdgeInsets.only(top: 8.h),
        child: InkWell(
          onTap: onAdd,
          child: Column(
            children: [
              Container(
                width: 64.r,
                height: 64.r,
                decoration: const BoxDecoration(
                  color: Color(0xFFF3E8FF),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.add,
                  color: AppColors.gradientViolet,
                  size: 28.r,
                ),
              ),
              SizedBox(height: 6.h),
              Text(
                context.l10n.chatGroupAdd,
                style: TextStyle(
                  color: const Color(0xFF8B93A7),
                  fontSize: 12.sp,
                ),
              ),
            ],
          ),
        ),
      );
    }
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: people.length + 1,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 5,
        mainAxisSpacing: 12.h,
        crossAxisSpacing: 8.w,
        childAspectRatio: 0.68,
      ),
      itemBuilder: (context, index) {
        if (index == people.length) {
          return InkWell(
            onTap: onAdd,
            child: Column(
              children: [
                AspectRatio(
                  aspectRatio: 1,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: const Color(0xFFF3E8FF),
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                    child: Icon(Icons.add, color: AppColors.gradientViolet),
                  ),
                ),
                SizedBox(height: 4.h),
                Text(
                  context.l10n.chatGroupAdd,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: toneInk(context, const Color(0xFF241B4B)),
                    fontSize: 11.sp,
                  ),
                ),
              ],
            ),
          );
        }
        final person = people[index];
        return Column(
          children: [
            AspectRatio(
              aspectRatio: 1,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12.r),
                child: ColoredBox(
                  color: const Color(0xFFE8EEF8),
                  child: person.imageUrl == null
                      ? Icon(Icons.person, color: AppColors.gradientViolet)
                      : Image(
                          image: cachedUserImage(person.imageUrl!),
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
              person.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: toneInk(context, const Color(0xFF241B4B)),
                fontSize: 11.sp,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.child,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: 12.h),
      padding: EdgeInsets.fromLTRB(14.w, 14.h, 14.w, 14.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22.r),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF7C3AED).withValues(alpha: 0.06),
            blurRadius: 16.r,
            offset: Offset(0, 6.h),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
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
                        fontSize: 15.sp,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: const Color(0xFF8B93A7),
                        fontSize: 12.sp,
                      ),
                    ),
                  ],
                ),
              ),
              ?trailing,
            ],
          ),
          ?child,
        ],
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.controller,
    this.maxLength,
    this.lines = 1,
    this.showCounter = false,
  });

  final TextEditingController controller;
  final int? maxLength;
  final int lines;
  final bool showCounter;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(top: 12.h),
      child: TextField(
        controller: controller,
        maxLines: lines,
        maxLength: maxLength,
        inputFormatters: [
          if (maxLength != null) LengthLimitingTextInputFormatter(maxLength),
        ],
        buildCounter: showCounter
            ? (
                context, {
                required currentLength,
                required isFocused,
                maxLength,
              }) => Text(
                '$currentLength/$maxLength',
                style: TextStyle(color: const Color(0xFF8B93A7), fontSize: 12.sp),
              )
            : (
                context, {
                required currentLength,
                required isFocused,
                maxLength,
              }) => null,
        cursorColor: AppColors.gradientViolet,
        style: TextStyle(color: toneInk(context, const Color(0xFF241B4B)), fontSize: 15.sp),
        decoration: InputDecoration(
          filled: true,
          fillColor: const Color(0xFFF4F1FF),
          isDense: true,
          contentPadding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 14.h),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16.r),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16.r),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16.r),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }
}

class _GradientSwitch extends StatelessWidget {
  const _GradientSwitch({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => onChanged(!value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 52.w,
        height: 30.h,
        padding: EdgeInsets.all(3.r),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20.r),
          gradient: value
              ? const LinearGradient(
                  colors: [Color(0xFF3B82F6), Color(0xFF7C3AED)],
                )
              : null,
          color: value ? null : const Color(0xFFE4E7EF),
        ),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 180),
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            width: 24.r,
            height: 24.r,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
          ),
        ),
      ),
    );
  }
}

class _FrostedIcon extends StatelessWidget {
  const _FrostedIcon({required this.icon, required this.onPressed});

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

String? _remote(String? path) {
  if (path == null || path.isEmpty) return null;
  if (path.startsWith('http')) return path;
  if (path.startsWith('/')) return '${AppConfig.apiBaseUrl}$path';
  return null;
}
