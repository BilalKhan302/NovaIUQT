import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../modules/chat_module/features/auth/onboarding/views/onboarding_screen.dart';
import '../../modules/chat_module/features/auth/profile/views/profile_edit_screen.dart';
import '../../modules/chat_module/features/auth/profile/views/mine_screen.dart';
import '../../modules/chat_module/features/auth/profile/views/personal_information_screen.dart';
import '../../modules/chat_module/features/discover/views/discover_screen.dart';
import '../../modules/chat_module/features/auth/profile/views/profile_setup_screen.dart';
import '../../modules/chat_module/features/auth/profile/views/settings_screen.dart';
import '../../modules/chat_module/features/auth/session/views/otp_screen.dart';
import '../../modules/chat_module/features/auth/session/views/phone_screen.dart';
import '../../modules/chat_module/features/auth/session/views/splash_screen.dart';
import '../../modules/chat_module/features/messages/group/views/group_chat_screen.dart';
import '../../modules/chat_module/features/messages/group/views/group_info_screen.dart';
import '../../modules/chat_module/features/contacts/views/contacts_screen.dart';
import '../../modules/chat_module/features/contacts/views/friend_requests_screen.dart';
import '../../modules/chat_module/features/contacts/views/new_friends_screen.dart';
import '../../modules/chat_module/features/contacts/views/friend_info_screen.dart';
import '../../modules/chat_module/features/scan/views/qr_code_screen.dart';
import '../../modules/chat_module/features/scan/views/qr_result_screen.dart';
import '../../modules/chat_module/features/scan/views/qr_scan_screen.dart';
import '../../modules/chat_module/features/conversations/views/conversation_list_screen.dart';
import '../../modules/chat_module/features/messages/individual/views/chat_screen.dart';
import '../../modules/chat_module/features/messages/individual/views/chat_media_viewer.dart';
import '../../shared/widgets/home_shell.dart';
import '../../shared/widgets/video_tab_screen.dart';
import '../../shared/widgets/not_found_screen.dart';
import '../theme/tone.dart';
import 'app_routes.dart';
import 'route_guards.dart';

final rootNavigatorKey = GlobalKey<NavigatorState>();

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = RouterRefresh(ref);
  ref.onDispose(refresh.dispose);
  final router = GoRouter(
    navigatorKey: rootNavigatorKey,
    observers: [chatRouteObserver],
    initialLocation: AppRoutes.splash,
    refreshListenable: refresh,
    redirect: (context, state) => appRedirect(ref, state),
    errorBuilder: (context, state) => const NotFoundScreen(),
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: AppRoutes.phone,
        builder: (context, state) {
          final register = state.uri.queryParameters['mode'] == 'register';
          return PhoneScreen(
            register: register,
            accountCreated: state.uri.queryParameters['created'] == '1',
          );
        },
      ),
      GoRoute(
        path: AppRoutes.otp,
        builder: (context, state) => const OtpScreen(),
      ),
      GoRoute(
        path: AppRoutes.profileSetup,
        builder: (context, state) => const ProfileSetupScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return HomeShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.chats,
                builder: (context, state) => const ConversationListScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.discover,
                builder: (context, state) => const DiscoverScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.video,
                builder: (context, state) => const VideoTabScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.profile,
                builder: (context, state) => const MineScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.contacts,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const LightChrome(child: ContactsScreen()),
      ),
      GoRoute(
        path: AppRoutes.personalInfo,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) =>
            const LightChrome(child: PersonalInformationScreen()),
      ),
      GoRoute(
        path: AppRoutes.settings,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const LightChrome(child: SettingsScreen()),
      ),
      GoRoute(
        path: AppRoutes.profileEdit,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) =>
            const LightChrome(child: ProfileEditScreen()),
      ),
      GoRoute(
        path: AppRoutes.mediaViewer,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => ChatMediaViewer(
          mediaId: state.pathParameters['mediaId'] ?? '',
          category: state.uri.queryParameters['category'] ?? 'image',
          filePath: state.uri.queryParameters['file'],
        ),
      ),
      GoRoute(
        path: AppRoutes.conversation,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => ChatScreen(
          conversationId: state.pathParameters['conversationId'] ?? '',
          title: state.uri.queryParameters['title'],
          peerId: state.uri.queryParameters['peer'],
          imageUrl: state.uri.queryParameters['image'],
          kind: state.uri.queryParameters['kind'],
        ),
      ),
      GoRoute(
        path: AppRoutes.groupInfo,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => LightChrome(
          child: GroupInfoScreen(
            conversationId: state.pathParameters['conversationId'] ?? '',
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.scan,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const LightChrome(child: QrScanScreen()),
      ),
      GoRoute(
        path: AppRoutes.scanResult,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => LightChrome(
          child: QrResultScreen(payload: state.uri.queryParameters['code'] ?? ''),
        ),
      ),
      GoRoute(
        path: AppRoutes.qrCode,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => LightChrome(
          child: QrCodeScreen(
            payload: state.uri.queryParameters['payload'] ?? '',
            title: state.uri.queryParameters['title'] ?? '',
            subtitle: state.uri.queryParameters['subtitle'] ?? '',
            imageUrl: state.uri.queryParameters['image'] ?? '',
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.newFriends,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const LightChrome(child: NewFriendsScreen()),
      ),
      GoRoute(
        path: AppRoutes.friendRequests,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) =>
            const LightChrome(child: FriendRequestsScreen()),
      ),
      GoRoute(
        path: AppRoutes.friendInfo,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => LightChrome(
          child: FriendInfoScreen(
            userId: state.uri.queryParameters['id'] ?? '',
            title: state.uri.queryParameters['title'] ?? '',
            username: state.uri.queryParameters['username'],
            imageUrl: state.uri.queryParameters['image'],
            knownFriend: state.uri.queryParameters['friend'] == '1',
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.group,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const GroupChatScreen(),
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
