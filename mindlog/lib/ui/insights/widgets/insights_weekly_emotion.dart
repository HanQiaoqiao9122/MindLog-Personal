import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../view_models/insights_view_model.dart';

class InsightsWeeklyEmotion extends StatelessWidget {
  const InsightsWeeklyEmotion({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<InsightsViewModel>();
    final points = vm.weeklyEmotionPoints;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                vm.weeklyTrendTitle,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.5,
                  color: Color(0xFF95A5C2),
                ),
              ),
            ),
            Text(
              vm.weeklyTrendSummary,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: Color(0xFF2563FF),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
          decoration: BoxDecoration(
            color: const Color(0xFFF9FBFE),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: const Color(0xFFE8EEF6)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.03),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            children: [
              SizedBox(
                height: 210,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _WeeklyChartPainter(),
                      ),
                    ),
                    ...List.generate(points.length, (index) {
                      final point = points[index];
                      final left = 8 + index * 56.0;
                      final top = (1 - point.level) * 120 + 12;

                      return Positioned(
                        left: left,
                        top: top,
                        child: Text(
                          point.emoji,
                          style: const TextStyle(fontSize: 38),
                        ),
                      );
                    }),
                    Positioned(
                      left: 4,
                      right: 4,
                      bottom: 0,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: points
                            .map(
                              (e) => Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    e.dayLabel,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF90A0BB),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    e.dateLabel,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF21375B),
                                    ),
                                  ),
                                ],
                              ),
                            )
                            .toList(),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: const Color(0xFFDCE8FF),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: const Icon(
                      Icons.favorite_border_rounded,
                      color: Color(0xFF2563FF),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          vm.overallMoodTitle,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0D1B3D),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          vm.overallMoodDescription,
                          style: const TextStyle(
                            fontSize: 14,
                            height: 1.65,
                            color: Color(0xFF3B5278),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _WeeklyChartPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = const Color(0xFFDDE6F2)
      ..strokeWidth = 1;

    final linePaint = Paint()
      ..color = const Color(0xFFA8C7FF)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;

    const leftPadding = 14.0;
    const topPadding = 12.0;
    final chartHeight = size.height - 52;
    final chartWidth = size.width - leftPadding * 2;

    for (int i = 0; i < 4; i++) {
      final y = topPadding + chartHeight * (i / 3);
      canvas.drawLine(
        Offset(leftPadding, y),
        Offset(leftPadding + chartWidth, y),
        gridPaint,
      );
    }

    final path = Path();
    final points = [
      Offset(leftPadding + chartWidth * 0.00, topPadding + chartHeight * 0.28),
      Offset(leftPadding + chartWidth * 0.08, topPadding + chartHeight * 0.05),
      Offset(leftPadding + chartWidth * 0.18, topPadding + chartHeight * 0.05),
      Offset(leftPadding + chartWidth * 0.26, topPadding + chartHeight * 0.28),
      Offset(leftPadding + chartWidth * 0.44, topPadding + chartHeight * 0.28),
    ];

    path.moveTo(points.first.dx, points.first.dy);
    for (final p in points.skip(1)) {
      path.lineTo(p.dx, p.dy);
    }

    canvas.drawPath(path, linePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}