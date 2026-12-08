import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../../../core/routing/app_routes.dart';
import 'calls_tab_view.dart';
import 'chats_tab_view.dart';
import 'groups_tab_view.dart';
import '../widgets/chat_list_header.dart';
import '../widgets/chat_list_style.dart';
import '../widgets/chat_plus_menu.dart';

class ConversationListScreen extends ConsumerStatefulWidget {
  const ConversationListScreen({super.key});

  @override
  ConsumerState<ConversationListScreen> createState() =>
      _ConversationListScreenState();
}

class _ConversationListScreenState
    extends ConsumerState<ConversationListScreen> {
  final _search = TextEditingController();
  var _tab = ChatListTab.chats;
  var _menuOpen = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _closeMenu() {
    if (!_menuOpen) return;
    setState(() => _menuOpen = false);
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.viewPaddingOf(context).top;
    final query = _search.text.trim().toLowerCase();
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: GestureDetector(
          onTap: () {
            FocusManager.instance.primaryFocus?.unfocus();
            _closeMenu();
          },
          child: Stack(
            children: [
              Column(
                children: [
                  ChatListHeader(
                    topInset: top,
                    tab: _tab,
                    search: _search,
                    onSearch: () => setState(() {}),
                    onTab: (tab) => setState(() {
                      _tab = tab;
                      _menuOpen = false;
                    }),
                    onPlus: () => setState(() => _menuOpen = !_menuOpen),
                  ),
                  Expanded(child: _tabView(query)),
                ],
              ),
              if (_menuOpen)
                Positioned.fill(
                  child: GestureDetector(
                    onTap: () {
                      FocusManager.instance.primaryFocus?.unfocus();
                      _closeMenu();
                    },
                    behavior: HitTestBehavior.opaque,
                    child: const SizedBox.expand(),
                  ),
                ),
              if (_menuOpen)
                Positioned(
                  right: 22.w,
                  top: top + 58.h,
                  child: ChatPlusMenu(
                    onCreateGroup: () {
                      _closeMenu();
                      context.push(AppRoutes.group);
                    },
                    onContacts: () {
                      _closeMenu();
                      context.go(AppRoutes.contacts);
                    },
                    onScan: () {
                      _closeMenu();
                      context.push(AppRoutes.scan);
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tabView(String query) {
    return switch (_tab) {
      ChatListTab.chats => ChatsTabView(query: query),
      ChatListTab.groups => GroupsTabView(query: query),
      ChatListTab.calls => CallsTabView(query: query),
    };
  }
}
