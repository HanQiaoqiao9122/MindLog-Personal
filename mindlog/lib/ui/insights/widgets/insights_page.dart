import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/diary_repository.dart';
import '../view_models/insights_view_model.dart';

class InsightsPage extends StatelessWidget {
  const InsightsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => InsightsViewModel(
        repository: context.read<IDiaryRepository>(),
      ),
      child: const _InsightsBody(),
    );
  }
}

class _InsightsBody extends StatelessWidget {
  const _InsightsBody();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<InsightsViewModel>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Insights'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              final authRepo = context.read<IAuthRepository>();
              await authRepo.signOut();
              context.go('/login');
            },
          ),
        ],
      ),
      body: Center(
        child: Text(
          'Total Entries: ${vm.totalEntries}',
          style: const TextStyle(fontSize: 24),
        ),
      ),
    );
  }
}