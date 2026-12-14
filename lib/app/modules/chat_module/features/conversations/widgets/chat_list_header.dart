import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../../core/extensions/context_extensions.dart';
import 'chat_list_style.dart';

class ChatListHeader extends StatelessWidget {
  const ChatListHeader({
    required this.topInset,
    required this.tab,
    required this.search,
    required this.searchFocus,
    required this.onSearch,
    required this.onTab,
    required this.onPlus,
    this.requestCount = 0,
    super.key,
  });

  final double topInset;
  final ChatListTab tab;
  final TextEditingController search;
  final FocusNode searchFocus;
  final VoidCallback onSearch;
  final ValueChanged<ChatListTab> onTab;
  final VoidCallback onPlus;
  final int requestCount;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SizedBox(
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
          padding: EdgeInsets.fromLTRB(22.w, topInset + 20.h, 22.w, 18.h),
          child: Column(
            children: [
              SizedBox(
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
                        l10n.chatTabChats,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 22.sp,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Material(
                          color: chatPlus,
                          shape: const CircleBorder(),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: onPlus,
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
                        if (requestCount > 0)
                          Positioned(
                            right: -4,
                            top: -4,
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 4.w,
                                vertical: 1.h,
                              ),
                              constraints: BoxConstraints(
                                minWidth: 16.r,
                                minHeight: 16.r,
                              ),
                              decoration: const BoxDecoration(
                                color: Color(0xFFFF3B30),
                                shape: BoxShape.circle,
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                requestCount > 99 ? '99+' : '$requestCount',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 9.sp,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              SizedBox(height: 14.h),
              TextField(
                controller: search,
                focusNode: searchFocus,
                onChanged: (_) => onSearch(),
                cursorColor: chatPurple,
                style: TextStyle(color: chatInk, fontSize: 15.sp),
                decoration: InputDecoration(
                  hintText: l10n.chatSearchHint,
                  hintStyle: TextStyle(
                    color: const Color(0xFF9AA3B2),
                    fontSize: 15.sp,
                  ),
                  prefixIcon: Padding(
                    padding: EdgeInsets.all(12.r),
                    child: SvgPicture.asset(
                      '$chatListIcons/serach_icon.svg',
                      width: 18.r,
                    ),
                  ),
                  prefixIconConstraints: BoxConstraints(
                    minWidth: 44.w,
                    minHeight: 40.h,
                  ),
                  suffixIcon: search.text.isEmpty
                      ? null
                      : IconButton(
                          onPressed: () {
                            search.clear();
                            onSearch();
                          },
                          icon: Icon(
                            Icons.close_rounded,
                            color: chatInk,
                            size: 20.r,
                          ),
                        ),
                  filled: true,
                  fillColor: Colors.white,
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
              SizedBox(height: 14.h),
              _TabBar(tab: tab, onTab: onTab),
            ],
          ),
        ),
      ),
    );
  }
}

class _TabBar extends StatelessWidget {
  const _TabBar({required this.tab, required this.onTab});

  final ChatListTab tab;
  final ValueChanged<ChatListTab> onTab;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final items = [
      (ChatListTab.chats, '$chatListIcons/chat.svg', l10n.chatTabChats),
      (ChatListTab.groups, '$chatListIcons/group_icon.svg', l10n.chatTabGroups),
      (ChatListTab.calls, '$chatListIcons/call_icon.svg', l10n.chatTabCalls),
    ];
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(24.r),
      ),
      child: Padding(
        padding: EdgeInsets.all(4.r),
        child: Row(
          children: [
            for (final item in items)
              Expanded(
                child: _TabChip(
                  selected: tab == item.$1,
                  asset: item.$2,
                  label: item.$3,
                  onTap: () => onTab(item.$1),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _TabChip extends StatelessWidget {
  const _TabChip({
    required this.selected,
    required this.asset,
    required this.label,
    required this.onTap,
  });

  final bool selected;
  final String asset;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? Colors.white : chatInk;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        height: 36.h,
        decoration: BoxDecoration(
          color: selected ? chatPurple : Colors.transparent,
          borderRadius: BorderRadius.circular(20.r),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SvgPicture.asset(
              asset,
              width: 16.r,
              height: 16.r,
              colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
            ),
            SizedBox(width: 6.w),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: color,
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
