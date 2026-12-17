import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'core/localization/generated/app_localizations.dart';
import 'core/localization/providers/locale_controller.dart';
import 'core/routing/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_controller.dart';
import 'modules/chat_module/features/auth/session/viewmodels/country_catalog_controller.dart';
import 'modules/chat_module/features/auth/session/views/widgets/auth_flow_guard.dart';
import 'modules/chat_module/features/calling/viewmodels/call_controller.dart';
import 'modules/chat_module/features/calling/views/call_screen.dart';
import 'modules/chat_module/features/calling/widgets/call_ringtone.dart';
import 'modules/chat_module/features/notifications/widgets/push_banner_host.dart';
import 'modules/chat_module/shared/services/chat_socket_service.dart';

class IuqtApp extends ConsumerWidget {
  const IuqtApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final themeMode = ref.watch(themeControllerProvider);
    final locale = ref.watch(localeControllerProvider);
    ref.watch(chatSocketControllerProvider);
    ref.watch(callControllerProvider);
    return ScreenUtilInit(
      designSize: const Size(390, 844),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, child) {
        return MaterialApp.router(
          title: 'IUQT',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: themeMode,
          locale: locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          routerConfig: router,
          builder: (context, child) {
            return Stack(
              children: [
                ?child,
                const AuthFlowGuard(),
                const CountryCatalogBootstrap(),
                const PushBannerHost(),
                const CallOverlay(),
                const CallRingtoneHost(),
              ],
            );
          },
        );
      },
    );
  }
}
