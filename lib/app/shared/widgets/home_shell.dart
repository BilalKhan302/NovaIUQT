import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../core/extensions/context_extensions.dart';
import '../../core/theme/tone.dart';
import '../../core/services/connectivity_controller.dart';
import '../../modules/chat_module/features/calling/viewmodels/call_history_controller.dart';
import '../../modules/chat_module/features/conversations/viewmodels/conversation_list_controller.dart';
import '../../modules/chat_module/shared/services/chat_socket_service.dart';
import 'app_bottom_bar.dart';

class HomeShell extends ConsumerWidget {
  const HomeShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(chatSocketControllerProvider);
    ref.watch(callHistoryProvider);
    final online = ref.watch(connectivityProvider);
    final unread = ref.watch(conversationListProvider).value?.totalUnread ?? 0;
    final l10n = context.l10n;
    final wide = MediaQuery.sizeOf(context).shortestSide >= 600;
    final items = [
      AppNavItem(
        asset:
            'assets/iuqt_icons/chatModuleIcons/chat_module_nav_bar_icons/chat_nav_bar.svg',
        label: l10n.navChat,
      ),
      AppNavItem(
        asset:
            'assets/iuqt_icons/chatModuleIcons/chat_module_nav_bar_icons/discover.svg',
        label: l10n.navDiscover,
      ),
      AppNavItem(
        asset:
            'assets/iuqt_icons/chatModuleIcons/chat_module_nav_bar_icons/video_nav_abr.svg',
        label: l10n.navVideo,
      ),
      AppNavItem(
        asset:
            'assets/iuqt_icons/chatModuleIcons/chat_module_nav_bar_icons/mine_nav_abr.svg',
        label: l10n.navMine,
      ),
    ];

    void select(int index) {
      FocusManager.instance.primaryFocus?.unfocus();
      navigationShell.goBranch(
        index,
        initialLocation: index == navigationShell.currentIndex,
      );
    }

    final body = Column(
      children: [
        if (!online)
          Material(
            color: Theme.of(context).colorScheme.errorContainer,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  const Icon(Icons.cloud_off_outlined, size: 18),
                  const SizedBox(width: 8),
                  Expanded(child: Text(l10n.commonOffline)),
                ],
              ),
            ),
          ),
        Expanded(child: LightChrome(child: navigationShell)),
      ],
    );

    if (wide) {
      return LightChrome(
        child: Scaffold(
        resizeToAvoidBottomInset: false,
        body: SafeArea(
          child: Row(
            children: [
              NavigationRail(
                selectedIndex: navigationShell.currentIndex,
                onDestinationSelected: select,
                labelType: NavigationRailLabelType.all,
                destinations: [
                  for (final item in items)
                    NavigationRailDestination(
                      icon: _RailIcon(asset: item.asset),
                      label: Text(item.label),
                    ),
                ],
              ),
              const VerticalDivider(width: 1),
              Expanded(child: body),
            ],
          ),
        ),
        ),
      );
    }

    final clearance = appBottomBarClearance(context);
    final media = MediaQuery.of(context);
    return LightChrome(
      child: Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: Colors.white,
      body: MediaQuery(
        data: media.copyWith(
          padding: media.padding.copyWith(bottom: clearance),
        ),
        child: Stack(
          children: [
            Positioned.fill(child: body),
            Positioned(
              left: 0,
              right: 0,
              bottom: media.viewPadding.bottom,
              child: AppBottomBar(
                items: items,
                selectedIndex: navigationShell.currentIndex,
                badgeCount: unread,
                onSelected: select,
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }
}

class _RailIcon extends StatelessWidget {
  const _RailIcon({required this.asset});

  final String asset;

  @override
  Widget build(BuildContext context) {
    final selected = IconTheme.of(context).color;
    return SvgPicture.asset(
      asset,
      width: 22,
      height: 22,
      colorFilter: ColorFilter.mode(
        selected ?? const Color(0xFF232661),
        BlendMode.srcIn,
      ),
    );
  }
}
