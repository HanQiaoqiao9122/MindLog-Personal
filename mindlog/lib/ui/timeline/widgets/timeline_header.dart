import 'dart:math' as math;
import 'package:flutter/material.dart';

class TimelineHeader extends StatelessWidget {
  final bool isSearching;
  final VoidCallback onSearchTap;
  final VoidCallback onCancelSearch;
  final ValueChanged<String> onSearchChanged;

  final VoidCallback onCalendarTap;

  final VoidCallback onClearCalendar;
  final bool hasDateFilter;

  final VoidCallback onProfileTap;

  const TimelineHeader({
    super.key,
    required this.isSearching,
    required this.onSearchTap,
    required this.onCancelSearch,
    required this.onSearchChanged,
    required this.onCalendarTap,
    required this.onClearCalendar,
    required this.hasDateFilter,
    required this.onProfileTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 12),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        child: isSearching
            ? _SearchHeader(
                onChanged: onSearchChanged,
                onCancel: onCancelSearch,
              )
            : _NormalHeader(
                onSearchTap: onSearchTap,
                onCalendarTap: onCalendarTap,
                onClearCalendar: onClearCalendar,
                hasDateFilter: hasDateFilter,
                onProfileTap: onProfileTap,
              ),
      ),
    );
  }
}

class _NormalHeader extends StatelessWidget {
  final VoidCallback onSearchTap;
  final VoidCallback onCalendarTap;

  final VoidCallback onClearCalendar;
  final bool hasDateFilter;

  final VoidCallback onProfileTap;

  const _NormalHeader({
    required this.onSearchTap,
    required this.onCalendarTap,
    required this.onClearCalendar,
    required this.hasDateFilter,
    required this.onProfileTap,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      key: const ValueKey('normal'),
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _PersonalProfile(
          icon: Icons.account_circle_outlined,
          onTap: onProfileTap,
        ),
        Row(
          children: [
            const Text(
              'Timeline',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(width: 6),
            Container(
              width: 6,
              height: 6,
              decoration: const BoxDecoration(
                color: Color(0xFF2B7FFF),
                shape: BoxShape.circle,
              ),
            ),
          ],
        ),
        Row(
          children: [
            _HeaderIconButton(
              icon: Icons.search,
              onTap: onSearchTap,
            ),
            const SizedBox(width: 6),
            _HeaderIconButton(
              icon: Icons.calendar_today_outlined,
              onTap: onCalendarTap,
            ),
            if (hasDateFilter) ...[
              const SizedBox(width: 6),
              _HeaderIconButton(
                icon: Icons.close,
                onTap: onClearCalendar,
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _SearchHeader extends StatelessWidget {
  final ValueChanged<String> onChanged;
  final VoidCallback onCancel;

  const _SearchHeader({
    required this.onChanged,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      key: const ValueKey('search'),
      children: [
        Expanded(
          child: Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(20),
            ),
            child: TextField(
              autofocus: true,
              decoration: const InputDecoration(
                border: InputBorder.none,
                hintText: 'Search your journal...',
                icon: Icon(Icons.search),
              ),
              onChanged: onChanged,
            ),
          ),
        ),
        const SizedBox(width: 12),
        GestureDetector(
          onTap: onCancel,
          child: const Text(
            'Cancel',
            style: TextStyle(
              color: Colors.blue,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _HeaderIconButton({
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: const BoxDecoration(
          color: Color(0xFFF1F5F9),
          shape: BoxShape.circle,
        ),
        child: Icon(
          icon,
          size: 20,
          color: Colors.black87,
        ),
      ),
    );
  }
}

class _PersonalProfile extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _PersonalProfile({
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: const BoxDecoration(
          color: Color(0xFFF1F5F9),
          shape: BoxShape.circle,
        ),
        child: Icon(
          icon,
          size: 20,
          color: Colors.black87,
        ),
      ),
    );
  }
}

/// =============================
/// Timeline Range Picker
/// =============================

class TimelineRangePickerResult {
  final DateTimeRange? range;
  final bool cleared;

  const TimelineRangePickerResult({
    this.range,
    this.cleared = false,
  });
}

Future<TimelineRangePickerResult?> showTimelineRangePickerSheet(
  BuildContext context, {
  DateTimeRange? initialRange,
  required Map<String, String> emojiByDate,
}) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);

  DateTime viewMonth = DateTime(
    (initialRange?.start ?? today).year,
    (initialRange?.start ?? today).month,
    1,
  );

  DateTime? tempStart = initialRange == null
      ? null
      : DateTime(
          initialRange.start.year,
          initialRange.start.month,
          initialRange.start.day,
        );

  DateTime? tempEnd = initialRange == null
      ? null
      : DateTime(
          initialRange.end.year,
          initialRange.end.month,
          initialRange.end.day,
        );

  bool sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  String keyOf(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  DateTime normalize(DateTime d) => DateTime(d.year, d.month, d.day);

  bool isFuture(DateTime day) => normalize(day).isAfter(today);

  bool isSelected(DateTime day) {
    if (tempStart == null && tempEnd == null) return false;
    if (tempStart != null && tempEnd == null) return sameDay(day, tempStart!);

    final start = tempStart!;
    final end = tempEnd!;
    return !day.isBefore(start) && !day.isAfter(end);
  }

  bool isRangeEdge(DateTime day) {
    if (tempStart == null) return false;
    if (sameDay(day, tempStart!)) return true;
    if (tempEnd != null && sameDay(day, tempEnd!)) return true;
    return false;
  }

  void selectDay(DateTime day) {
    final picked = normalize(day);

    if (tempStart == null || (tempStart != null && tempEnd != null)) {
      tempStart = picked;
      tempEnd = null;
      return;
    }

    if (picked.isBefore(tempStart!)) {
      tempEnd = tempStart;
      tempStart = picked;
      return;
    }

    if (sameDay(picked, tempStart!)) {
      tempEnd = null;
      return;
    }

    tempEnd = picked;
  }

  bool canGoNextMonth(DateTime currentViewMonth) {
    final nextMonth = DateTime(
      currentViewMonth.year,
      currentViewMonth.month + 1,
      1,
    );
    return !nextMonth.isAfter(DateTime(today.year, today.month, 1));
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

  return showModalBottomSheet<TimelineRangePickerResult?>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      final media = MediaQuery.of(ctx);
      final screenWidth = media.size.width;
      final screenHeight = media.size.height;

      const double bottomNavHeight = 96;

      final bool isSmallPhone = screenWidth < 360 || screenHeight < 700;
      final double horizontalMargin = screenWidth < 380 ? 12 : 16;

      final double bottomPadding =
          bottomNavHeight + media.padding.bottom + (isSmallPhone ? 8 : 12);

      final double maxSheetHeight = math.min(
        screenHeight * 0.82,
        screenHeight - bottomPadding - 12,
      );

      // 控制整张白色弹窗整体下移
      final double sheetDownOffset = isSmallPhone ? 16 : 20;

      return Padding(
        padding: EdgeInsets.fromLTRB(
          horizontalMargin,
          0,
          horizontalMargin,
          bottomPadding,
        ),
        child: Align(
          alignment: Alignment.bottomCenter,
          child: Transform.translate(
            offset: Offset(0, sheetDownOffset),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: 560,
                maxHeight: maxSheetHeight,
              ),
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
                    final first = DateTime(viewMonth.year, viewMonth.month, 1);
                    final daysInMonth =
                        DateTime(viewMonth.year, viewMonth.month + 1, 0).day;

                    final firstWeekdaySunday0 = first.weekday % 7;
                    final allowNextMonth = canGoNextMonth(viewMonth);

                    return LayoutBuilder(
                      builder: (context, constraints) {
                        final double sheetWidth = constraints.maxWidth;
                        final double sheetHeight = constraints.maxHeight;

                        final double contentPadding =
                            sheetWidth < 360 ? 14 : 18;
                        final double gridSpacing = sheetWidth < 360 ? 6 : 10;
                        final double titleFontSize =
                            sheetWidth < 360 ? 20 : 22;
                        final double monthFontSize =
                            sheetWidth < 360 ? 16 : 18;
                        final double dayFontSize = sheetWidth < 360 ? 14 : 16;
                        final double emojiFontSize =
                            sheetWidth < 360 ? 11 : 12;

                        final double innerWidth =
                            sheetWidth - (contentPadding * 2);
                        final double cellWidth =
                            (innerWidth - gridSpacing * 6) / 7;

                        final double dayCellHeight = math.max(
                          44,
                          math.min(
                            sheetHeight < 620 ? 52 : 60,
                            cellWidth * 1.08,
                          ),
                        );

                        Widget buildDayCell(DateTime day) {
                          final disabled = isFuture(day);
                          final selected = isSelected(day);
                          final edge = isRangeEdge(day);
                          final emoji = emojiByDate[keyOf(day)];

                          final bg = edge
                              ? const Color(0xFF155DFC)
                              : selected
                                  ? const Color(0xFF155DFC).withOpacity(0.12)
                                  : Colors.white;

                          final border = edge
                              ? const Color(0xFF155DFC)
                              : selected
                                  ? const Color(0xFF155DFC).withOpacity(0.35)
                                  : Colors.transparent;

                          final textColor = disabled
                              ? const Color(0xFFE2E8F0)
                              : edge
                                  ? Colors.white
                                  : const Color(0xFF0F172A);

                          return Opacity(
                            opacity: disabled ? 0.45 : 1,
                            child: InkWell(
                              onTap: disabled
                                  ? null
                                  : () {
                                      setState(() {
                                        selectDay(day);
                                      });
                                    },
                              borderRadius: BorderRadius.circular(16),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: bg,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: border),
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      '${day.day}',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w900,
                                        fontSize: dayFontSize,
                                        color: textColor,
                                      ),
                                    ),
                                    SizedBox(height: sheetWidth < 360 ? 1 : 2),
                                    SizedBox(
                                      height: 16,
                                      child: emoji == null || emoji.isEmpty
                                          ? const SizedBox.shrink()
                                          : Text(
                                              emoji,
                                              style: TextStyle(
                                                fontSize: emojiFontSize,
                                              ),
                                            ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }

                        final cells = <Widget>[];

                        for (int i = 0; i < firstWeekdaySunday0; i++) {
                          cells.add(const SizedBox.shrink());
                        }

                        for (int d = 1; d <= daysInMonth; d++) {
                          final day =
                              DateTime(viewMonth.year, viewMonth.month, d);
                          cells.add(
                            SizedBox(
                              height: dayCellHeight,
                              child: buildDayCell(day),
                            ),
                          );
                        }

                        final canSubmit = tempStart != null;

                        return SingleChildScrollView(
                          child: Padding(
                            padding: EdgeInsets.fromLTRB(
                              contentPadding,
                              contentPadding,
                              contentPadding,
                              contentPadding,
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        'Select Date',
                                        style: TextStyle(
                                          fontSize: titleFontSize,
                                          fontWeight: FontWeight.w900,
                                          color: const Color(0xFF0F172A),
                                        ),
                                      ),
                                    ),
                                    Material(
                                      color: const Color(0xFFF1F5F9),
                                      shape: const CircleBorder(),
                                      child: InkWell(
                                        customBorder: const CircleBorder(),
                                        onTap: () => Navigator.of(ctx).pop(null),
                                        child: Padding(
                                          padding: EdgeInsets.all(
                                            sheetWidth < 360 ? 8 : 10,
                                          ),
                                          child: const Icon(
                                            Icons.close,
                                            color: Color(0xFF94A3B8),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                SizedBox(height: sheetWidth < 360 ? 12 : 16),
                                Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: sheetWidth < 360 ? 10 : 12,
                                    vertical: sheetWidth < 360 ? 10 : 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF8FAFC),
                                    borderRadius: BorderRadius.circular(18),
                                  ),
                                  child: Row(
                                    children: [
                                      _MonthArrow(
                                        icon: Icons.chevron_left,
                                        compact: sheetWidth < 360,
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
                                            style: TextStyle(
                                              fontWeight: FontWeight.w900,
                                              fontSize: monthFontSize,
                                              color: const Color(0xFF0F172A),
                                            ),
                                          ),
                                        ),
                                      ),
                                      _MonthArrow(
                                        icon: Icons.chevron_right,
                                        enabled: allowNextMonth,
                                        compact: sheetWidth < 360,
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
                                SizedBox(height: sheetWidth < 360 ? 12 : 16),
                                const Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(child: _Weekday('SU')),
                                    Expanded(child: _Weekday('MO')),
                                    Expanded(child: _Weekday('TU')),
                                    Expanded(child: _Weekday('WE')),
                                    Expanded(child: _Weekday('TH')),
                                    Expanded(child: _Weekday('FR')),
                                    Expanded(child: _Weekday('SA')),
                                  ],
                                ),
                                SizedBox(height: sheetWidth < 360 ? 10 : 14),
                                GridView.builder(
                                  itemCount: cells.length,
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  gridDelegate:
                                      SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 7,
                                    mainAxisSpacing: gridSpacing,
                                    crossAxisSpacing: gridSpacing,
                                    mainAxisExtent: dayCellHeight,
                                  ),
                                  itemBuilder: (_, index) => cells[index],
                                ),
                                SizedBox(height: sheetWidth < 360 ? 16 : 20),
                                SizedBox(
                                  width: double.infinity,
                                  child: TextButton(
                                    onPressed: () {
                                      setState(() {
                                        tempStart = null;
                                        tempEnd = null;
                                      });
                                    },
                                    style: TextButton.styleFrom(
                                      backgroundColor: const Color(0xFFEFF4FB),
                                      foregroundColor: const Color(0xFF2563FF),
                                      padding: EdgeInsets.symmetric(
                                        vertical: sheetWidth < 360 ? 15 : 18,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(22),
                                      ),
                                    ),
                                    child: const Text(
                                      'Clear Selection',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 16,
                                      ),
                                    ),
                                  ),
                                ),
                                SizedBox(height: sheetWidth < 360 ? 8 : 10),
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton(
                                    onPressed: !canSubmit
                                        ? null
                                        : () {
                                            final start = tempStart!;
                                            final end = tempEnd ?? tempStart!;
                                            final range = start.isAfter(end)
                                                ? DateTimeRange(
                                                    start: end,
                                                    end: start,
                                                  )
                                                : DateTimeRange(
                                                    start: start,
                                                    end: end,
                                                  );

                                            Navigator.of(ctx).pop(
                                              TimelineRangePickerResult(
                                                range: range,
                                              ),
                                            );
                                          },
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF0B1220),
                                      foregroundColor: Colors.white,
                                      disabledBackgroundColor:
                                          const Color(0xFFE2E8F0),
                                      disabledForegroundColor:
                                          const Color(0xFF94A3B8),
                                      elevation: 0,
                                      padding: EdgeInsets.symmetric(
                                        vertical: sheetWidth < 360 ? 15 : 16,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(28),
                                      ),
                                    ),
                                    child: Text(
                                      tempStart == null
                                          ? 'Select Start Date'
                                          : tempEnd == null
                                              ? 'Confirm Start Date'
                                              : 'Done',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w900,
                                        fontSize: 16,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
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
    final width = MediaQuery.of(context).size.width;
    final fontSize = width < 360 ? 11.0 : 13.0;

    return Center(
      child: Text(
        text,
        style: TextStyle(
          fontWeight: FontWeight.w800,
          color: const Color(0xFF94A3B8),
          fontSize: fontSize,
        ),
      ),
    );
  }
}

class _MonthArrow extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final bool enabled;
  final bool compact;

  const _MonthArrow({
    required this.icon,
    required this.onTap,
    this.enabled = true,
    this.compact = false,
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
            padding: EdgeInsets.all(compact ? 8 : 10),
            child: Icon(
              icon,
              color: const Color(0xFF0F172A),
              size: compact ? 20 : 24,
            ),
          ),
        ),
      ),
    );
  }
}