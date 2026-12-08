import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/extensions/context_extensions.dart';
import '../../core/routing/app_routes.dart';
import '../../core/widgets/app_widgets.dart';

class NotFoundScreen extends StatelessWidget {
  const NotFoundScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      body: FeatureNotice(
        icon: Icons.search_off,
        title: l10n.notFoundTitle,
        body: l10n.notFoundBody,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.go(AppRoutes.chats),
        label: Text(l10n.notFoundHome),
      ),
    );
  }
}
