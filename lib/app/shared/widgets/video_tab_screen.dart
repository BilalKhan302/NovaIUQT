import 'package:flutter/material.dart';

import '../../core/extensions/context_extensions.dart';
import '../../core/widgets/app_widgets.dart';

class VideoTabScreen extends StatelessWidget {
  const VideoTabScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.navVideo)),
      body: FeatureNotice(
        icon: Icons.ondemand_video_outlined,
        title: l10n.videoTabTitle,
        body: l10n.videoTabBody,
      ),
    );
  }
}
