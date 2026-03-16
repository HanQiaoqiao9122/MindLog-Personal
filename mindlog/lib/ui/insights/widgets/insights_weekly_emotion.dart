import 'package:flutter/material.dart';

import '../view_models/insights_view_model.dart';

class InsightsWeeklyEmotion extends StatelessWidget {
  final InsightsViewModel viewModel;

  const InsightsWeeklyEmotion({
    super.key,
    required this.viewModel,
  });

  @override
  Widget build(BuildContext context) {
    final vm = viewModel;
    final points = vm.weeklyEmotionPoints;
    debugPrint('weeklyEmotionPoints = ${points.length}');
for (final p in points) {
  debugPrint('${p.date} ${p.emoji} ${p.level}');
}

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
                width: double.infinity,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    const chartTop = 12.0;
                    const chartBottomReserved = 52.0;
                    const leftPadding = 14.0;
                    const rightPadding = 14.0;
                    const emojiBoxSize = 25.0;

                    final width = constraints.maxWidth;
                    final chartHeight = 210 - chartBottomReserved - chartTop;
                    final usableWidth = width - leftPadding - rightPadding;

                    double xForIndex(int index) {
                      if (points.length <= 1) return leftPadding;
                      return (usableWidth / (points.length - 1)) * index;
                    }

                    double yForLevel(double level) {
                      return chartTop + (1 - level) * (chartHeight - 8) + 18;
                    }

                    return Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Positioned.fill(
                          child: CustomPaint(
                            painter: _WeeklyChartPainter(points: points),
                          ),
                        ),

                        // emoji 点位
                        ...List.generate(points.length, (index) {
                          //print("====================index ${points.length}======================");
                          final point = points[index];
                          if (!point.hasData) {
                            return const SizedBox.shrink();
                          }

                          final x = xForIndex(index);
                          final y = yForLevel(point.level!);

                          return Positioned(
                            left: x - (emojiBoxSize / 2)+14,
                            top: y - (emojiBoxSize / 2),
                            child: SizedBox(
                              width: emojiBoxSize,
                              height: emojiBoxSize,
                              child: Center(
                                child: Text(
                                  point.emoji!,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 25,
                                    height: 1,
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),

                        // 底部星期 + 日期
                        ...List.generate(points.length, (index) {
                          final point = points[index];
                          final x = xForIndex(index);
                          //print("================x is {$x}=====================");
                          return Positioned(
                            left: x,
                            bottom: 0,
                            child: SizedBox(
                              width: 36,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    point.dayLabel,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF90A0BB),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    point.dateLabel,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF21375B),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                      ],
                    );
                  },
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
  final List<WeeklyEmotionPoint> points;

  const _WeeklyChartPainter({
    required this.points,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = const Color(0xFFDDE6F2)
      ..strokeWidth = 1;

    final linePaint = Paint()
      ..color = const Color(0xFFA8C7FF)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final baselinePaint = Paint()
      ..color = const Color(0xFFA8C7FF)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    const leftPadding = 14.0;
    const rightPadding = 14.0;
    const topPadding = 12.0;
    const bottomReserved = 52.0;

    final chartHeight = size.height - bottomReserved - topPadding;
    final chartWidth = size.width-leftPadding-rightPadding;
    print("==========================chartWidth:{$chartWidth}==============================");
    // 4 条横向网格线
    for (int i = 0; i < 4; i++) {
      final y = topPadding + chartHeight * (i / 3);
      canvas.drawLine(
        Offset(leftPadding, y),
        Offset(chartWidth+leftPadding, y),
        gridPaint,
      );
    }

    final validIndexes = <int>[];
    for (int i = 0; i < points.length; i++) {
      if (points[i].hasData) {
        validIndexes.add(i);
      }
    }

    double xForIndex(int index) {
      if (points.length <= 1) return leftPadding;
      return leftPadding + (chartWidth-rightPadding / (points.length - 1)) * index;
    }

    double yForLevel(double level) {
      return topPadding + (1 - level) * (chartHeight - 8) + 18;
    }

    // 如果一个 emoji 都没有：在最底下画一条横线
    if (validIndexes.isEmpty) {
      final baselineY = topPadding + chartHeight;
      canvas.drawLine(
        Offset(leftPadding, baselineY),
        Offset(leftPadding + chartWidth, baselineY),
        baselinePaint,
      );
      return;
    }

    // // 如果只有一个点：不连折线，让 emoji 自己显示即可
    // if (validIndexes.length == 1) {
    //   return;
    // }

    // // 有多个点：跳过空值，直接连接存在的 emoji
    // final path = Path();

    // final firstIndex = validIndexes.first;
    // path.moveTo(
    //   xForIndex(firstIndex),
    //   yForLevel(points[firstIndex].level!),
    // );

    // for (final index in validIndexes.skip(1)) {
    //   path.lineTo(
    //     xForIndex(index),
    //     yForLevel(points[index].level!),
    //   );
    // }

    // canvas.drawPath(path, linePaint);
  }

  @override
  bool shouldRepaint(covariant _WeeklyChartPainter oldDelegate) {
    return oldDelegate.points != points;
  }
}