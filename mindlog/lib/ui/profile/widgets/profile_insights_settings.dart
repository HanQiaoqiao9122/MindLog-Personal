import 'package:flutter/material.dart';
import '../view_models/profile_view_model.dart';

class InsightsSection extends StatelessWidget {
  final ProfileViewModel vm;
  const InsightsSection({super.key, required this.vm});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle("INSIGHTS SETTINGS"),
        const SizedBox(height: 12),

        _card(
          child: Column(
            children: InsightsSetting.values.map((setting) {
              final selected = vm.insightsSetting == setting;
              return ListTile(
                title: Text(setting.name.toUpperCase()),
                trailing:
                    selected ? const Icon(Icons.check) : null,
                onTap: () => vm.setInsightsSetting(setting),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _sectionTitle(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontWeight: FontWeight.w800,
        letterSpacing: 1.2,
        color: Color(0xFF64748B),
      ),
    );
  }

  Widget _card({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04), 
                blurRadius: 12, 
                offset: const Offset(0, 4), 
              ),
              ],
      ),
      child: child,
    );
  }
}