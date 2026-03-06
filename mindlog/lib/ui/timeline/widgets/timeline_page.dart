import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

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
    final viewModel = context.watch<TimelineViewModel>();

    return SafeArea(
      child: Column(
        children: [
          TimelineHeader(
            isSearching: _isSearching,
            onSearchTap: () => setState(() => _isSearching = true),
            onCancelSearch: () {
              setState(() => _isSearching = false);
              viewModel.clearSearch();
            },
            onSearchChanged: viewModel.updateSearchQuery,
            onCalendarTap: () => _openDateRangePicker(context, viewModel),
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
                  content: entry.finalBody ?? '',
                  emoji: entry.emoji,
                  date: entry.entryDate,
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
    );

    if (selected != null) {
      viewModel.setSelectedRange(selected);
    }
  }
}