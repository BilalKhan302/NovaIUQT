import 'package:emoji_picker_flutter/emoji_picker_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:iuqt/app/core/extensions/context_extensions.dart';
import 'package:iuqt/app/core/theme/app_colors.dart';
import 'chat_attachment_panel.dart';
import 'voice_record_panel.dart';

const _chatIcons = 'assets/iuqt_icons/chatModuleIcons/messages_chat_subscreen';

enum _ComposerPanel { none, attachments, voice, emoji }

class ChatComposerController {
  _ChatComposerState? _state;

  void dismiss() => _state?.dismiss();
}

class ChatComposer extends StatefulWidget {
  const ChatComposer({
    required this.controller,
    required this.onSend,
    required this.onPick,
    required this.onVoice,
    this.composerController,
    this.replyText,
    this.onCloseReply,
    this.editText,
    this.onCloseEdit,
    super.key,
  });

  final TextEditingController controller;
  final VoidCallback onSend;
  final ValueChanged<String> onPick;
  final void Function(String path, int seconds) onVoice;
  final ChatComposerController? composerController;
  final String? replyText;
  final VoidCallback? onCloseReply;
  final String? editText;
  final VoidCallback? onCloseEdit;

  @override
  State<ChatComposer> createState() => _ChatComposerState();
}

class _ChatComposerState extends State<ChatComposer> {
  final _focus = FocusNode();
  var _panel = _ComposerPanel.none;
  var _switching = false;

  static const _motion = Duration(milliseconds: 220);

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onText);
    widget.composerController?._state = this;
  }

  @override
  void didUpdateWidget(ChatComposer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onText);
      widget.controller.addListener(_onText);
    }
    if (oldWidget.composerController != widget.composerController) {
      oldWidget.composerController?._state = null;
      widget.composerController?._state = this;
    }
  }

  @override
  void dispose() {
    if (widget.composerController?._state == this) {
      widget.composerController?._state = null;
    }
    widget.controller.removeListener(_onText);
    _focus.dispose();
    super.dispose();
  }

  void dismiss() {
    _focus.unfocus();
    if (_panel == _ComposerPanel.none) return;
    setState(() {
      _panel = _ComposerPanel.none;
      _focus.canRequestFocus = true;
    });
  }

  void _onText() {
    if (widget.controller.text.trim().isNotEmpty &&
        _panel != _ComposerPanel.none &&
        _panel != _ComposerPanel.emoji) {
      _focus.canRequestFocus = true;
      setState(() => _panel = _ComposerPanel.none);
      return;
    }
    setState(() {});
  }

  void _insertEmoji(String emoji) {
    final value = widget.controller.value;
    final text = value.text;
    final start = value.selection.start < 0 ? text.length : value.selection.start;
    final end = value.selection.end < 0 ? text.length : value.selection.end;
    final next = text.replaceRange(start, end, emoji);
    widget.controller.value = TextEditingValue(
      text: next,
      selection: TextSelection.collapsed(offset: start + emoji.length),
    );
  }

  Future<void> _show(_ComposerPanel next) async {
    if (_switching) return;
    if (_panel == next) {
      setState(() {
        _panel = _ComposerPanel.none;
        _focus.canRequestFocus = true;
      });
      return;
    }
    _switching = true;
    if (_focus.hasFocus) {
      _focus.unfocus();
      await Future<void>.delayed(_motion);
    }
    if (!mounted) return;
    if (_panel != _ComposerPanel.none) {
      setState(() => _panel = _ComposerPanel.none);
      await Future<void>.delayed(_motion);
    }
    if (!mounted) return;
    setState(() {
      _panel = next;
      _focus.canRequestFocus = next == _ComposerPanel.emoji;
    });
    _switching = false;
  }

  Future<void> _closeThenType() async {
    if (_switching || _panel == _ComposerPanel.none) return;
    _switching = true;
    _focus.canRequestFocus = false;
    _focus.unfocus();
    setState(() => _panel = _ComposerPanel.none);
    await Future<void>.delayed(_motion);
    if (!mounted) return;
    _focus.canRequestFocus = true;
    _focus.requestFocus();
    _switching = false;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final hasText = widget.controller.text.trim().isNotEmpty;
    return Material(
      color: dark ? AppColors.darkSurface : Colors.white,
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.editText != null)
              Padding(
                padding: EdgeInsets.fromLTRB(16.w, 8.h, 8.w, 0),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.gradientViolet.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12.r),
                    border: const Border(
                      left: BorderSide(color: AppColors.gradientViolet, width: 3),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(10.w, 8.h, 8.w, 8.h),
                          child: Text(
                            widget.editText!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: AppColors.gradientViolet,
                              fontSize: 13.sp,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: widget.onCloseEdit,
                        icon: Icon(Icons.close, size: 18.r, color: const Color(0xFF8B93A7)),
                      ),
                    ],
                  ),
                ),
              ),
            if (widget.replyText != null)
              Padding(
                padding: EdgeInsets.fromLTRB(16.w, 8.h, 8.w, 0),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.gradientViolet.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12.r),
                    border: const Border(
                      left: BorderSide(color: AppColors.gradientViolet, width: 3),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(10.w, 8.h, 8.w, 8.h),
                          child: Text(
                            widget.replyText!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: AppColors.gradientViolet,
                              fontSize: 13.sp,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: widget.onCloseReply,
                        icon: Icon(Icons.close, size: 18.r, color: const Color(0xFF8B93A7)),
                      ),
                    ],
                  ),
                ),
              ),
            Padding(
              padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 8.h),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _GradientIconButton(
                    tooltip: l10n.chatAttachment,
                    asset: '$_chatIcons/plus_icon.svg',
                    diameter: 36.r,
                    iconSize: 16.r,
                    onPressed: () => _show(_ComposerPanel.attachments),
                  ),
                  SizedBox(width: 8.w),
                  _EmojiButton(
                    tooltip: l10n.chatTypeMessage,
                    diameter: 36.r,
                    iconSize: 18.r,
                    onPressed: () => _show(_ComposerPanel.emoji),
                  ),
                  SizedBox(width: 8.w),
                  Expanded(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: dark
                            ? AppColors.darkBackground
                            : const Color(0xFFF3F4F8),
                        borderRadius: BorderRadius.circular(24.r),
                        border: Border.all(
                          color: dark
                              ? Colors.white12
                              : const Color(0xFFE4E7EF),
                        ),
                      ),
                      child: Theme(
                        data: Theme.of(context).copyWith(
                          textSelectionTheme: TextSelectionThemeData(
                            cursorColor: AppColors.gradientViolet,
                            selectionColor: AppColors.gradientViolet.withValues(alpha: 0.28),
                            selectionHandleColor: AppColors.gradientViolet,
                          ),
                        ),
                        child: TextField(
                        controller: widget.controller,
                        focusNode: _focus,
                        minLines: 1,
                        maxLines: 4,
                        textInputAction: TextInputAction.newline,
                        textAlignVertical: TextAlignVertical.center,
                        cursorColor: AppColors.gradientViolet,
                        style: TextStyle(fontSize: 15.sp, height: 1.15),
                        strutStyle: StrutStyle(
                          fontSize: 15.sp,
                          height: 1.15,
                          forceStrutHeight: true,
                        ),
                        onTap: _closeThenType,
                        decoration: InputDecoration(
                          hintText: l10n.chatTypeMessage,
                          isCollapsed: true,
                          filled: false,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          disabledBorder: InputBorder.none,
                          errorBorder: InputBorder.none,
                          focusedErrorBorder: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 14.w,
                            vertical: 10.h,
                          ),
                        ),
                      ),
                    ),
                    ),
                  ),
                  SizedBox(width: 8.w),
                  AnimatedSwitcher(
                    duration: _motion,
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    child: hasText
                        ? _GradientIconButton(
                            key: const ValueKey('send'),
                            tooltip: l10n.commonSend,
                            asset: '$_chatIcons/send_message_icon.svg',
                            diameter: 42.r,
                            iconSize: 22.r,
                            onPressed: widget.onSend,
                          )
                        : IconButton(
                            key: const ValueKey('mic'),
                            tooltip: l10n.chatPreviewAudio,
                            onPressed: () => _show(_ComposerPanel.voice),
                            icon: Icon(
                              Icons.mic_none,
                              color: _panel == _ComposerPanel.voice
                                  ? AppColors.gradientViolet
                                  : AppColors.inkMuted,
                            ),
                          ),
                  ),
                ],
              ),
            ),
            AnimatedSize(
              duration: _motion,
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: AnimatedSwitcher(
                duration: _motion,
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, animation) =>
                    FadeTransition(opacity: animation, child: child),
                child: switch (_panel) {
                  _ComposerPanel.attachments => ChatAttachmentPanel(
                    key: const ValueKey('attachments'),
                    onPick: (type) {
                      setState(() {
                        _panel = _ComposerPanel.none;
                        _focus.canRequestFocus = true;
                      });
                      widget.onPick(type);
                    },
                  ),
                  _ComposerPanel.voice => VoiceRecordPanel(
                    key: const ValueKey('voice'),
                    onSend: widget.onVoice,
                    onDenied: () => context.showMessage(l10n.chatMicPermission),
                    onTooShort: () => context.showMessage(l10n.chatVoiceTooShort),
                  ),
                  _ComposerPanel.emoji => SizedBox(
                    key: const ValueKey('emoji'),
                    height: 280.h,
                    child: EmojiPicker(
                      onEmojiSelected: (_, emoji) => _insertEmoji(emoji.emoji),
                      config: Config(
                        height: 280.h,
                        checkPlatformCompatibility: true,
                        emojiViewConfig: EmojiViewConfig(
                          backgroundColor: dark
                              ? AppColors.darkSurface
                              : Colors.white,
                        ),
                        categoryViewConfig: CategoryViewConfig(
                          backgroundColor: dark
                              ? AppColors.darkSurface
                              : Colors.white,
                          indicatorColor: AppColors.gradientViolet,
                          iconColor: dark ? Colors.white : Colors.grey,
                          iconColorSelected: AppColors.gradientViolet,
                        ),
                        bottomActionBarConfig: const BottomActionBarConfig(
                          enabled: false,
                        ),
                      ),
                    ),
                  ),
                  _ComposerPanel.none => const SizedBox(
                    key: ValueKey('none'),
                    width: double.infinity,
                  ),
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmojiButton extends StatelessWidget {
  const _EmojiButton({
    required this.tooltip,
    required this.onPressed,
    required this.diameter,
    required this.iconSize,
  });

  final String tooltip;
  final VoidCallback onPressed;
  final double diameter;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          customBorder: const CircleBorder(),
          child: Ink(
            width: diameter,
            height: diameter,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: dark ? AppColors.darkBackground : const Color(0xFFF3F4F8),
              border: Border.all(color: dark ? Colors.white12 : const Color(0xFFE4E7EF)),
            ),
            child: Center(
              child: SvgPicture.asset(
                '$_chatIcons/emoji_icom.svg',
                width: iconSize,
                height: iconSize,
                colorFilter: dark
                    ? const ColorFilter.mode(Colors.white, BlendMode.srcIn)
                    : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GradientIconButton extends StatelessWidget {
  const _GradientIconButton({
    required this.tooltip,
    required this.asset,
    required this.onPressed,
    required this.diameter,
    required this.iconSize,
    super.key,
  });

  final String tooltip;
  final String asset;
  final VoidCallback onPressed;
  final double diameter;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          customBorder: const CircleBorder(),
          child: Ink(
            width: diameter,
            height: diameter,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: AppColors.brandGradient,
            ),
            child: Center(
              child: SvgPicture.asset(
                asset,
                width: iconSize,
                height: iconSize,
                colorFilter: const ColorFilter.mode(Colors.white, BlendMode.srcIn),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
