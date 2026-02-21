import 'package:flutter/material.dart';
import '../view_models/profile_view_model.dart';
import 'profile_section.dart';

class InsightsSettingsSection extends StatelessWidget {
  final ProfileViewModel vm;
  const InsightsSettingsSection({super.key, required this.vm});

  @override
  Widget build(BuildContext context) {
    return ProfileSection(
      title: 'Insights Settings',
      child: Column(
        children: [
          _insightTile(
            setting: InsightsSetting.summaryOnly,
            title: 'SUMMARY ONLY',
            subtitle: 'Just clear structured notes',
          ),
          const SizedBox(height: 12),
          _insightTile(
            setting: InsightsSetting.identifyPatterns,
            title: 'IDENTIFY PATTERNS',
            subtitle: 'AI highlights recurring themes',
          ),
          const SizedBox(height: 12),
          _insightTile(
            setting: InsightsSetting.growthGuidance,
            title: 'GROWTH GUIDANCE',
            subtitle: 'AI provides reflection questions',
          ),
        ],
      ),
    );
  }

  Widget _insightTile({
    required InsightsSetting setting,
    required String title,
    required String subtitle,
  }) {
    final selected = vm.insightsSetting == setting;

    final bg = selected ? const Color(0xFFEFF6FF) : const Color(0xFFF8FAFC);
    final border = selected ? const Color(0xFF93C5FD) : Colors.transparent;

    return InkWell(
      onTap: () => vm.setInsightsSetting(setting),
      borderRadius: BorderRadius.circular(18),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: border, width: 1.4),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: Color(0xFF94A3B8),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            if (selected)
              const Icon(Icons.check, color: Color(0xFF2563EB)),
          ],
        ),
      ),
    );
  }
}