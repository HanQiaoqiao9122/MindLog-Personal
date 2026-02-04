import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/diary_repository.dart';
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
    final diaryRepository = context.read<IDiaryRepository>();
    viewModel = InsightsViewModel(repository: diaryRepository);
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
    return Scaffold(
      appBar: AppBar(
        title: const Text('Insights'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              final authRepo = context.read<IAuthRepository>();
              await authRepo.signOut();

              if (!mounted) return;
              context.go('/login');
            },
          ),
        ],
      ),
      body: Center(
        child: Text(
          'Total Entries: ${viewModel.totalEntries}',
          style: const TextStyle(fontSize: 24),
        ),
      ),
    );
  }
}
