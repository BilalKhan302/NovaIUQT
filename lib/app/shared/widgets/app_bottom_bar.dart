import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';

const navSelected = Color(0xFF7A0AFC);
const _navIdle = Color(0xFF232661);

double appBottomBarClearance(BuildContext context) {
  return MediaQuery.viewPaddingOf(context).bottom + 16.h + 68.h + 12.h;
}

class AppNavItem {
  const AppNavItem({required this.asset, required this.label});

  final String asset;
  final String label;
}

class AppBottomBar extends StatelessWidget {
  const AppBottomBar({
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
    this.badgeIndex = 0,
    this.badgeCount = 0,
    super.key,
  });

  final List<AppNavItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final int badgeIndex;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    final circle = 52.r;
    final pillHeight = 68.h;
    final lift = 16.h;
    return Padding(
      padding: EdgeInsets.fromLTRB(24.w, 0, 24.w, 12.h),
      child: SizedBox(
        height: pillHeight + lift,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final itemWidth = constraints.maxWidth / items.length;
            final left = itemWidth * selectedIndex + (itemWidth - circle) / 2;
            return Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: pillHeight,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(40.r),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 18.r,
                          offset: Offset(0, 6.h),
                        ),
                      ],
                    ),
                  ),
                ),
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 380),
                  curve: Curves.easeOutBack,
                  left: left,
                  top: 0,
                  width: circle,
                  height: circle,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: navSelected,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: navSelected.withValues(alpha: 0.35),
                          blurRadius: 12.r,
                          offset: Offset(0, 4.h),
                        ),
                      ],
                    ),
                  ),
                ),
                Positioned.fill(
                  child: Row(
                    children: [
                      for (var i = 0; i < items.length; i++)
                        SizedBox(
                          width: itemWidth,
                          child: _NavButton(
                            item: items[i],
                            selected: i == selectedIndex,
                            count: i == badgeIndex ? badgeCount : 0,
                            onTap: () => onSelected(i),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.item,
    required this.selected,
    required this.count,
    required this.onTap,
  });

  final AppNavItem item;
  final bool selected;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? navSelected : _navIdle;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(
        children: [
          SizedBox(
            height: 52.r,
            child: Align(
              alignment: selected ? Alignment.center : const Alignment(0, 0.72),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  _PopIcon(asset: item.asset, selected: selected),
                  if (count > 0)
                    Positioned(
                      right: -8.w,
                      top: -4.h,
                      child: Container(
                        padding: EdgeInsets.symmetric(horizontal: 4.w),
                        constraints: BoxConstraints(minWidth: 16.r, minHeight: 16.r),
                        decoration: const BoxDecoration(
                          color: Color(0xFFE53935),
                          borderRadius: BorderRadius.all(Radius.circular(10)),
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
              ),
            ),
          ),
          const Spacer(),
          AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 220),
            style: TextStyle(
              color: color,
              fontSize: 13.sp,
              fontWeight: FontWeight.w700,
              height: 1.1,
            ),
            child: Text(item.label),
          ),
          SizedBox(height: 4.h),
          AnimatedContainer(
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
            width: selected ? 22.w : 0,
            height: 2.5.h,
            decoration: BoxDecoration(
              color: navSelected,
              borderRadius: BorderRadius.circular(2.r),
            ),
          ),
          SizedBox(height: 8.h),
        ],
      ),
    );
  }
}

class _PopIcon extends StatefulWidget {
  const _PopIcon({required this.asset, required this.selected});

  final String asset;
  final bool selected;

  @override
  State<_PopIcon> createState() => _PopIconState();
}

class _PopIconState extends State<_PopIcon> with SingleTickerProviderStateMixin {
  late final AnimationController _pop;

  @override
  void initState() {
    super.initState();
    _pop = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    if (widget.selected) _pop.value = 1;
  }

  @override
  void didUpdateWidget(covariant _PopIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selected && !oldWidget.selected) {
      _pop.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _pop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.selected ? Colors.white : _navIdle;
    return AnimatedBuilder(
      animation: _pop,
      builder: (context, child) {
        final t = Curves.easeOutBack.transform(_pop.value.clamp(0.0, 1.0));
        final scale = widget.selected ? 0.78 + (0.22 * t) : 1.0;
        return Transform.scale(scale: scale, child: child);
      },
      child: SvgPicture.asset(
        widget.asset,
        width: 22.r,
        height: 22.r,
        colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
      ),
    );
  }
}
