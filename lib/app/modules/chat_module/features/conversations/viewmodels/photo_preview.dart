import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../chat_module/features/auth/session/viewmodels/session_controller.dart';

final photoPreviewProvider =
    NotifierProvider<PhotoPreviewController, Map<String, String>>(
      PhotoPreviewController.new,
    );

class PhotoPreviewController extends Notifier<Map<String, String>> {
  @override
  Map<String, String> build() {
    ref.listen(sessionProvider, (previous, next) {
      final before = previous?.value?.profile?.id;
      final after = next.value?.profile?.id;
      if (before != after) state = const {};
    });
    return const {};
  }

  void show(String conversationId, String path) {
    state = {...state, conversationId: path};
  }

  void clear(String conversationId) {
    if (!state.containsKey(conversationId)) return;
    final next = Map<String, String>.from(state)..remove(conversationId);
    state = next;
  }
}
