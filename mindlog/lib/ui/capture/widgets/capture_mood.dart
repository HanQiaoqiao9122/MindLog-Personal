import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../view_models/capture_view_model.dart';

class CaptureMood extends StatelessWidget {
  const CaptureMood({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CaptureViewModel>();

    final moods = const [
      ('HAPPY', '😊', 'happy'),
      ('GOOD', '🙂', 'good'),
      ('NEUTRAL', '😐', 'neutral'),
      ('SAD', '☹️', 'sad'),
      ('DISTRESSED', '😟', 'distressed'),
      ('ANGRY', '😡', 'angry'),
      ('TIRED', '😴', 'tired'),
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 92, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'How are you feeling?',
            style: TextStyle(
              fontSize: 34,
              fontWeight: FontWeight.w900,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            "Select a mood for today's entry.",
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 26),
          Expanded(
            child: GridView.count(
              crossAxisCount: 4,
              mainAxisSpacing: 18,
              crossAxisSpacing: 18,
              children: moods.map((m) {
                final label = m.$1;
                final emoji = m.$2;
                final value = m.$3;
                final selected = vm.mood == value;

                return _MoodTile(
                  emoji: emoji,
                  label: label,
                  selected: selected,
                  onTap: () => vm.setMood(value),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _MoodTile extends StatelessWidget {
  final String emoji;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _MoodTile({
    required this.emoji,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          decoration: BoxDecoration(
            color: selected ? const Color(0xFF155DFC).withOpacity(0.10) : null,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected
                  ? const Color(0xFF155DFC)
                  : const Color(0xFFE2E8F0),
              width: 1.2,
            ),
          ),
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(emoji, style: const TextStyle(fontSize: 30)),
              const SizedBox(height: 8),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.0,
                  color: selected
                      ? const Color(0xFF155DFC)
                      : const Color(0xFF94A3B8),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}