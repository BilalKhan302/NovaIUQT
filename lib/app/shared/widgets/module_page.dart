import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../core/routing/app_routes.dart';
import '../../core/theme/tone.dart';
import '../../modules/chat_module/features/contacts/viewmodels/contacts_controller.dart';
import '../../modules/chat_module/features/conversations/widgets/chat_list_style.dart';
import '../../modules/chat_module/features/conversations/widgets/chat_plus_menu.dart';

class ModulePage extends StatelessWidget {
  const ModulePage({
    required this.title,
    required this.children,
    this.centerTitle = false,
    this.leading,
    this.trailing,
    super.key,
  });

  final String title;
  final List<Widget> children;
  final bool centerTitle;
  final Widget? leading;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final bottom = MediaQuery.paddingOf(context).bottom + 12.h;
    return LightChrome(
      child: Scaffold(
      backgroundColor: const Color(0xFFF7F8FC),
      resizeToAvoidBottomInset: false,
      body: Column(
        children: [
          SizedBox(
            height: top + 108.h,
            width: double.infinity,
            child: DecoratedBox(
              decoration: const BoxDecoration(
                image: DecorationImage(
                  image: AssetImage(chatListHeaderBg),
                  fit: BoxFit.cover,
                  alignment: Alignment.topCenter,
                ),
              ),
              child: Padding(
                padding: EdgeInsets.fromLTRB(22.w, top + 20.h, 22.w, 0),
                child: SizedBox(
                  height: 40.h,
                  child: Row(
                    children: [
                      ?leading,
                      if (!centerTitle && leading == null) SizedBox(width: 8.w),
                      Expanded(
                        child: Text(
                          title,
                          textAlign: centerTitle
                              ? TextAlign.center
                              : TextAlign.start,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 22.sp,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      trailing ?? SizedBox(width: centerTitle ? 38.r : 0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: Transform.translate(
              offset: Offset(0, -18.h),
              child: ListView(
                padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, bottom),
                children: [
                  for (var i = 0; i < children.length; i++) ...[
                    if (i > 0) SizedBox(height: 12.h),
                    children[i],
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    ),
    );
  }
}

class TabGradientPage extends ConsumerStatefulWidget {
  const TabGradientPage({
    required this.title,
    required this.children,
    super.key,
  });

  final String title;
  final List<Widget> children;

  @override
  ConsumerState<TabGradientPage> createState() => _TabGradientPageState();
}

class _TabGradientPageState extends ConsumerState<TabGradientPage> {
  var _menuOpen = false;
  String? _menuPath;
  GoRouter? _router;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final router = GoRouter.of(context);
    if (identical(_router, router)) return;
    _router?.routerDelegate.removeListener(_onRoute);
    _router = router;
    router.routerDelegate.addListener(_onRoute);
  }

  @override
  void dispose() {
    _router?.routerDelegate.removeListener(_onRoute);
    super.dispose();
  }

  void _onRoute() {
    if (!mounted || !_menuOpen) return;
    final path = _router?.state.uri.path;
    if (path != _menuPath) _closeMenu();
  }

  void _closeMenu() {
    if (!_menuOpen) return;
    setState(() => _menuOpen = false);
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.viewPaddingOf(context).top;
    final tail = MediaQuery.paddingOf(context).bottom + 20.h - _cardLift;
    final requests = ref.watch(contactsProvider).value?.received.length ?? 0;
    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FC),
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: [
          Column(
            children: [
          SizedBox(
            height: _chatHeaderExtent(top),
            width: double.infinity,
            child: DecoratedBox(
              decoration: const BoxDecoration(
                image: DecorationImage(
                  image: AssetImage(chatListHeaderBg),
                  fit: BoxFit.cover,
                  alignment: Alignment.topCenter,
                ),
              ),
              child: Padding(
                padding: EdgeInsets.fromLTRB(22.w, top + 20.h, 22.w, 18.h),
                child: Align(
                  alignment: Alignment.topCenter,
                  child: SizedBox(
                    height: 40.h,
                    child: Row(
                      children: [
                        SvgPicture.asset(
                          '$chatListIcons/module_icon.svg',
                          width: 38.r,
                          height: 36.r,
                        ),
                        Expanded(
                          child: Text(
                            widget.title,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 22.sp,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        _HeaderPlus(
                          count: requests,
                          onPressed: () {
                            setState(() {
                              _menuOpen = !_menuOpen;
                              _menuPath = _menuOpen
                                  ? GoRouter.of(context).state.uri.path
                                  : null;
                            });
                            if (_menuOpen) {
                              ref
                                  .read(contactsProvider.notifier)
                                  .refreshRequests(force: true);
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: Transform.translate(
              offset: Offset(0, -_cardLift),
              child: ListView(
                padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, tail < 0 ? 0 : tail),
                children: [
                  for (var i = 0; i < widget.children.length; i++) ...[
                    if (i > 0) SizedBox(height: 12.h),
                    widget.children[i],
                  ],
                ],
              ),
            ),
          ),
            ],
          ),
          if (_menuOpen)
            Positioned.fill(
              child: GestureDetector(
                onTap: _closeMenu,
                behavior: HitTestBehavior.opaque,
                child: const SizedBox.expand(),
              ),
            ),
          if (_menuOpen)
            Positioned(
              right: 22.w,
              top: top + 58.h,
              child: ChatPlusMenu(
                requestCount: requests,
                onCreateGroup: () {
                  _closeMenu();
                  context.push(AppRoutes.group);
                },
                onContacts: () {
                  _closeMenu();
                  context.push(AppRoutes.contacts);
                },
                onScan: () {
                  _closeMenu();
                  context.push(AppRoutes.scan);
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _HeaderPlus extends StatelessWidget {
  const _HeaderPlus({required this.count, required this.onPressed});

  final int count;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Material(
          color: chatPlus,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            child: SizedBox(
              width: 36.r,
              height: 36.r,
              child: Center(
                child: SvgPicture.asset(
                  '$chatListIcons/plus_icon.svg',
                  width: 14.r,
                  height: 14.r,
                ),
              ),
            ),
          ),
        ),
        if (count > 0)
          Positioned(
            right: -4,
            top: -4,
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 1.h),
              constraints: BoxConstraints(minWidth: 16.r, minHeight: 16.r),
              decoration: const BoxDecoration(
                color: Color(0xFFFF3B30),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Text(
                count > 99 ? '99+' : '$count',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 9.sp,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

double _chatHeaderExtent(double top) {
  return top + 20.h + 40.h + 14.h + 48.h + 14.h + 8.r + 36.h + 18.h;
}

/// Pulls the first card up through the empty search-and-tab part of the
/// gradient, leaving a small gap under the title row.
double get _cardLift => 1.h + 24.h + 10.h + 8.r + 36.h + 6.h;

class ModuleCard extends StatelessWidget {
  const ModuleCard({required this.child, this.padding, super.key});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final dark = toneDark(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: toneCard(context),
        borderRadius: BorderRadius.circular(22.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: dark ? 0.28 : 0.05),
            blurRadius: 16.r,
            offset: Offset(0, 6.h),
          ),
        ],
      ),
      child: Padding(padding: padding ?? EdgeInsets.zero, child: child),
    );
  }
}

class ModuleMenuRow extends StatelessWidget {
  const ModuleMenuRow({
    required this.color,
    required this.title,
    this.icon,
    this.asset,
    this.mark,
    this.chevronAsset,
    this.subtitle,
    this.onTap,
    this.showDivider = false,
    super.key,
  });

  final Color color;
  final IconData? icon;
  final String? asset;
  final Widget? mark;
  final String? chevronAsset;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final ink = const Color(0xFF2A2158);
    return Column(
      children: [
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(22.r),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 13.h),
            child: Row(
              children: [
                Container(
                  width: 44.r,
                  height: 44.r,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: mark ??
                      (asset != null
                          ? SvgPicture.asset(
                              asset!,
                              width: 24.r,
                              height: 24.r,
                              fit: BoxFit.contain,
                            )
                          : Icon(
                              icon ?? Icons.circle,
                              color: Colors.white,
                              size: 22.r,
                            )),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          color: toneInk(context, ink),
                          fontSize: 15.sp,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (subtitle != null) ...[
                        SizedBox(height: 2.h),
                        Text(
                          subtitle!,
                          style: TextStyle(
                            color: toneMuted(context, const Color(0xFF8B93A7)),
                            fontSize: 12.sp,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                chevronAsset != null
                    ? SvgPicture.asset(
                        chevronAsset!,
                        width: 8.r,
                        height: 13.r,
                      )
                    : Icon(
                        Icons.chevron_right,
                        color: toneMuted(context, const Color(0xFFB7C0D4)),
                        size: 22.r,
                      ),
              ],
            ),
          ),
        ),
        if (showDivider)
          Divider(
            height: 1,
            indent: 70.w,
            endIndent: 16.w,
            color: toneLine(context),
          ),
      ],
    );
  }
}
