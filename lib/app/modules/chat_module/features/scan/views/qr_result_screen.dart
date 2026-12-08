import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:iuqt/app/core/errors/failure_message.dart';
import 'package:iuqt/app/core/extensions/context_extensions.dart';
import 'package:iuqt/app/core/routing/app_routes.dart';
import 'package:iuqt/app/core/widgets/app_widgets.dart';
import 'package:iuqt/app/modules/chat_module/features/calling/widgets/call_backdrop.dart';
import '../viewmodels/scan_controller.dart';
import 'qr_widgets.dart';

class QrResultScreen extends ConsumerWidget {
  const QrResultScreen({required this.payload, super.key});

  final String payload;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final lookup = ref.watch(scanLookupProvider(payload));
    return Scaffold(
      appBar: AppBar(),
      body: lookup.when(
        loading: () => const LoadingBlock(),
        error: (error, _) => ErrorBlock(
          message: l10n.scanInvalid,
          retryLabel: l10n.commonRetry,
          onRetry: () => ref.invalidate(scanLookupProvider(payload)),
        ),
        data: (result) {
          if (result.invalid) {
            return ErrorBlock(message: l10n.scanInvalid, retryLabel: l10n.commonClose, onRetry: () => context.pop());
          }
          final controller = ref.read(scanLookupProvider(payload).notifier);
          final failure = result.failure;
          final incoming = failure?.isIncomingFriendRequest == true || result.status?.status == 'request_received';
          final sent = result.status?.status == 'request_sent';
          return CallBackdrop(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(28, 36, 28, 28),
              child: Column(
                children: [
                  ScanAvatar(name: result.previewName, imageUrl: result.previewImage, radius: 56),
                  const SizedBox(height: 18),
                  Text(
                    result.previewName.isEmpty ? l10n.scanUnknown : result.previewName,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    result.isUser
                        ? '@${result.previewUsername}'
                        : l10n.scanGroup,
                    style: const TextStyle(color: Color(0xFF5C6775)),
                  ),
                  const Spacer(),
                  if (failure != null && !incoming)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(failureMessage(l10n, failure), textAlign: TextAlign.center),
                    ),
                  if (result.mine)
                    Text(l10n.scanMine, textAlign: TextAlign.center)
                  else if (result.isUser && result.isFriend)
                    AppButton(
                      label: l10n.scanOpenFriend,
                      onPressed: () {
                        final user = result.user;
                        if (user == null) return;
                        context.push(
                          AppRoutes.friendInfoLocation(
                            user.id,
                            title: user.label,
                            username: user.username,
                            image: user.profileImage,
                          ),
                        );
                      },
                    )
                  else if (result.isUser && incoming)
                    AppButton(
                      label: l10n.contactsAccept,
                      busy: result.busy,
                      onPressed: controller.acceptIncoming,
                    )
                  else if (result.isUser && sent)
                    Text(l10n.scanRequestSent, textAlign: TextAlign.center)
                  else if (result.isUser && result.user != null)
                    AppButton(
                      label: l10n.scanAddFriend,
                      busy: result.busy,
                      onPressed: controller.sendRequest,
                    )
                  else if (result.joined)
                    AppButton(
                      label: l10n.scanOpenGroup,
                      onPressed: () => context.push(AppRoutes.groupInfoLocation(result.groupId)),
                    )
                  else
                    AppButton(
                      label: l10n.scanJoin,
                      busy: result.busy,
                      onPressed: controller.joinGroup,
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
