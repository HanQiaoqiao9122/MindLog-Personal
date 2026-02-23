import 'package:flutter/material.dart';
import '../view_models/profile_view_model.dart';
import 'profile_section.dart';

class AIPreferenceSection extends StatelessWidget {
  final ProfileViewModel vm;
  const AIPreferenceSection({super.key, required this.vm});

  @override
  Widget build(BuildContext context) {
    return ProfileSection(
      title: 'AI Journal Preferences',
      //titleColor: const Color(0xFF3B82F6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Writing Tone', style: TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 14),
          _toneChips(),

          const SizedBox(height: 22),
          const Text('Writing Style', style: TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 14),
          _writingStyleTiles(),

          const SizedBox(height: 22),
          const Text('Focus Areas', style: TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 14),
          _focusChips(),

          const SizedBox(height: 22),
          const Text('Handle Unclear Details', style: TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 14),
          _unclearTiles(),
        ],
      ),
    );
  }

  // ===== Writing Tone Chips (Figma-style wide chips) =====
  Widget _toneChips() {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: WritingTone.values.map((tone) {
        final selected = vm.writingTone == tone;

        return ChoiceChip(
          label: SizedBox(
            width: 120,
            child: Center(
              child: Text(
                _toneLabel(tone),
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.1,
                  color: selected ? Colors.white : const Color(0xFF334155),
                ),
              ),
            ),
          ),
          selected: selected,
          onSelected: (_) => vm.setWritingTone(tone),
          selectedColor: const Color(0xFF2563EB),
          backgroundColor: const Color(0xFFF1F5F9),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
              color: selected ? Colors.transparent : const Color(0xFFE2E8F0),
              width: 1.2,
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        );
      }).toList(),
    );
  }

  String _toneLabel(WritingTone t) {
    switch (t) {
      case WritingTone.neutral:
        return 'Neutral';
      case WritingTone.empathetic:
        return 'Empathetic';
      case WritingTone.analytical:
        return 'Analytical';
      case WritingTone.enthusiastic:
        return 'Enthusiastic';
    }
  }

  // ===== Writing Style =====
  Widget _writingStyleTiles() {
    return Column(
      children: [
        _selectTile(
          title: 'BETTER SELF',
          subtitle: 'As if you wrote it at your best',
          selected: vm.writingStyle == WritingStyle.betterSelf,
          onTap: () => vm.setWritingStyle(WritingStyle.betterSelf),
        ),
        const SizedBox(height: 12),
        _selectTile(
          title: 'FIRST PERSON',
          subtitle: 'Direct and personal "I"',
          selected: vm.writingStyle == WritingStyle.firstPerson,
          onTap: () => vm.setWritingStyle(WritingStyle.firstPerson),
        ),
        const SizedBox(height: 12),
        _selectTile(
          title: 'OBSERVER',
          subtitle: 'Objective perspective',
          selected: vm.writingStyle == WritingStyle.observer,
          onTap: () => vm.setWritingStyle(WritingStyle.observer),
        ),
      ],
    );
  }

  // ===== Focus chips (multi-select) =====
  Widget _focusChips() {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: FocusArea.values.map((area) {
        final selected = vm.focusAreas.contains(area);
        return InkWell(
          onTap: () => vm.toggleFocusArea(area),
          borderRadius: BorderRadius.circular(999),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: selected ? const Color(0xFF2563EB) : const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              _focusLabel(area),
              style: TextStyle(
                color: selected ? Colors.white : const Color(0xFF64748B),
                fontWeight: FontWeight.w900,
                letterSpacing: 1.1,
                fontSize: 12,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  String _focusLabel(FocusArea a) {
    switch (a) {
      case FocusArea.events:
        return 'EVENTS';
      case FocusArea.emotions:
        return 'EMOTIONS';
      case FocusArea.growth:
        return 'GROWTH';
      case FocusArea.gratitude:
        return 'GRATITUDE';
      case FocusArea.tasks:
        return 'TASKS';
    }
  }

  // ===== Handle unclear details tiles =====
  Widget _unclearTiles() {
    return Column(
      children: [
        _selectTile(
          title: 'ASK ME',
          subtitle: 'AI asks for clarification',
          selected: vm.handleUnclearDetails == HandleUnclearDetails.askMe,
          onTap: () => vm.setHandleUnclearDetails(HandleUnclearDetails.askMe),
        ),
        const SizedBox(height: 12),
        _selectTile(
          title: 'MAKE INFERENCE',
          subtitle: 'AI fills in reasonable assumptions',
          selected: vm.handleUnclearDetails == HandleUnclearDetails.makeInference,
          onTap: () => vm.setHandleUnclearDetails(HandleUnclearDetails.makeInference),
        ),
        const SizedBox(height: 12),
        _selectTile(
          title: 'LEAVE BLANK',
          subtitle: 'Only use explicit information',
          selected: vm.handleUnclearDetails == HandleUnclearDetails.leaveBlank,
          onTap: () => vm.setHandleUnclearDetails(HandleUnclearDetails.leaveBlank),
        ),
      ],
    );
  }

  // ===== Reusable selectable tile =====
  Widget _selectTile({
    required String title,
    required String subtitle,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final bg = selected ? const Color(0xFFEFF6FF) : const Color(0xFFF8FAFC);
    final border = selected ? const Color(0xFF93C5FD) : Colors.transparent;

    return InkWell(
      onTap: onTap,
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