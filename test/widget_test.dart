import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:iuqt/app/app.dart';
import 'package:iuqt/app/core/errors/app_failure.dart';
import 'package:iuqt/app/core/storage/secure_storage_service.dart';
import 'package:iuqt/app/core/storage/storage_providers.dart';
import 'package:iuqt/app/core/utils/validators.dart';
import 'package:iuqt/app/modules/chat_module/features/auth/session/models/auth_models.dart';
import 'package:iuqt/app/modules/chat_module/features/conversations/models/conversation_models.dart';
import 'package:iuqt/app/shared/models/user_profile.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('english and chinese catalogs contain the same keys', () {
    final en =
        jsonDecode(
              File(
                'lib/app/core/localization/l10n/app_en.arb',
              ).readAsStringSync(),
            )
            as Map<String, dynamic>;
    final zh =
        jsonDecode(
              File(
                'lib/app/core/localization/l10n/app_zh_CN.arb',
              ).readAsStringSync(),
            )
            as Map<String, dynamic>;
    final enKeys = en.keys.where((key) => !key.startsWith('@')).toSet();
    final zhKeys = zh.keys.where((key) => !key.startsWith('@')).toSet();
    expect(zhKeys, enKeys);
  });

  test('phone numbers drop leading zeros and keep 7 to 15 digits', () {
    expect(Validators.normalizePhone('03409086301'), '3409086301');
    expect(Validators.isPhone('03409086301'), isTrue);
    expect(Validators.isPhone('123'), isFalse);
    expect(Validators.isCountryCode('+92'), isTrue);
    expect(Validators.isUsername('ahzaz'), isTrue);
    expect(Validators.isUsername('Ahzaz'), isFalse);
    expect(
      Validators.isProfileImageUrl(
        'https://res.cloudinary.com/demo/image/upload/sample.jpg',
      ),
      isTrue,
    );
    expect(Validators.isProfileImageUrl('http://example.com/a.jpg'), isFalse);
  });

  test('login verify and profile json round trip', () {
    const raw = {
      'message': 'ok',
      'access_token': 'access',
      'refresh_token': 'refresh',
      'access_token_expires_at': '2026-11-26T08:00:00Z',
      'refresh_token_expires_at': '2026-12-03T07:00:00Z',
      'user': {
        'id': 'user-1',
        'phone_number': '3409086301',
        'country_code': '+92',
        'email_verified': false,
        'username': 'ahzaz',
        'display_name': 'Ahzaz',
      },
    };
    final parsed = LoginVerifyResponse.fromJson(raw);
    expect(parsed.accessToken, 'access');
    expect(parsed.user.username, 'ahzaz');
    expect(parsed.user.hasIdentity, isTrue);
    final again = UserProfile.fromJson(
      parsed.toJson()['user'] as Map<String, dynamic>,
    );
    expect(again.id, 'user-1');
  });

  test('conversation page parses nullable last message', () {
    final page = ConversationPage.fromJson({
      'items': [
        {
          'conversation_id': 'c1',
          'type': 'private',
          'participant': {
            'user_id': 'u2',
            'display_name': 'Alice',
            'online': true,
            'last_seen_at': null,
          },
          'last_message': null,
          'unread_count': 2,
          'can_message': false,
        },
      ],
      'limit': 20,
      'offset': 0,
      'total': 1,
    });
    expect(page.items.single.lastMessage, isNull);
    expect(page.items.single.canMessage, isFalse);
    expect(page.items.single.unreadCount, 2);
  });

  test('friend conflict body keeps request id', () {
    final failure = AppFailure.fromResponse(409, {
      'error': 'incoming friend request already pending',
      'request_id': 'req-1',
      'status': 'request_received',
    });
    expect(failure.isIncomingFriendRequest, isTrue);
    expect(failure.requestId, 'req-1');
  });

  testWidgets('onboarding is shown in English before a session exists', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        retry: (retryCount, error) => null,
        overrides: [
          sharedPreferencesProvider.overrideWithValue(preferences),
          secureStoreProvider.overrideWithValue(MemorySecureStore()),
        ],
        child: const IuqtApp(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Talk with people you trust'), findsOneWidget);
  });

  testWidgets('saved simplified Chinese is restored on startup', (tester) async {
    SharedPreferences.setMockInitialValues({'locale_code': 'zh_CN'});
    final preferences = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        retry: (retryCount, error) => null,
        overrides: [
          sharedPreferencesProvider.overrideWithValue(preferences),
          secureStoreProvider.overrideWithValue(MemorySecureStore()),
        ],
        child: const IuqtApp(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('只和信任的人交谈'), findsOneWidget);
    expect(find.text('Talk with people you trust'), findsNothing);
  });
}
