import 'package:iuqt/app/core/widgets/cached_user_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:iuqt/app/core/config/app_config.dart';
import 'package:iuqt/app/core/errors/app_failure.dart';
import 'package:iuqt/app/core/errors/failure_message.dart';
import 'package:iuqt/app/core/extensions/context_extensions.dart';
import 'package:iuqt/app/core/theme/app_colors.dart';
import 'package:iuqt/app/core/theme/tone.dart';
import '../models/friend_models.dart';
import '../viewmodels/contacts_controller.dart';

const _headerBg =
    'assets/iuqt_icons/chatModuleIcons/bg_gradient_screens/chat_module_main_screens_bg.png';

class FriendRequestsScreen extends ConsumerStatefulWidget {
  const FriendRequestsScreen({super.key});

  @override
  ConsumerState<FriendRequestsScreen> createState() => _FriendRequestsScreenState();
}

class _FriendRequestsScreenState extends ConsumerState<FriendRequestsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(contactsProvider.notifier).refreshRequests(force: true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final contacts = ref.watch(contactsProvider);
    final top = MediaQuery.viewPaddingOf(context).top;
    final state = contacts.value;
    final received = state?.received ?? const <ReceivedFriendRequest>[];
    final sent = state?.sent ?? const <SentFriendRequest>[];
    return DefaultTabController(
      length: 2,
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
                    Material(
                      color: Colors.white.withValues(alpha: 0.28),
                      shape: const CircleBorder(),
                      clipBehavior: Clip.antiAlias,
                      child: IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: Icon(
                          Icons.arrow_back_ios_new,
                          color: Colors.white,
                          size: 18.r,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        l10n.contactsRequestsTitle,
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
            Material(
              color: Colors.white,
              child: TabBar(
                indicator: const UnderlineTabIndicator(
                  borderSide: BorderSide(color: AppColors.gradientViolet, width: 2.5),
                ),
                labelColor: AppColors.gradientViolet,
                unselectedLabelColor: const Color(0xFF8B93A7),
                labelStyle: TextStyle(fontSize: 15.sp, fontWeight: FontWeight.w700),
                unselectedLabelStyle: TextStyle(
                  fontSize: 15.sp,
                  fontWeight: FontWeight.w600,
                ),
                tabs: [
                  Tab(
                    text: received.isEmpty
                        ? l10n.contactsReceived
                        : '${l10n.contactsReceived} ${received.length}',
                  ),
                  Tab(
                    text: sent.isEmpty
                        ? l10n.contactsSent
                        : '${l10n.contactsSent} ${sent.length}',
                  ),
                ],
              ),
            ),
            Expanded(
              child: TabBarView(
                children: [
                  _RequestList(
                    items: received,
                    empty: l10n.contactsEmptyRequests,
                    labelOf: (item) => item.label,
                    imageOf: (item) => item.profileImage,
                    trailing: (item) => Wrap(
                      spacing: 6.w,
                      children: [
                        _Action(
                          label: l10n.contactsAccept,
                          filled: true,
                          onPressed: () => _run(
                            context,
                            () => ref.read(contactsProvider.notifier).accept(item.id),
                          ),
                        ),
                        _Action(
                          label: l10n.contactsReject,
                          onPressed: () => _run(
                            context,
                            () => ref.read(contactsProvider.notifier).reject(item.id),
                          ),
                        ),
                      ],
                    ),
                  ),
                  _RequestList(
                    items: sent,
                    empty: l10n.contactsEmptyRequests,
                    subtitle: l10n.contactsStatusSent,
                    labelOf: (item) => item.label,
                    imageOf: (item) => item.profileImage,
                    trailing: (item) => _Action(
                      label: l10n.contactsCancelRequest,
                      onPressed: () => _run(
                        context,
                        () => ref.read(contactsProvider.notifier).cancel(item.id),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _run(
    BuildContext context,
    Future<AppFailure?> Function() action,
  ) async {
    final failure = await action();
    if (!context.mounted) return;
    context.showMessage(
      failure == null
          ? context.l10n.commonDone
          : failureMessage(context.l10n, failure),
    );
  }
}

class _RequestList<T> extends StatelessWidget {
  const _RequestList({
    required this.items,
    required this.empty,
    required this.labelOf,
    required this.imageOf,
    required this.trailing,
    this.subtitle,
  });

  final List<T> items;
  final String empty;
  final String? subtitle;
  final String Function(T item) labelOf;
  final String? Function(T item) imageOf;
  final Widget Function(T item) trailing;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return Center(
        child: Text(
          empty,
          style: TextStyle(
            color: toneMuted(context, const Color(0xFF8B93A7)),
            fontSize: 14.sp,
          ),
        ),
      );
    }
    return ListView.separated(
      padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 24.h),
      itemCount: items.length,
      separatorBuilder: (_, _) => SizedBox(height: 10.h),
      itemBuilder: (context, index) {
        final item = items[index];
        return DecoratedBox(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16.r),
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
            child: Row(
              children: [
                _Avatar(path: imageOf(item)),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        labelOf(item),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: toneInk(context, const Color(0xFF241B4B)),
                          fontSize: 15.sp,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (subtitle != null)
                        Text(
                          subtitle!,
                          style: TextStyle(
                            color: toneMuted(context, const Color(0xFF8B93A7)),
                            fontSize: 12.sp,
                          ),
                        ),
                    ],
                  ),
                ),
                trailing(item),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({required this.label, required this.onPressed, this.filled = false});

  final String label;
  final VoidCallback onPressed;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final child = Text(
      label,
      style: TextStyle(
        color: filled ? Colors.white : AppColors.gradientViolet,
        fontSize: 12.sp,
        fontWeight: FontWeight.w700,
      ),
    );
    if (filled) {
      return FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.gradientViolet,
          padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
          minimumSize: Size(0, 32.h),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20.r)),
        ),
        child: child,
      );
    }
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.gradientViolet,
        side: const BorderSide(color: AppColors.gradientViolet),
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
        minimumSize: Size(0, 32.h),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20.r)),
      ),
      child: child,
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({this.path});

  final String? path;

  @override
  Widget build(BuildContext context) {
    final image = _photo(path);
    return CircleAvatar(
      radius: 22.r,
      backgroundColor: const Color(0xFFF3E8FF),
      backgroundImage: image == null ? null : cachedUserImage(image),
      child: image == null
          ? Icon(Icons.person, color: AppColors.gradientViolet, size: 22.r)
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
