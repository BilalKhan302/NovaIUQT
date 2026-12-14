import 'package:iuqt/app/core/widgets/cached_user_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:iuqt/app/core/extensions/context_extensions.dart';
import 'package:iuqt/app/core/theme/app_colors.dart';
import 'package:iuqt/app/modules/chat_module/features/messages/group/models/group_models.dart';

const _sheet = Color(0xFFF7F8FC);
const _title = Color(0xFF241B4B);
const _muted = Color(0xFF8B93A7);
const _checkOff = Color(0xFFC5CAD6);
const _avatarColors = <Color>[
  Color(0xFFFF5A7A),
  Color(0xFF7A3FF2),
  Color(0xFF3B82F6),
  Color(0xFF22C55E),
  Color(0xFFA855F7),
  Color(0xFF14B8A6),
];

/// Returns the member ids to ring, or null when the sheet is dismissed.
/// An empty list means call every other member.
Future<List<String>?> showGroupCallPicker({
  required BuildContext context,
  required GroupResponse group,
  required String? myId,
}) {
  return showModalBottomSheet<List<String>>(
    context: context,
    isScrollControlled: true,
    backgroundColor: _sheet,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28.r)),
    ),
    builder: (context) => _GroupCallPicker(group: group, myId: myId),
  );
}

class _GroupCallPicker extends StatefulWidget {
  const _GroupCallPicker({required this.group, required this.myId});

  final GroupResponse group;
  final String? myId;

  @override
  State<_GroupCallPicker> createState() => _GroupCallPickerState();
}

class _GroupCallPickerState extends State<_GroupCallPicker> {
  final _selected = <String>{};
  var _selecting = false;

  List<GroupMember> get _others {
    return [
      for (final member in widget.group.members)
        if (member.userId.isNotEmpty && member.userId != widget.myId) member,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final members = _others;
    final bottom = MediaQuery.paddingOf(context).bottom;
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.78,
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(16.w, 10.h, 16.w, 12.h + bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40.w,
                height: 4.h,
                decoration: BoxDecoration(
                  color: const Color(0xFFE4E7EC),
                  borderRadius: BorderRadius.circular(4.r),
                ),
              ),
            ),
            SizedBox(height: 16.h),
            Text(
              l10n.callGroupTitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _title,
                fontSize: 18.sp,
                fontWeight: FontWeight.w800,
              ),
            ),
            SizedBox(height: 18.h),
            _GradientAction(
              icon: Icons.call,
              label: l10n.chatCallEveryone,
              onPressed: () => Navigator.pop(context, const <String>[]),
            ),
            SizedBox(height: 10.h),
            _SelectAction(
              open: _selecting,
              label: l10n.chatSelectMembers,
              onPressed: members.isEmpty
                  ? null
                  : () => setState(() => _selecting = !_selecting),
            ),
            if (_selecting) ...[
              SizedBox(height: 14.h),
              Row(
                children: [
                  Text(
                    l10n.chatSelectMembers,
                    style: TextStyle(
                      color: _title,
                      fontWeight: FontWeight.w800,
                      fontSize: 16.sp,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    l10n.chatSelectedCount(_selected.length),
                    style: TextStyle(
                      color: AppColors.gradientViolet,
                      fontWeight: FontWeight.w700,
                      fontSize: 14.sp,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 8.h),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final member in members)
                      _MemberRow(
                        member: member,
                        checked: _selected.contains(member.userId),
                        onTap: () => setState(() {
                          if (!_selected.add(member.userId)) {
                            _selected.remove(member.userId);
                          }
                        }),
                      ),
                  ],
                ),
              ),
              SizedBox(height: 12.h),
              _GradientAction(
                icon: Icons.call,
                label: l10n.chatCallSelected,
                onPressed: _selected.isEmpty
                    ? null
                    : () => Navigator.pop(context, _selected.toList()),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _GradientAction extends StatelessWidget {
  const _GradientAction({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: enabled ? AppColors.brandGradientHorizontal : null,
        color: enabled ? null : const Color(0xFFD9DDE8),
        borderRadius: BorderRadius.circular(28.r),
        boxShadow: enabled
            ? [
                BoxShadow(
                  color: AppColors.gradientViolet.withValues(alpha: 0.28),
                  blurRadius: 16.r,
                  offset: Offset(0, 8.h),
                ),
              ]
            : null,
      ),
      child: SizedBox(
        height: 52.h,
        width: double.infinity,
        child: TextButton.icon(
          onPressed: onPressed,
          icon: Icon(icon, color: Colors.white, size: 20.r),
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

class _SelectAction extends StatelessWidget {
  const _SelectAction({
    required this.open,
    required this.label,
    required this.onPressed,
  });

  final bool open;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return Material(
      color: open ? const Color(0xFFF3E8FF) : Colors.white,
      borderRadius: BorderRadius.circular(28.r),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(28.r),
        child: Container(
          height: 52.h,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28.r),
            border: Border.all(
              color: enabled
                  ? AppColors.gradientViolet
                  : const Color(0xFFD9DDE8),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.groups_outlined,
                color: enabled ? AppColors.gradientViolet : _muted,
                size: 20.r,
              ),
              SizedBox(width: 8.w),
              Text(
                label,
                style: TextStyle(
                  color: enabled ? AppColors.gradientViolet : _muted,
                  fontWeight: FontWeight.w700,
                  fontSize: 16.sp,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MemberRow extends StatelessWidget {
  const _MemberRow({
    required this.member,
    required this.checked,
    required this.onTap,
  });

  final GroupMember member;
  final bool checked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final image = member.imageUrl.startsWith('http') ? member.imageUrl : null;
    final color =
        _avatarColors[member.label.hashCode.abs() % _avatarColors.length];
    final letter = member.label.isEmpty
        ? '?'
        : member.label.characters.first.toUpperCase();
    return ListTile(
      onTap: onTap,
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        radius: 22.r,
        backgroundColor: color,
        backgroundImage: image == null
            ? null
            : cachedUserImage(image),
        child: image == null
            ? Text(
                letter,
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 16.sp,
                ),
              )
            : null,
      ),
      title: Text(
        member.label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: _title,
          fontWeight: FontWeight.w600,
          fontSize: 15.sp,
        ),
      ),
      trailing: Icon(
        checked
            ? Icons.check_box_rounded
            : Icons.check_box_outline_blank_rounded,
        color: checked ? AppColors.gradientViolet : _checkOff,
        size: 26.r,
      ),
    );
  }
}
