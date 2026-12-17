import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../../../core/routing/app_routes.dart';
import '../../../../../core/theme/tone.dart';
import '../../../../../core/widgets/dismiss_keyboard.dart';
import '../../contacts/viewmodels/contacts_controller.dart';
import 'calls_tab_view.dart';
import 'chats_tab_view.dart';
import 'groups_tab_view.dart';
import '../../notifications/viewmodels/push_controller.dart';
import '../widgets/conversation_tile.dart';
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
  final _searchFocus = FocusNode();
  final _swipes = ChatSwipeLock();
  GoRouter? _router;
  var _tab = ChatListTab.chats;
  var _menuOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final pending = ref.read(pushListTabProvider);
      if (pending == null) return;
      setState(() => _tab = pending);
      ref.read(pushListTabProvider.notifier).clear();
    });
  }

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
    _searchFocus.dispose();
    _search.dispose();
    super.dispose();
  }

  void _onRoute() {
    if (!mounted) return;
    final onList = _router?.state.uri.path == AppRoutes.chats;
    if (!onList) {
      _swipes.close();
      _closeMenu();
      _searchFocus.canRequestFocus = false;
      _searchFocus.unfocus();
      return;
    }
    if (_searchFocus.canRequestFocus) return;
    _searchFocus.unfocus();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _searchFocus.unfocus();
      _searchFocus.canRequestFocus = true;
    });
  }

  void _closeMenu() {
    if (!_menuOpen) return;
    setState(() => _menuOpen = false);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(pushListTabProvider, (previous, next) {
      if (next == null || !mounted) return;
      setState(() => _tab = next);
      ref.read(pushListTabProvider.notifier).clear();
    });
    final top = MediaQuery.viewPaddingOf(context).top;
    final query = _search.text.trim().toLowerCase();
    return DismissKeyboard(
      child: AnnotatedRegion<SystemUiOverlayStyle>(
      value: toneDark(context)
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        backgroundColor: Colors.white,
        body: ChatSwipeScope(
          lock: _swipes,
          child: GestureDetector(
          onTap: () {
            _swipes.close();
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
                    searchFocus: _searchFocus,
                    onSearch: () => setState(() {}),
                    onTab: (tab) => setState(() {
                      _swipes.close();
                      _tab = tab;
                      _menuOpen = false;
                    }),
                    requestCount:
                        ref.watch(contactsProvider).value?.received.length ?? 0,
                    onPlus: () {
                      _swipes.close();
                      setState(() => _menuOpen = !_menuOpen);
                      if (_menuOpen) {
                        ref.read(contactsProvider.notifier).refreshRequests(force: true);
                      }
                    },
                  ),
                  Expanded(child: _tabView(query)),
                ],
              ),
              if (_menuOpen)
                Positioned.fill(
                  child: GestureDetector(
                    onTap: () {
                      _swipes.close();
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
                    requestCount:
                        ref.watch(contactsProvider).value?.received.length ?? 0,
                    onCreateGroup: () {
                      _swipes.close();
                      _closeMenu();
                      context.push(AppRoutes.group);
                    },
                    onContacts: () {
                      _swipes.close();
                      _closeMenu();
                      context.push(AppRoutes.contacts);
                    },
                    onScan: () {
                      _swipes.close();
                      _closeMenu();
                      context.push(AppRoutes.scan);
                    },
                  ),
                ),
            ],
          ),
          ),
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
