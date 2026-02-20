import 'package:flutter/material.dart';
import '../view_models/profile_view_model.dart';

class AIPreferencesSection extends StatelessWidget {
  final ProfileViewModel vm;
  const AIPreferencesSection({super.key, required this.vm});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle("AI JOURNAL PREFERENCES"),
        const SizedBox(height: 12),

        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text("Writing Tone",
                  style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 12),

              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: WritingTone.values.map((tone) {
                  final selected = vm.writingTone == tone;
                  return ChoiceChip(
                    label: Text(tone.name.toUpperCase()),
                    selected: selected,
                    onSelected: (_) => vm.setWritingTone(tone),
                    selectedColor: const Color(0xFF2563EB),
                  );
                }).toList(),
              ),
            ],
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
        color: Color(0xFF3B82F6),
      ),
    );
  }

  Widget _card({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04), 
                blurRadius: 12, 
                offset: const Offset(0, 4), 
              ),
              ],
        borderRadius: BorderRadius.circular(24),
      ),
      child: child,
    );
  }
}