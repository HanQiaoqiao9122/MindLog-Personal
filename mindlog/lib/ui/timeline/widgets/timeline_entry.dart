import 'package:flutter/material.dart';

class TimelineEntry extends StatelessWidget {
  final String content;
  final String title;
  //final bool isLast;
  final DateTime createdAt;

  const TimelineEntry({
    super.key,
    required this.title,
    required this.content,
    required this.createdAt,
    //required this.isLast,
  });

  @override
  Widget build(BuildContext context) {
    final day = createdAt.day;
    final month = _monthString(createdAt.month);
    final time = TimeOfDay.fromDateTime(createdAt).format(context);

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

              // Line
              Container(
                width: 2,
                height: 120,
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
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                /// header：date + title + emoji
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _dateBadge(day, month),
                    const SizedBox(width: 12),

                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // title
                          Text(
                            title,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            time,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // emoji
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: Colors.orange.shade50,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.emoji_emotions_outlined),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                /// content
                Text(
                  content,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 14),
                ),

                const SizedBox(height: 12),

                /// picture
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
      ],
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
      'JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN',
      'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC'
    ];
    return months[month - 1];
  }
}
