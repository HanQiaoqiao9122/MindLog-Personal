import 'package:flutter/material.dart';
import 'package:mindlog/data/model/user_preferences.dart';
import '../view_models/profile_view_model.dart';
import 'profile_section.dart';

class InsightsSettingsSection extends StatelessWidget {
  final ProfileViewModel vm;
  const InsightsSettingsSection({super.key, required this.vm});

  @override
  Widget build(BuildContext context) {
    final disabled = !vm.hasLoadedPreferences || vm.isLoadingPreferences;

    return ProfileSection(
      title: 'AI insight depth',
      child: AbsorbPointer(
        absorbing: disabled,
        child: Opacity(
          opacity: disabled ? 0.6 : 1,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (disabled) ...[
                const LinearProgressIndicator(minHeight: 2),
                const SizedBox(height: 14),
              ],
              const Text(
                'How much analysis would you like over time?',
                style: TextStyle(
                  color: Color(0xFF94A3B8),
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 14),

              _insightTile(
                depth: InsightDepth.summaryOnly,
                title: 'Summary only',
                subtitle: 'Just emotion tags',
              ),
              const SizedBox(height: 12),

              _insightTile(
                depth: InsightDepth.plusPatterns,
                title: 'Plus patterns',
                subtitle: 'See causes and trends',
              ),
              const SizedBox(height: 12),

              _insightTile(
                depth: InsightDepth.plusSuggestions,
                title: 'Plus suggestions',
                subtitle: 'Get action ideas',
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _insightTile({
    required InsightDepth depth,
    required String title,
    required String subtitle,
  }) {
    final selected = vm.insightDepth == depth;

    final bg = selected ? const Color(0xFFEFF6FF) : const Color(0xFFF8FAFC);
    final border = selected ? const Color(0xFF93C5FD) : Colors.transparent;

    return InkWell(
      onTap: () => vm.setInsightDepth(depth),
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
                      letterSpacing: 0.2,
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
            if (selected) const Icon(Icons.check, color: Color(0xFF2563EB)),
          ],
        ),
      ),
    );
  }
}