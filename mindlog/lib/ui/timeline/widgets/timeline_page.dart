import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../data/model/diary_entry.dart';
import '../../../data/repositories/diary_repository.dart';
import '../view_models/timeline_view_models.dart';

import 'timeline_header.dart';
import 'timeline_entry.dart';

class TimelinePage extends StatelessWidget {
  const TimelinePage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => TimelineViewModel(
        repository: context.read<IDiaryRepository>(),
      )..fetchEntries(),
      child: const _TimelineBody(),
    );
  }
}

class _TimelineBody extends StatefulWidget {
  const _TimelineBody();

  @override
  State<_TimelineBody> createState() => _TimelineBodyState();
}

class _TimelineBodyState extends State<_TimelineBody> {
  bool _isSearching = false;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<TimelineViewModel>();
    final list = vm.entries;

    return SafeArea(
      child: Column(
        children: [
          TimelineHeader(
            isSearching: _isSearching,
            onSearchTap: () => setState(() => _isSearching = true),
            onCancelSearch: () {
              setState(() => _isSearching = false);
              vm.clearSearch();
            },
            onSearchChanged: vm.updateSearchQuery,
            onCalendarTap: () async {
  await vm.fetchEntries();

  final result = await showTimelineRangePickerSheet(
    context,
    initialRange: vm.selectedRange,
    emojiByDate: vm.emojiByDate,
  );

  if (result == null) return;

  if (result.cleared) {
    vm.clearSelectedRange();
    return;
  }

  if (result.range != null) {
    vm.setSelectedRange(result.range!);
  }
},
            onClearCalendar: vm.clearSelectedRange,
            hasDateFilter: vm.selectedRange != null,
            onProfileTap: () => context.push("/profile"),
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
              itemCount: list.length,
              separatorBuilder: (_, __) => const SizedBox(height: 0),
              itemBuilder: (context, index) {
                final entry = list[index];
                return _TimelineEntryItem(
                  entry: entry,
                  viewModel: vm,
                  onTap: () => context.push("/detail", extra: entry),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openDateRangePicker(
    BuildContext context,
    TimelineViewModel viewModel,
  ) async {
    final now = DateTime.now();

    final selected = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 1),
      initialDateRange: viewModel.selectedRange ??
          DateTimeRange(
            start: now.subtract(const Duration(days: 7)),
            end: now,
          ),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF2B7FFF),
              onPrimary: Colors.white,
              onSurface: Colors.black,
            ),
          ),
          child: child!,
        );
      },
    );

    if (selected != null) {
      viewModel.setSelectedRange(selected);
    }
  }
}

class _TimelineEntryItem extends StatefulWidget {
  final DiaryEntry entry;
  final TimelineViewModel viewModel;
  final VoidCallback onTap;

  const _TimelineEntryItem({
    required this.entry,
    required this.viewModel,
    required this.onTap,
  });

  @override
  State<_TimelineEntryItem> createState() => _TimelineEntryItemState();
}

class _TimelineEntryItemState extends State<_TimelineEntryItem> {
  @override
  void initState() {
    super.initState();
    widget.viewModel.fetchImagesIfNeeded(widget.entry);
  }

  @override
  void didUpdateWidget(covariant _TimelineEntryItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.entry.id != widget.entry.id) {
      widget.viewModel.fetchImagesIfNeeded(widget.entry);
    }
  }

  @override
  Widget build(BuildContext context) {
    final entry = widget.entry;
    final urls = widget.viewModel.imageUrlsForDiary(entry.id);
    final loading = widget.viewModel.isLoadingImagesForDiary(entry.id);

    return TimelineEntry(
      title: entry.title ?? '',
      content: (entry.finalBody ?? entry.generatedBody ?? entry.content).trim(),
      emoji: entry.emoji,
      date: entry.entryDate,
      imageUrls: urls,
      isLoadingImages: loading,
      isDraft: entry.status == 'raw_draft',
      onTap: widget.onTap,
    );
  }
}