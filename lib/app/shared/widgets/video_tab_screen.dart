import 'package:flutter/material.dart';

import '../../core/extensions/context_extensions.dart';
import '../../core/widgets/app_widgets.dart';

class VideoTabScreen extends StatelessWidget {
  const VideoTabScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: const Color(0xFFF7F8FC),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF7F8FC),
        foregroundColor: const Color(0xFF2A2158),
        title: Text(l10n.navVideo),
      ),
      body: FeatureNotice(
        icon: Icons.ondemand_video_outlined,
        title: l10n.videoTabTitle,
        body: l10n.videoTabBody,
      ),
    );
  }
}
