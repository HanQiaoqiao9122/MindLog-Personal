import 'package:flutter/material.dart';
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
    viewModel = InsightsViewModel();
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
