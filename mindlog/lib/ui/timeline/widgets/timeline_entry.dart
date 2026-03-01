import 'package:flutter/material.dart';
import '../../core/models/mood.dart';

class TimelineEntry extends StatelessWidget {
  final String content;
  final String title;
  final String emoji;
  final DateTime createdAt;
  final VoidCallback? onTap;

  const TimelineEntry({
    super.key,
    required this.title,
    required this.content,
    required this.emoji,
    required this.createdAt,
    this.onTap, 
  });

  @override
  Widget build(BuildContext context) {
    final day = createdAt.day;
    final month = _monthString(createdAt.month);
    final time = TimeOfDay.fromDateTime(createdAt).format(context);
    final mood = MoodX.fromKey(emoji).emoji;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ===== Timeline indicator =====
          SizedBox(
            width: 24,
            child: Column(
              children: [
                const SizedBox(height: 30),
                Container(
                  width: 10,
                  height: 10,
                  decoration: const BoxDecoration(
                    color: Color(0xFF2B7FFF),
                    shape: BoxShape.circle,
                  ),
                ),
                Expanded(
                  child: Container(
                    width: 2,
                    margin: const EdgeInsets.only(top: 4, bottom: 4),
                    color: const Color(0xFFF1F5F9),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 12),

          // ===== Right card =====
          Expanded(
            child: InkWell(
              onTap: onTap, 
              borderRadius: BorderRadius.circular(20),
              child: Container(
                margin: const EdgeInsets.all(16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFE5E7EB)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.04),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    /// header
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _dateBadge(day, month),
                        const SizedBox(width: 12),

                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                time,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey,
                                ),
                              ),
                            ],
                          ),
                        ),

                        Container(
                          margin: const EdgeInsets.all(1),
                          width: 36,
                          height: 36,
                          alignment: Alignment.center,
                          decoration: const BoxDecoration(
                            color: Color(0xFFFAFCFE),
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            mood,
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 20),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),

                    Text(
                      content,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 14),
                    ),

                    const SizedBox(height: 12),

                    Row(
                      children: List.generate(3, (index) {
                        return Container(
                          margin: const EdgeInsets.only(right: 8),
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            image: const DecorationImage(
                              image: AssetImage(
                                'assets/images/login/loginimg.png',
                              ),
                              fit: BoxFit.cover,
                            ),
                          ),
                        );
                      }),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _dateBadge(int day, String month) {
    return Container(
      width: 56,
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: Colors.blue.shade50,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Text(
            day.toString(),
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.blue,
            ),
          ),
          Text(
            month,
            style: const TextStyle(
              fontSize: 12,
              color: Colors.blue,
            ),
          ),
        ],
      ),
    );
  }

  String _monthString(int month) {
    const months = [
      'JAN','FEB','MAR','APR','MAY','JUN',
      'JUL','AUG','SEP','OCT','NOV','DEC'
    ];
    return months[month - 1];
  }
}