import 'package:flutter/material.dart';

/// Clears the focused field when a pointer lands outside it, including taps
/// that a list row would otherwise absorb.
class DismissKeyboard extends StatelessWidget {
  const DismissKeyboard({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (event) {
        final focus = FocusManager.instance.primaryFocus;
        if (focus == null || !focus.hasFocus) return;
        final object = focus.context?.findRenderObject();
        if (object is RenderBox && object.attached && object.hasSize) {
          final rect = object.localToGlobal(Offset.zero) & object.size;
          if (rect.inflate(12).contains(event.position)) return;
        }
        focus.unfocus();
      },
      child: child,
    );
  }
}
