import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:iuqt/app/core/extensions/context_extensions.dart';

class ChatAttachmentPanel extends StatelessWidget {
  const ChatAttachmentPanel({required this.onPick, super.key});

  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final items = [
      (Icons.photo_outlined, l10n.chatPickImage, 'image'),
      (Icons.photo_camera_outlined, l10n.chatPickCamera, 'camera'),
      (Icons.videocam_outlined, l10n.chatPickVideo, 'video'),
      (Icons.description_outlined, l10n.chatPickDocs, 'document'),
      (Icons.audio_file_outlined, l10n.chatPickAudio, 'audio'),
      (Icons.person_outline, l10n.chatShareContact, 'contact'),
    ];
    return Padding(
      padding: EdgeInsets.fromLTRB(12.w, 4.h, 12.w, 8.h),
      child: Wrap(
        children: [
          for (final item in items)
            SizedBox(
              width: (1.sw - 24.w) / 3,
              child: _AttachmentButton(
                icon: item.$1,
                label: item.$2,
                onTap: () => onPick(item.$3),
              ),
            ),
        ],
      ),
    );
  }
}

class _AttachmentButton extends StatelessWidget {
  const _AttachmentButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: double.infinity,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40.r,
              height: 40.r,
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHighest,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 20.r, color: scheme.onSurface),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}
