import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../data/repositories/diary_repository.dart';
import '../view_models/timeline_view_models.dart';

import 'timeline_header.dart';
import 'timeline_entry.dart';





class TimelinePage extends StatefulWidget {
  const TimelinePage({
    super.key,
    });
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

    // Fetch entries on start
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
            onCalendarTap: _openDatePicker,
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
                  emoji:entry.emoji ?? '',
                  createdAt: entry.createdAt,
                //isLast: index == viewModel.entries.length - 1,
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openDatePicker() async {
  final now = DateTime.now();

  final selected = await showDatePicker(
    context: context,
    initialDate: now,
    firstDate: DateTime(now.year - 5),
    lastDate: DateTime(now.year + 1),
  );

  if (selected != null) {
    viewModel.setSelectedDate(selected);
  }
}


  
}



