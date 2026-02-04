import 'package:flutter/material.dart';

class TimelineEntry extends StatelessWidget {
  final String content;
  final bool isLast;

  const TimelineEntry({
    super.key,
    required this.content,
    required this.isLast,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ===== Timeline indicator =====
        SizedBox(
          width: 24,
          child: Column(
            children: [
              // Dot
              Container(
                width: 10,
                height: 10,
                decoration: const BoxDecoration(
                  color: Color(0xFF3B82F6),
                  shape: BoxShape.circle,
                ),
              ),

              // Line (fixed height, NOT Expanded)
              if (!isLast)
                Container(
                  width: 2,
                  height: 80, // ✅ 关键：固定高度
                  margin: const EdgeInsets.only(top: 4),
                  color: const Color(0xFFE5E7EB),
                ),
            ],
          ),
        ),

        const SizedBox(width: 12),

        // ===== Right card =====
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              content,
              style: const TextStyle(fontSize: 16),
            ),
          ),
        ),
      ],
    );
  }
}
