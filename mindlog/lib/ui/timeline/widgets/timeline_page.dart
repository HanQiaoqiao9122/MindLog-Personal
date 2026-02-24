import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../data/repositories/diary_repository.dart';
import '../view_models/timeline_view_models.dart';

import 'timeline_header.dart';
import 'timeline_entry.dart';

class TimelinePage extends StatefulWidget {
  const TimelinePage({super.key});

  @override
  State<TimelinePage> createState() => _TimelinePageState();
}

class _TimelinePageState extends State<TimelinePage> {
  late final TimelineViewModel viewModel;
  bool _isSearching = false;

  @override
  void initState() {
    super.initState();
    final diaryRepository = context.read<IDiaryRepository>();
    viewModel = TimelineViewModel(repository: diaryRepository);
    viewModel.addListener(_onViewModelChanged);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      viewModel.fetchEntries();
    });
  }

  void _onViewModelChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    viewModel.removeListener(_onViewModelChanged);
    viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          TimelineHeader(
            isSearching: _isSearching,
            onSearchTap: () {
              setState(() => _isSearching = true);
            },
            onCancelSearch: () {
              setState(() => _isSearching = false);
              viewModel.clearSearch();
            },
            onSearchChanged: viewModel.updateSearchQuery,
            onCalendarTap: _openDateRangePicker,
            onClearCalendar: viewModel.clearSelectedRange,
            hasDateFilter: viewModel.selectedRange != null,
            onProfileTap: () => context.push("/profile"),
          ),

          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
              itemCount: viewModel.entries.length,
              separatorBuilder: (_, __) => const SizedBox(height: 0),
              itemBuilder: (context, index) {
                final entry = viewModel.entries[index];

                return TimelineEntry(
                  title: entry.title ?? '',
                  content: entry.content,
                  emoji: entry.emoji,
                  createdAt: entry.createdAt,

                  /// ✅ 跳转方式和 profile 一样：context.push
                  onTap: () => context.push(
                    "/detail",
                    extra: entry,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openDateRangePicker() async {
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
              primary: Color(0xFF2B7FFF),      // 选中日期 & 顶部条颜色
              onPrimary: Colors.white,         // 顶部文字颜色
              onSurface: Colors.black,       // 普通文字颜色
            ),
            //dialogBackgroundColor: Colors.white,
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