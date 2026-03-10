import 'package:flutter/material.dart';
import 'package:mindlog/data/model/user_preferences.dart';
import '../view_models/profile_view_model.dart';
import 'profile_section.dart';

class AIPreferenceSection extends StatelessWidget {
  final ProfileViewModel vm;
  const AIPreferenceSection({super.key, required this.vm});

  @override
  Widget build(BuildContext context) {
    final disabled = !vm.hasLoadedPreferences || vm.isLoadingPreferences;

    return ProfileSection(
      title: 'AI Journal Preferences',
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

              // 1) AI tone
              const Text(
                'Choose your AI tone',
                style: TextStyle(fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 6),
              const Text(
                'How should your journal entries feel?',
                style: TextStyle(
                  color: Color(0xFF94A3B8),
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 14),
              _toneChips(),

              const SizedBox(height: 22),

              // 2) Writing style
              const Text(
                'Choose writing style',
                style: TextStyle(fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 6),
              const Text(
                'How should your journal sound?',
                style: TextStyle(
                  color: Color(0xFF94A3B8),
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 14),
              _writingStyleTiles(),

              const SizedBox(height: 22),

              // 3) Handle unclear details
              const Text(
                'Handle unclear details',
                style: TextStyle(fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 6),
              const Text(
                'How should AI fill in missing information?',
                style: TextStyle(
                  color: Color(0xFF94A3B8),
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 14),
              _unclearTiles(),

              const SizedBox(height: 22),

              // 4) Emphasize areas
              const Text(
                'What to emphasize?',
                style: TextStyle(fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 6),
              const Text(
                'Select multiple focus areas for your journal.',
                style: TextStyle(
                  color: Color(0xFF94A3B8),
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 14),
              _focusChips(),
            ],
          ),
        ),
      ),
    );
  }

  // ===== 1) AI tone chips =====
  Widget _toneChips() {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: AiTone.values.map((tone) {
        final selected = vm.aiTone == tone;

        return ChoiceChip(
          label: SizedBox(
            width: 120,
            child: Center(
              child: Text(
                _toneLabel(tone),
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                  color: selected ? Colors.white : const Color(0xFF334155),
                ),
              ),
            ),
          ),
          selected: selected,
          onSelected: (v) {
            if (v) vm.setAiTone(tone);
          },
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

  String _toneLabel(AiTone t) {
    switch (t) {
      case AiTone.neutral:
        return 'Neutral';
      case AiTone.empathetic:
        return 'Empathetic';
      case AiTone.analytical:
        return 'Analytical';
      case AiTone.enthusiastic:
        return 'Enthusiastic';
    }
  }

  // ===== 2) Writing style tiles =====
  Widget _writingStyleTiles() {
    return Column(
      children: [
        _selectTile(
          title: 'Like myself',
          subtitle: 'Simple and genuine',
          selected: vm.writingStyle == WritingStyle.likeMyself,
          onTap: () => vm.setWritingStyle(WritingStyle.likeMyself),
        ),
        const SizedBox(height: 12),
        _selectTile(
          title: 'Like a better me',
          subtitle: 'Smoother and more complete',
          selected: vm.writingStyle == WritingStyle.likeBetterMe,
          onTap: () => vm.setWritingStyle(WritingStyle.likeBetterMe),
        ),
        const SizedBox(height: 12),
        _selectTile(
          title: 'Like a skilled writer',
          subtitle: 'Vivid and expressive',
          selected: vm.writingStyle == WritingStyle.likeSkilledWriter,
          onTap: () => vm.setWritingStyle(WritingStyle.likeSkilledWriter),
        ),
        const SizedBox(height: 12),
        _selectTile(
          title: 'Like a recorder',
          subtitle: 'Objective and clear',
          selected: vm.writingStyle == WritingStyle.likeRecorder,
          onTap: () => vm.setWritingStyle(WritingStyle.likeRecorder),
        ),
      ],
    );
  }

  // ===== 3) Handle unclear details tiles =====
  Widget _unclearTiles() {
    return Column(
      children: [
        _selectTile(
          title: 'Use only what I say',
          subtitle: 'No added details',
          selected: vm.handleUnclear == HandleUnclear.useOnlyWhatISay,
          onTap: () => vm.setHandleUnclear(HandleUnclear.useOnlyWhatISay),
        ),
        const SizedBox(height: 12),
        _selectTile(
          title: 'Lightly fill gaps',
          subtitle: 'Stay realistic',
          selected: vm.handleUnclear == HandleUnclear.lightlyFillGaps,
          onTap: () => vm.setHandleUnclear(HandleUnclear.lightlyFillGaps),
        ),
        const SizedBox(height: 12),
        _selectTile(
          title: 'Polish like a diary',
          subtitle: 'Allow imagination',
          selected: vm.handleUnclear == HandleUnclear.polishLikeDiary,
          onTap: () => vm.setHandleUnclear(HandleUnclear.polishLikeDiary),
        ),
      ],
    );
  }

  // ===== 4) Focus areas chips =====
  Widget _focusChips() {
    const allowed = <FocusArea>[
      FocusArea.events,
      FocusArea.emotions,
      FocusArea.gratitude,
      FocusArea.tasks,
    ];

    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: allowed.map((area) {
        final selected = vm.focusAreas.contains(area);

        return InkWell(
          onTap: () => vm.toggleFocusArea(area),
          borderRadius: BorderRadius.circular(999),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: selected ? const Color(0xFF2563EB) : const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: selected ? Colors.transparent : const Color(0xFFE2E8F0),
                width: 1.1,
              ),
            ),
            child: Text(
              _focusLabel(area),
              style: TextStyle(
                color: selected ? Colors.white : const Color(0xFF475569),
                fontWeight: FontWeight.w900,
                letterSpacing: 0.3,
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
        return 'What happened (Events)';
      case FocusArea.emotions:
        return 'How I felt (Emotions)';
      case FocusArea.gratitude:
        return 'Why I felt this way (Gratitude)';
      case FocusArea.tasks:
        return 'What I want to do (Task)';
    }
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