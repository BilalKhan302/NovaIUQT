import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'package:iuqt/app/core/errors/app_failure.dart';
import 'package:iuqt/app/core/errors/failure_message.dart';
import 'package:iuqt/app/core/extensions/context_extensions.dart';
import 'package:iuqt/app/core/routing/app_routes.dart';
import 'package:iuqt/app/core/theme/tone.dart';
import 'package:iuqt/app/core/widgets/dismiss_keyboard.dart';
import 'package:iuqt/app/modules/chat_module/features/conversations/apis/chat_repository.dart';
import 'package:iuqt/app/modules/chat_module/features/messages/individual/models/message_models.dart';
import 'package:iuqt/app/modules/chat_module/features/messages/individual/viewmodels/thread_controller.dart';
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

  Future<void> _open(HistoryMessage message) async {
    final failure = await ref
        .read(threadProvider(widget.conversationId).notifier)
        .openAround(message.messageId);
    if (!mounted) return;
    if (failure != null) {
      context.showMessage(failureMessage(context.l10n, failure));
      return;
    }
    context.go(
      AppRoutes.conversationLocation(
        widget.conversationId,
        title: widget.title,
        peerId: widget.peerId,
        image: widget.imageUrl,
        kind: widget.kind,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final label = _day == null
        ? (_from == null ? l10n.chatSearchDate : '${_ymd(_from!)} – ${_to == null ? '' : _ymd(_to!)}')
        : _ymd(_day!);
    return DismissKeyboard(
      child: Scaffold(
        backgroundColor: tonePage(context),
        appBar: AppBar(title: Text(l10n.chatSearchHistory)),
        body: Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 8.h),
              child: TextField(
                controller: _query,
                onChanged: (_) => _schedule(),
                decoration: InputDecoration(
                  hintText: l10n.chatSearchHint,
                  prefixIcon: const Icon(Icons.search),
                  filled: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24.r),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.w),
              child: Row(
                children: [
                  ActionChip(
                    avatar: const Icon(Icons.calendar_today, size: 16),
                    label: Text(label),
                    onPressed: _pickDay,
                  ),
                  SizedBox(width: 8.w),
                  ActionChip(
                    label: Text(l10n.chatSearchRange),
                    onPressed: _pickRange,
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
                      icon: const Icon(Icons.close),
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
                child: _hits.isEmpty
                    ? Center(
                        child: _loading
                            ? const CircularProgressIndicator()
                            : Text(l10n.chatSearchEmpty),
                      )
                    : ListView.separated(
                        itemCount: _hits.length + (_loading ? 1 : 0),
                        separatorBuilder: (_, _) => Divider(height: 1, color: toneLine(context)),
                        itemBuilder: (context, index) {
                          if (index >= _hits.length) {
                            return const Padding(
                              padding: EdgeInsets.all(16),
                              child: Center(child: CircularProgressIndicator()),
                            );
                          }
                          final message = _hits[index];
                          final when = message.createdAt;
                          return ListTile(
                            onTap: () => _open(message),
                            title: Text(
                              message.content?.isNotEmpty == true
                                  ? message.content!
                                  : message.messageType,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: when == null
                                ? null
                                : Text(DateFormat.yMMMd().add_jm().format(when.toLocal())),
                          );
                        },
                      ),
              ),
            ),
          ],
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
