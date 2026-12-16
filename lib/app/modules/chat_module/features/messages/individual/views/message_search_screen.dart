import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';

import 'package:iuqt/app/core/errors/app_failure.dart';
import 'package:iuqt/app/core/extensions/context_extensions.dart';
import 'package:iuqt/app/core/theme/app_colors.dart';
import 'package:iuqt/app/core/theme/tone.dart';
import 'package:iuqt/app/core/widgets/dismiss_keyboard.dart';
import 'package:iuqt/app/modules/chat_module/features/conversations/apis/chat_repository.dart';
import 'package:iuqt/app/modules/chat_module/features/messages/individual/models/message_models.dart';
import 'package:iuqt/app/modules/chat_module/features/messages/individual/viewmodels/search_jump.dart';
import 'package:iuqt/app/modules/chat_module/shared/services/chat_store.dart';

class MessageSearchScreen extends ConsumerStatefulWidget {
  const MessageSearchScreen({
    required this.conversationId,
    this.title,
    this.peerId,
    this.imageUrl,
    this.kind,
    super.key,
  });

  final String conversationId;
  final String? title;
  final String? peerId;
  final String? imageUrl;
  final String? kind;

  @override
  ConsumerState<MessageSearchScreen> createState() => _MessageSearchScreenState();
}

class _MessageSearchScreenState extends ConsumerState<MessageSearchScreen> {
  final _query = TextEditingController();
  var _hits = const <HistoryMessage>[];
  var _loading = false;
  String? _cursor;
  var _hasMore = false;
  DateTime? _day;
  DateTime? _from;
  DateTime? _to;
  var _spot = 0;
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _query.dispose();
    super.dispose();
  }

  void _schedule() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () => _search(reset: true));
  }

  Future<void> _search({required bool reset}) async {
    final text = _query.text.trim();
    final hasDate = _day != null || _from != null || _to != null;
    if (text.isEmpty && !hasDate) {
      setState(() {
        _hits = const [];
        _hasMore = false;
      });
      return;
    }
    if (!reset && (!_hasMore || _loading)) return;
    setState(() => _loading = true);
    final store = ref.read(chatStoreProvider);
    if (reset) {
      final local = await store.searchLocal(
        widget.conversationId,
        query: text,
        from: _rangeStart(),
        to: _rangeEnd(),
      );
      if (!mounted) return;
      setState(() => _hits = local);
    }
    try {
      final page = await ref.read(chatRepositoryProvider).searchMessages(
        conversationId: widget.conversationId,
        query: text.isEmpty ? null : text,
        date: _day == null ? null : _ymd(_day!),
        dateFrom: _day == null && _from != null ? _ymd(_from!) : null,
        dateTo: _day == null && _to != null ? _ymd(_to!) : null,
        tzOffsetMinutes: DateTime.now().timeZoneOffset.inMinutes,
        limit: 20,
        cursor: reset ? null : _cursor,
      );
      if (!mounted) return;
      final merged = _merge(reset ? _hits : _hits, page.items);
      setState(() {
        _hits = merged;
        _cursor = page.nextCursor;
        _hasMore = page.hasMore;
        _loading = false;
        _spot = reset || merged.isEmpty ? 0 : _spot.clamp(0, merged.length - 1);
      });
      await store.saveMessages(page.items);
    } on AppFailure {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<HistoryMessage> _merge(List<HistoryMessage> current, List<HistoryMessage> incoming) {
    final byId = {for (final item in current) item.messageId: item};
    for (final item in incoming) {
      byId[item.messageId] = item;
    }
    final items = byId.values.toList()
      ..sort((a, b) => (b.createdAt ?? DateTime(0)).compareTo(a.createdAt ?? DateTime(0)));
    return items;
  }

  DateTime? _rangeStart() {
    final day = _day;
    if (day != null) return DateTime(day.year, day.month, day.day);
    final from = _from;
    if (from == null) return null;
    return DateTime(from.year, from.month, from.day);
  }

  DateTime? _rangeEnd() {
    final day = _day;
    if (day != null) return DateTime(day.year, day.month, day.day).add(const Duration(days: 1));
    final to = _to;
    if (to == null) return null;
    return DateTime(to.year, to.month, to.day).add(const Duration(days: 1));
  }

  Future<void> _pickDay() async {
    final picked = await showDatePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 1)),
      initialDate: _day ?? DateTime.now(),
    );
    if (picked == null) return;
    setState(() {
      _day = picked;
      _from = null;
      _to = null;
    });
    await _search(reset: true);
  }

  Future<void> _pickRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (picked == null) return;
    setState(() {
      _day = null;
      _from = picked.start;
      _to = picked.end;
    });
    await _search(reset: true);
  }

  void _open(int index) {
    if (_hits.isEmpty) return;
    final spot = index.clamp(0, _hits.length - 1);
    setState(() => _spot = spot);
    ref.read(searchJumpProvider.notifier).show(
      conversationId: widget.conversationId,
      messageIds: [for (final item in _hits) item.messageId],
      index: spot,
    );
    final navigator = Navigator.of(context);
    if (navigator.canPop()) navigator.pop();
    if (navigator.canPop()) navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final ink = toneInk(context, const Color(0xFF241B4B));
    final muted = toneMuted(context, const Color(0xFF8B93A7));
    final searched = _query.text.trim().isNotEmpty || _day != null || _from != null;
    final dayLabel = _day == null ? l10n.chatSearchDate : _ymd(_day!);
    final rangeLabel = _from == null
        ? l10n.chatSearchRange
        : '${_ymd(_from!)} – ${_to == null ? '' : _ymd(_to!)}';
    final fieldBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(24.r),
      borderSide: BorderSide.none,
    );
    return LightChrome(
      child: DismissKeyboard(
        child: Scaffold(
          backgroundColor: Colors.white,
          body: Column(
            children: [
              const _SearchHeader(),
              Padding(
                padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 8.h),
                child: TextField(
                  controller: _query,
                  onChanged: (_) => _schedule(),
                  cursorColor: AppColors.gradientViolet,
                  style: TextStyle(color: ink, fontSize: 15.sp),
                  decoration: InputDecoration(
                    hintText: l10n.chatSearchHistoryHint,
                    hintStyle: const TextStyle(color: Color(0xFF9AA3B2)),
                    prefixIcon: const Icon(Icons.search, color: Color(0xFF9AA3B2)),
                    filled: true,
                    fillColor: const Color(0xFFF4F6FB),
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(vertical: 12.h),
                    border: fieldBorder,
                    enabledBorder: fieldBorder,
                    focusedBorder: fieldBorder,
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(16.w, 4.h, 16.w, 8.h),
                child: Row(
                  children: [
                    _DateChip(
                      label: dayLabel,
                      selected: _day != null,
                      icon: Icons.calendar_today,
                      onTap: _pickDay,
                    ),
                    SizedBox(width: 8.w),
                    _DateChip(
                      label: rangeLabel,
                      selected: _from != null,
                      onTap: _pickRange,
                    ),
                    if (_day != null || _from != null)
                      IconButton(
                        onPressed: () {
                          setState(() {
                            _day = null;
                            _from = null;
                            _to = null;
                          });
                          _search(reset: true);
                        },
                        icon: Icon(Icons.close, color: muted, size: 20.r),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: NotificationListener<ScrollNotification>(
                  onNotification: (notice) {
                    if (notice.metrics.pixels >= notice.metrics.maxScrollExtent - 160) {
                      _search(reset: false);
                    }
                    return false;
                  },
                  child: !searched
                      ? Center(
                          child: Text(
                            l10n.chatSearchHistoryHint,
                            style: TextStyle(color: muted, fontSize: 14.sp),
                          ),
                        )
                      : _hits.isEmpty
                      ? Center(
                          child: _loading
                              ? const CircularProgressIndicator(color: AppColors.gradientViolet)
                              : Text(
                                  l10n.chatSearchEmpty,
                                  style: TextStyle(color: muted, fontSize: 14.sp),
                                ),
                        )
                      : ListView.separated(
                          padding: EdgeInsets.fromLTRB(8.w, 4.h, 8.w, 24.h),
                          itemCount: _hits.length + (_loading ? 1 : 0),
                          separatorBuilder: (_, _) =>
                              Divider(height: 1, indent: 16.w, endIndent: 16.w, color: toneLine(context)),
                          itemBuilder: (context, index) {
                            if (index >= _hits.length) {
                              return const Padding(
                                padding: EdgeInsets.all(16),
                                child: Center(
                                  child: CircularProgressIndicator(color: AppColors.gradientViolet),
                                ),
                              );
                            }
                            final message = _hits[index];
                            final when = message.createdAt;
                            final preview = message.content?.trim();
                            final body = preview != null && preview.isNotEmpty
                                ? preview
                                : message.messageType;
                            final who = message.sender?.label ?? '';
                            final selected = index == _spot;
                            return ListTile(
                              selected: selected,
                              selectedTileColor: AppColors.gradientViolet.withValues(alpha: 0.08),
                              onTap: () => _open(index),
                              title: Text(
                                who.isEmpty ? body : who,
                                maxLines: who.isEmpty ? 2 : 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: who.isEmpty ? ink : AppColors.gradientViolet,
                                  fontSize: who.isEmpty ? 14.sp : 13.sp,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              subtitle: who.isEmpty
                                  ? null
                                  : Text(
                                      body,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(color: ink, fontSize: 14.sp),
                                    ),
                              trailing: when == null
                                  ? null
                                  : Text(
                                      DateFormat.MMMd().add_jm().format(when.toLocal()),
                                      style: TextStyle(color: muted, fontSize: 11.sp),
                                    ),
                            );
                          },
                        ),
                ),
              ),
              if (_hits.isNotEmpty)
                SearchJumpBar(
                  index: _spot.clamp(0, _hits.length - 1),
                  total: _hits.length,
                  onBefore: _spot < _hits.length - 1 ? () => _open(_spot + 1) : null,
                  onAfter: _spot > 0 ? () => _open(_spot - 1) : null,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

const _headerBg =
    'assets/iuqt_icons/chatModuleIcons/bg_gradient_screens/chat_module_main_screens_bg.png';

class _SearchHeader extends StatelessWidget {
  const _SearchHeader();

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.viewPaddingOf(context).top;
    return DecoratedBox(
      decoration: const BoxDecoration(
        image: DecorationImage(
          image: AssetImage(_headerBg),
          fit: BoxFit.cover,
          alignment: Alignment.topCenter,
        ),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(16.w, top + 8.h, 16.w, 18.h),
        child: Row(
          children: [
            Material(
              color: Colors.white.withValues(alpha: 0.28),
              shape: const CircleBorder(),
              clipBehavior: Clip.antiAlias,
              child: IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 18.r),
              ),
            ),
            Expanded(
              child: Text(
                context.l10n.chatSearchHistory,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18.sp,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            SizedBox(width: 48.r),
          ],
        ),
      ),
    );
  }
}

class _DateChip extends StatelessWidget {
  const _DateChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final color = selected ? Colors.white : toneInk(context, const Color(0xFF241B4B));
    return GestureDetector(
      onTap: onTap,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: selected ? AppColors.gradientViolet : const Color(0xFFF4F6FB),
          borderRadius: BorderRadius.circular(18.r),
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 14.r, color: color),
                SizedBox(width: 6.w),
              ],
              Text(
                label,
                style: TextStyle(color: color, fontSize: 13.sp, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _ymd(DateTime value) {
  final month = value.month.toString().padLeft(2, '0');
  final day = value.day.toString().padLeft(2, '0');
  return '${value.year}-$month-$day';
}
