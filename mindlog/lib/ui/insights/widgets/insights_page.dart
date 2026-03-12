import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../data/repositories/diary_repository.dart';
import '../../../data/repositories/insights_repository.dart';
import '../view_models/insights_view_model.dart';
import 'insights_header.dart';
import 'insights_monthly.dart';
import 'insights_weekly_emotion.dart';
import 'insights_weekly_highlight.dart';
import 'insights_weekly_insights.dart';
import 'insights_weekly_suggestions.dart';

class InsightsPage extends StatelessWidget {
  const InsightsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) {
      final vm = InsightsViewModel(
        diaryRepository: context.read<IDiaryRepository>(),
        insightsRepository: context.read<InsightsRepository>()
      );
      WidgetsBinding.instance.addPostFrameCallback((_) {
      vm.init();
    });
  return vm;
},
      child: const _InsightsPageBody(),
    );
  }
}

class _InsightsPageBody extends StatelessWidget {
  const _InsightsPageBody();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<InsightsViewModel>();

    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 120),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InsightsHeader(viewModel: vm),
              const SizedBox(height: 28),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: vm.isWeekly
                    ? _WeeklyContent(
                        key: const ValueKey('weekly'),
                        viewModel: vm,
                      )
                    : _MonthlyContent(
                        key: const ValueKey('monthly'),
                        viewModel: vm,
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WeeklyContent extends StatelessWidget {
  final InsightsViewModel viewModel;

  const _WeeklyContent({
    super.key,
    required this.viewModel,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InsightsWeeklyEmotion(viewModel: viewModel),
        const SizedBox(height: 26),
        InsightsWeeklyHighlight(viewModel: viewModel),
        const SizedBox(height: 26),
        InsightsWeeklyInsights(viewModel: viewModel),
        const SizedBox(height: 8),
        InsightsWeeklySuggestions(viewModel: viewModel),
      ],
    );
  }
}

class _MonthlyContent extends StatelessWidget {
  final InsightsViewModel viewModel;

  const _MonthlyContent({
    super.key,
    required this.viewModel,
  });

  @override
  Widget build(BuildContext context) {
    return InsightsMonthly(viewModel: viewModel);
  }
}