import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../data/providers/diary_provider.dart';
import '../view_models/timeline_view_models.dart';

class TimelinePage extends StatefulWidget {
  const TimelinePage({super.key});

  @override
  State<TimelinePage> createState() => _TimelinePageState();
}

class _TimelinePageState extends State<TimelinePage> {
  late final TimelineViewModel viewModel;

  @override
  void initState() {
    super.initState();
    final diaryProvider = context.read<DiaryProvider>();
    viewModel = TimelineViewModel(diaryProvider);
    viewModel.addListener(_onViewModelChanged);

    // Fetch entries on start
    WidgetsBinding.instance.addPostFrameCallback((_) {
      diaryProvider.fetchEntries();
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
      child: ListView.separated(
        padding: const EdgeInsets.all(24),
        itemCount: viewModel.entries.length,
        separatorBuilder: (context, index) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final entry = viewModel.entries[index];
          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(entry.content, style: const TextStyle(fontSize: 16)),
          );
        },
      ),
    );
  }
}
