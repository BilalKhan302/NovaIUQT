import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:iuqt/app/core/errors/failure_message.dart';
import 'package:iuqt/app/core/extensions/context_extensions.dart';
import 'package:iuqt/app/core/routing/app_routes.dart';
import 'package:iuqt/app/core/widgets/app_widgets.dart';
import 'package:iuqt/app/modules/chat_module/features/calling/widgets/call_backdrop.dart';
import 'package:iuqt/app/modules/chat_module/features/contacts/views/friend_info_screen.dart';
import '../models/qr_payload.dart';
import '../viewmodels/scan_controller.dart';
import 'qr_widgets.dart';

class QrResultScreen extends ConsumerWidget {
  const QrResultScreen({required this.payload, super.key});

  final String payload;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final parsed = parseQrCode(payload);
    if (parsed is QrUserCode) {
      final uri = Uri.tryParse(payload.trim());
      final id = uri?.queryParameters['id'];
      if (id != null && id.isNotEmpty) {
        final name = uri?.queryParameters['name'];
        return FriendInfoScreen(
          userId: id,
          title: name != null && name.isNotEmpty ? name : parsed.username,
          username: parsed.username,
          imageUrl: uri?.queryParameters['image'],
        );
      }
    }
    final l10n = context.l10n;
    final lookup = ref.watch(scanLookupProvider(payload));
    final ready = lookup.value;
    final found = ready?.user;
    if (ready != null && ready.isUser && found != null && !ready.invalid) {
      return FriendInfoScreen(
        userId: found.id,
        title: found.label,
        username: found.username,
        imageUrl: found.profileImage,
      );
    }
    return Scaffold(
      appBar: AppBar(),
      body: lookup.when(
        loading: () => _ScanPlaceholder(
          title: parsed is QrUserCode ? parsed.username : l10n.scanUnknown,
        ),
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
                      onPressed: () => context.push(
                        AppRoutes.conversationLocation(
                          result.groupId,
                          title: result.previewName,
                          image: result.previewImage,
                          kind: 'group',
                        ),
                      ),
                    )
                  else
                    AppButton(
                      label: l10n.scanJoin,
                      busy: result.busy,
                      onPressed: () async {
                        await controller.joinGroup();
                        if (!context.mounted) return;
                        final joined =
                            ref.read(scanLookupProvider(payload)).value?.joined ??
                            false;
                        if (!joined) return;
                        final latest = ref.read(scanLookupProvider(payload)).value;
                        context.push(
                          AppRoutes.conversationLocation(
                            result.groupId,
                            title: latest?.previewName ?? result.previewName,
                            image: latest?.previewImage ?? result.previewImage,
                            kind: 'group',
                          ),
                        );
                      },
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

class _ScanPlaceholder extends StatelessWidget {
  const _ScanPlaceholder({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          Container(
            height: 220,
            width: double.infinity,
            color: const Color(0xFFEDE7FF),
            alignment: Alignment.bottomCenter,
            child: const Padding(
              padding: EdgeInsets.only(bottom: 24),
              child: CircleAvatar(
                radius: 42,
                backgroundColor: Color(0xFFD9D0F5),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: const TextStyle(
              color: Color(0xFF241B4B),
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 18),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 24),
            child: _ActionShimmerBar(),
          ),
        ],
      ),
    );
  }
}

class _ActionShimmerBar extends StatefulWidget {
  const _ActionShimmerBar();

  @override
  State<_ActionShimmerBar> createState() => _ActionShimmerBarState();
}

class _ActionShimmerBarState extends State<_ActionShimmerBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return Container(
          height: 52,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            gradient: LinearGradient(
              begin: Alignment(-1 + _controller.value * 2, 0),
              end: Alignment(_controller.value * 2, 0),
              colors: const [
                Color(0xFFE7E9F2),
                Color(0xFFF7F8FC),
                Color(0xFFE7E9F2),
              ],
            ),
          ),
        );
      },
    );
  }
}
