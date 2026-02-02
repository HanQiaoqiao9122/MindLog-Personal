import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../data/providers/diary_provider.dart';
import '../view_models/insights_view_model.dart';

class InsightsPage extends StatefulWidget {
  const InsightsPage({super.key});

  @override
  State<InsightsPage> createState() => _InsightsPageState();
}

class _InsightsPageState extends State<InsightsPage> {
  late final InsightsViewModel viewModel;

  @override
  void initState() {
    super.initState();
    final diaryProvider = context.read<DiaryProvider>();
    viewModel = InsightsViewModel(diaryProvider);
    viewModel.addListener(_onViewModelChanged);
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
    return Center(
      child: Text(
        'Total Entries: ${viewModel.totalEntries}',
        style: const TextStyle(fontSize: 24),
      ),
    );
  }
}
