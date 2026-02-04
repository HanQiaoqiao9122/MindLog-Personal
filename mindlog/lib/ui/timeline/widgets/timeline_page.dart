import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../data/repositories/diary_repository.dart';
import '../view_models/timeline_view_models.dart';
import 'timeline_header.dart';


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
  @override
Widget build(BuildContext context) {
  return SafeArea(
    child: Column(
      children: [
        const TimelineHeader(), 

        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
            itemCount: viewModel.entries.length,
            separatorBuilder: (context, index) =>
                const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final entry = viewModel.entries[index];
              return Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  entry.content,
                  style: const TextStyle(fontSize: 16),
                ),
              );
            },
          ),
        ),
      ],
    ),
  );
}

}
