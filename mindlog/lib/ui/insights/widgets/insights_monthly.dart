import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../view_models/insights_view_model.dart';

class InsightsMonthly extends StatelessWidget {
  final InsightsViewModel viewModel;

  const InsightsMonthly({
    super.key,
    required this.viewModel,
  });

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<InsightsViewModel>();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          vm.monthlyTitle,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.5,
            color: Color(0xFF95A5C2),
          ),
        ),
        const SizedBox(height: 14),
        Text(
          vm.monthlyDescription,
          style: const TextStyle(
            fontSize: 14,
            height: 1.7,
            color: Color(0xFF3D5479),
          ),
        ),
        const SizedBox(height: 18),
        Stack(
          children: [
            Positioned(
              left: 28,
              top: 24,
              bottom: 24,
              child: Container(
                width: 2,
                color: const Color(0xFFE2EAF5),
              ),
            ),
            Column(
              children: vm.monthlyItems
                  .map(
                    (item) => Padding(
                      padding: const EdgeInsets.only(bottom: 22),
                      child: _MonthlyCard(item: item),
                    ),
                  )
                  .toList(),
            ),
          ],
        ),
      ],
    );
  }
}

class _MonthlyCard extends StatelessWidget {
  final MonthlyInsightItem item;

  const _MonthlyCard({required this.item});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 54,
          height: 54,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: item.emoji == '😊'
                ? const Color(0xFFDDF6D7)
                : const Color(0xFFE8F0FF),
            shape: BoxShape.circle,
          ),
          child: Text(
            item.emoji,
            style: const TextStyle(fontSize: 28),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(26),
              border: Border.all(color: const Color(0xFFE7EDF6)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.monthTitle,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0D1B3D),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          const Icon(
                            Icons.menu_book_outlined,
                            size: 18,
                            color: Color(0xFF6C7E99),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '${item.entryCount} ${item.entryCount == 1 ? 'entry' : 'entries'}',
                            style: const TextStyle(
                              fontSize: 14,
                              color: Color(0xFF3B5278),
                            ),
                          ),
                          const SizedBox(width: 18),
                          const Icon(
                            Icons.trending_up_rounded,
                            size: 18,
                            color: Color(0xFF6C7E99),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '${item.sentimentPercent}% sentiment',
                            style: const TextStyle(
                              fontSize: 14,
                              color: Color(0xFF3B5278),
                            ),
                          ),
                        ],
                      ),
                      if (item.isLatest) ...[
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE8F0FF),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Text(
                            'Latest Month',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF2563FF),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 28,
                  color: Color(0xFFA1B0C8),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}