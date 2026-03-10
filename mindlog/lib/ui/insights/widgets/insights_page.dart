import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../view_models/insights_view_model.dart';
import 'insights_header.dart';
import 'insights_monthly.dart';
import 'insights_weekly_highlight.dart';
import 'insights_weekly_insights.dart';
import 'insights_weekly_suggestions.dart';
import 'insights_weekly_emotion.dart';

class InsightsPage extends StatelessWidget {
  const InsightsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => InsightsViewModel(),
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
              const InsightsHeader(),
              const SizedBox(height: 28),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: vm.isWeekly
                    ? const _WeeklyContent(key: ValueKey('weekly'))
                    : const _MonthlyContent(key: ValueKey('monthly')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WeeklyContent extends StatelessWidget {
  const _WeeklyContent({super.key});

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InsightsWeeklyEmotion(),
        SizedBox(height: 26),
        InsightsWeeklyHighlight(),
        SizedBox(height: 26),
        InsightsWeeklyInsights(),
        SizedBox(height: 8),
        InsightsWeeklySuggestions(),
      ],
    );
  }
}

class _MonthlyContent extends StatelessWidget {
  const _MonthlyContent({super.key});

  @override
  Widget build(BuildContext context) {
    return const InsightsMonthly();
  }
}