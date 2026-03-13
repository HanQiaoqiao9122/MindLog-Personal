import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';

import '../view_models/capture_view_model.dart';
import 'capture_tags.dart';

class CaptureReflection extends StatefulWidget {
  const CaptureReflection({super.key});

  @override
  State<CaptureReflection> createState() => _CaptureReflectionState();
}

class _CaptureReflectionState extends State<CaptureReflection> {
  bool _didInit = false;
  bool _isShowingDatePicker = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didInit) return;
    _didInit = true;

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final vm = context.read<CaptureViewModel>();

      final shouldOpenPicker = await vm.prepareInitialReflectionDate();

      if (!mounted) return;
      if (!shouldOpenPicker) return;
      if (_isShowingDatePicker) return;

      _isShowingDatePicker = true;

      final picked = await _showDatePickerSheet(
        context,
        initialDate: vm.selectedDate,
        disabledDays: vm.existingEntryDays,
      );

      _isShowingDatePicker = false;

      if (!mounted) return;
      if (picked != null) {
        vm.setDate(picked);
      }
    });
  }

  double _adaptiveTopGap(BuildContext context) {
    final media = MediaQuery.of(context);
    final h = media.size.height;

    if (h < 700) return 0;
    if (h < 780) return 2;
    if (h < 880) return 4;
    return 6;
  }

  double _adaptiveBottomPadding(BuildContext context) {
    final h = MediaQuery.of(context).size.height;
    if (h < 700) return 150;
    if (h < 780) return 165;
    return 180;
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CaptureViewModel>();

    final tagPreview = vm.tags.isEmpty
        ? 'Tap to add topics and labels...'
        : vm.tags.join(' ');

    final hasPhotos = vm.images.isNotEmpty;
    final selectedDate = vm.selectedDate;

    final topGap = _adaptiveTopGap(context);
    final bottomPad = _adaptiveBottomPadding(context);

    return SafeArea(
      child: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: EdgeInsets.only(bottom: bottomPad),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(height: topGap),
            _DateChip(
              date: selectedDate,
              onTap: () async {
                await vm.ensureEntriesLoaded();
                debugPrint(
                  'before open picker, vm.selectedDate = ${vm.selectedDate}',
                );
                debugPrint(
                  'before open picker, existingEntryDays = ${vm.existingEntryDays}',
                );

                final picked = await _showDatePickerSheet(
                  context,
                  initialDate: selectedDate,
                  disabledDays: vm.existingEntryDays,
                );

                if (picked != null) {
                  vm.setDate(picked);
                }
              },
            ),
            const SizedBox(height: 16),
            TextField(
              controller: vm.reflectionController,
              maxLines: null,
              minLines: 10,
              onChanged: (_) => vm.notifyListeners(),
              decoration: const InputDecoration(
                hintText: "What's on your mind? Just let it flow...",
                hintStyle: TextStyle(
                  color: Color(0xFFCBD5E1),
                  fontWeight: FontWeight.w500,
                ),
                border: InputBorder.none,
                filled: true,
                fillColor: Colors.white,
                contentPadding: EdgeInsets.zero,
              ),
              style: const TextStyle(
                fontSize: 18,
                height: 1.4,
                fontWeight: FontWeight.w600,
                color: Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 16),
            if (!hasPhotos) ...[
              _RowTile(
                icon: Icons.image_outlined,
                title: 'Add photos (up to 3)',
                onTap: vm.pickMoreImages,
              ),
            ] else ...[
              _PhotosStrip(
                images: vm.images,
                onAdd: vm.pickMoreImages,
                onRemove: vm.removeImageAt,
              ),
            ],
            const SizedBox(height: 10),
            const Divider(height: 28, color: Color(0xFFF1F5F9)),
            _RowTile(
              icon: Icons.tag_outlined,
              title: 'Topic Tags',
              subtitle: tagPreview,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => ChangeNotifierProvider.value(
                      value: context.read<CaptureViewModel>(),
                      child: const CaptureTagsPage(),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _DateChip extends StatelessWidget {
  final DateTime date;
  final VoidCallback onTap;

  const _DateChip({
    required this.date,
    required this.onTap,
  });

  static const _weekdays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  static const _months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  String _format(DateTime d) {
    final w = _weekdays[d.weekday - 1];
    final m = _months[d.month - 1];
    return '$w, $m ${d.day}';
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final bool compact = width < 360;

    return Material(
      color: const Color(0xFFF8FAFC),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 12 : 14,
            vertical: compact ? 9 : 10,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.calendar_today_outlined,
                size: compact ? 17 : 18,
                color: const Color(0xFF94A3B8),
              ),
              SizedBox(width: compact ? 8 : 10),
              Text(
                _format(date),
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF0F172A),
                  fontSize: compact ? 13.5 : 14,
                ),
              ),
              SizedBox(width: compact ? 6 : 8),
              Icon(
                Icons.chevron_right_rounded,
                color: const Color(0xFFCBD5E1),
                size: compact ? 20 : 22,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<DateTime?> _showDatePickerSheet(
  BuildContext context, {
  required DateTime initialDate,
  required Set<String> disabledDays,
}) {
  DateTime temp = DateTime(initialDate.year, initialDate.month, initialDate.day);
  DateTime viewMonth = DateTime(initialDate.year, initialDate.month, 1);

  String keyOf(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  bool sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);

  bool isFuture(DateTime day) => day.isAfter(today);

  bool isDisabled(DateTime day) {
    if (isFuture(day)) return true;
    if (sameDay(day, temp)) return false;
    return disabledDays.contains(keyOf(day));
  }

  bool canGoNextMonth(DateTime currentViewMonth) {
    final nextMonth = DateTime(
      currentViewMonth.year,
      currentViewMonth.month + 1,
      1,
    );

    if (nextMonth.year > today.year) return false;
    if (nextMonth.year == today.year && nextMonth.month > today.month) {
      return false;
    }
    return true;
  }

  const months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December'
  ];

  return showModalBottomSheet<DateTime?>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(26),
              boxShadow: const [
                BoxShadow(
                  blurRadius: 20,
                  offset: Offset(0, 10),
                  color: Color(0x22000000),
                ),
              ],
            ),
            child: StatefulBuilder(
              builder: (context, setState) {
                Widget dayCell(DateTime day) {
                  final disabled = isDisabled(day);
                  final selected = sameDay(day, temp);
                  final future = isFuture(day);

                  final bg = selected
                      ? const Color(0xFF155DFC).withOpacity(0.12)
                      : Colors.white;

                  final border = selected
                      ? const Color(0xFF155DFC).withOpacity(0.35)
                      : const Color(0xFFE2E8F0);

                  final textColor = future
                      ? const Color(0xFFE2E8F0)
                      : disabled
                          ? const Color(0xFFCBD5E1)
                          : selected
                              ? const Color(0xFF155DFC)
                              : const Color(0xFF0F172A);

                  return Opacity(
                    opacity: disabled ? 0.5 : 1,
                    child: InkWell(
                      onTap: disabled
                          ? null
                          : () {
                              setState(() {
                                temp = DateTime(day.year, day.month, day.day);
                              });
                            },
                      borderRadius: BorderRadius.circular(999),
                      child: Container(
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: bg,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: border),
                        ),
                        child: Text(
                          '${day.day}',
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            color: textColor,
                          ),
                        ),
                      ),
                    ),
                  );
                }

                final first = DateTime(viewMonth.year, viewMonth.month, 1);
                final daysInMonth =
                    DateTime(viewMonth.year, viewMonth.month + 1, 0).day;

                final firstWeekdaySunday0 = first.weekday % 7;
                final cells = <Widget>[];

                for (int i = 0; i < firstWeekdaySunday0; i++) {
                  cells.add(const SizedBox.shrink());
                }

                for (int d = 1; d <= daysInMonth; d++) {
                  final day = DateTime(viewMonth.year, viewMonth.month, d);
                  cells.add(dayCell(day));
                }

                final allowNextMonth = canGoNextMonth(viewMonth);

                return Padding(
                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Select Date',
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                          ),
                          Material(
                            color: const Color(0xFFF1F5F9),
                            shape: const CircleBorder(),
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: () => Navigator.of(ctx).pop(null),
                              child: const Padding(
                                padding: EdgeInsets.all(10),
                                child: Icon(
                                  Icons.close,
                                  color: Color(0xFF0F172A),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Row(
                          children: [
                            _MonthArrow(
                              icon: Icons.chevron_left,
                              onTap: () {
                                setState(() {
                                  viewMonth = DateTime(
                                    viewMonth.year,
                                    viewMonth.month - 1,
                                    1,
                                  );
                                });
                              },
                            ),
                            Expanded(
                              child: Center(
                                child: Text(
                                  '${months[viewMonth.month - 1]} ${viewMonth.year}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 18,
                                    color: Color(0xFF0F172A),
                                  ),
                                ),
                              ),
                            ),
                            _MonthArrow(
                              icon: Icons.chevron_right,
                              enabled: allowNextMonth,
                              onTap: () {
                                if (!allowNextMonth) return;
                                setState(() {
                                  viewMonth = DateTime(
                                    viewMonth.year,
                                    viewMonth.month + 1,
                                    1,
                                  );
                                });
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 6),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _Weekday('S'),
                            _Weekday('M'),
                            _Weekday('T'),
                            _Weekday('W'),
                            _Weekday('T'),
                            _Weekday('F'),
                            _Weekday('S'),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      GridView.count(
                        crossAxisCount: 7,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        mainAxisSpacing: 10,
                        crossAxisSpacing: 10,
                        childAspectRatio: 1.1,
                        children: cells,
                      ),
                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () => Navigator.of(ctx).pop(temp),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF0B1220),
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(28),
                            ),
                          ),
                          child: const Text(
                            'Done',
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 16,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      );
    },
  );
}

class _Weekday extends StatelessWidget {
  final String text;
  const _Weekday(this.text);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 24,
      child: Center(
        child: Text(
          text,
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            color: Color(0xFF94A3B8),
          ),
        ),
      ),
    );
  }
}

class _MonthArrow extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final bool enabled;

  const _MonthArrow({
    required this.icon,
    required this.onTap,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: enabled ? 1 : 0.35,
      child: Material(
        color: Colors.white,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: enabled ? onTap : null,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Icon(icon, color: const Color(0xFF0F172A)),
          ),
        ),
      ),
    );
  }
}

class _PhotosStrip extends StatelessWidget {
  final List<XFile> images;
  final VoidCallback onAdd;
  final void Function(int index)? onRemove;

  const _PhotosStrip({
    required this.images,
    required this.onAdd,
    this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    const tileSize = 86.0;
    const radius = 18.0;

    final canAddMore = images.length < 3;
    final itemCount = images.length + (canAddMore ? 1 : 0);

    return SizedBox(
      height: tileSize,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: itemCount,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          if (canAddMore && index == images.length) {
            return _AddPhotoTile(
              size: tileSize,
              radius: radius,
              onTap: onAdd,
            );
          }

          final xfile = images[index];
          return _PhotoThumb(
            path: xfile.path,
            size: tileSize,
            radius: radius,
            onLongPress: onRemove == null ? null : () => onRemove!(index),
          );
        },
      ),
    );
  }
}

class _PhotoThumb extends StatelessWidget {
  final String path;
  final double size;
  final double radius;
  final VoidCallback? onLongPress;

  const _PhotoThumb({
    required this.path,
    required this.size,
    required this.radius,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Material(
        color: const Color(0xFFF8FAFC),
        child: InkWell(
          onLongPress: onLongPress,
          borderRadius: BorderRadius.circular(radius),
          child: SizedBox(
            width: size,
            height: size,
            child: Image.file(File(path), fit: BoxFit.cover),
          ),
        ),
      ),
    );
  }
}

class _AddPhotoTile extends StatelessWidget {
  final double size;
  final double radius;
  final VoidCallback onTap;

  const _AddPhotoTile({
    required this.size,
    required this.radius,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(radius),
        onTap: onTap,
        child: CustomPaint(
          painter: _DashedBorderPainter(
            radius: radius,
            color: const Color(0xFFCBD5E1),
            strokeWidth: 2,
            dashWidth: 6,
            dashGap: 5,
          ),
          child: SizedBox(
            width: size,
            height: size,
            child: const Center(
              child: Icon(
                Icons.image_outlined,
                color: Color(0xFF94A3B8),
                size: 28,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RowTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  const _RowTile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: [
              Icon(icon, color: const Color(0xFF94A3B8)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF334155),
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        subtitle!,
                        style: const TextStyle(
                          color: Color(0xFF94A3B8),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: Color(0xFFCBD5E1),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  final double radius;
  final Color color;
  final double strokeWidth;
  final double dashWidth;
  final double dashGap;

  _DashedBorderPainter({
    required this.radius,
    required this.color,
    required this.strokeWidth,
    required this.dashWidth,
    required this.dashGap,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    final rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Radius.circular(radius),
    );

    final path = Path()..addRRect(rrect);
    final metrics = path.computeMetrics().toList();

    for (final metric in metrics) {
      double distance = 0;
      while (distance < metric.length) {
        canvas.drawPath(
          metric.extractPath(distance, distance + dashWidth),
          paint,
        );
        distance += dashWidth + dashGap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}