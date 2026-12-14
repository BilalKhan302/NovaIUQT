import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:image_picker/image_picker.dart';

import 'package:iuqt/app/core/errors/app_failure.dart';
import 'package:iuqt/app/core/errors/failure_message.dart';
import 'package:iuqt/app/core/extensions/context_extensions.dart';
import 'package:iuqt/app/core/widgets/cached_user_image.dart';
import 'package:iuqt/app/modules/chat_module/shared/media/chat_media_repository.dart';
import '../../session/viewmodels/session_controller.dart';
import '../models/profile_models.dart';
import '../viewmodels/profile_form_controller.dart';

final profileLocalPhotoProvider = NotifierProvider<ProfileLocalPhoto, String?>(
  ProfileLocalPhoto.new,
);

class ProfileLocalPhoto extends Notifier<String?> {
  @override
  String? build() {
    ref.listen(sessionProvider, (previous, next) {
      final before = previous?.value?.profile?.id;
      final after = next.value?.profile?.id;
      if (before != after) state = null;
    });
    return null;
  }

  void show(String path) => state = path;

  void clear() => state = null;
}

Future<void> pickProfilePhoto(BuildContext context, WidgetRef ref) async {
  final source = await showModalBottomSheet<ImageSource>(
    context: context,
    backgroundColor: Colors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22.r)),
    ),
    builder: (context) {
      final l10n = context.l10n;
      return SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(8.w, 10.h, 8.w, 8.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _SourceTile(
                color: const Color(0xFF7C3AED),
                icon: Icons.photo_camera,
                label: l10n.profilePhotoCamera,
                onTap: () => Navigator.pop(context, ImageSource.camera),
              ),
              _SourceTile(
                color: const Color(0xFF3B82F6),
                icon: Icons.photo_library_outlined,
                label: l10n.profilePhotoGallery,
                onTap: () => Navigator.pop(context, ImageSource.gallery),
              ),
            ],
          ),
        ),
      );
    },
  );
  if (source == null || !context.mounted) return;
  try {
    final file = await ImagePicker().pickImage(
      source: source,
      imageQuality: 85,
    );
    if (file == null || !context.mounted) return;
    ref.read(profileLocalPhotoProvider.notifier).show(file.path);
    final uploaded = await ref
        .read(chatMediaRepositoryProvider)
        .upload(file.path, file.name);
    if (!context.mounted) return;
    final previous = ref.read(sessionProvider).value?.profile?.profileImage;
    final url = absoluteMediaUrl(uploaded.url) ?? uploaded.url;
    final ok = await ref
        .read(profileFormProvider.notifier)
        .save(
          UpdateProfileRequest(profileImage: url, includeProfileImage: true),
        );
    if (!context.mounted) return;
    if (!ok) {
      ref.read(profileLocalPhotoProvider.notifier).clear();
      final failure = ref.read(profileFormProvider).failure;
      if (failure != null) {
        context.showMessage(failureMessage(context.l10n, failure));
      }
      return;
    }
    await evictUserImage(previous);
    if (!context.mounted) return;
    context.showMessage(context.l10n.photoUpdated, success: true);
  } on AppFailure catch (failure) {
    ref.read(profileLocalPhotoProvider.notifier).clear();
    if (context.mounted) {
      context.showMessage(failureMessage(context.l10n, failure));
    }
  } catch (_) {
    ref.read(profileLocalPhotoProvider.notifier).clear();
    if (context.mounted) {
      context.showMessage(context.l10n.errorsPermission);
    }
  }
}

class _SourceTile extends StatelessWidget {
  const _SourceTile({
    required this.color,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final Color color;
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16.r),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 12.h),
        child: Row(
          children: [
            Container(
              width: 44.r,
              height: 44.r,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              alignment: Alignment.center,
              child: Icon(icon, color: Colors.white, size: 22.r),
            ),
            SizedBox(width: 12.w),
            Text(
              label,
              style: TextStyle(
                color: const Color(0xFF2A2158),
                fontSize: 16.sp,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
