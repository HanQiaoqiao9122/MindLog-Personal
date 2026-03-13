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
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      const double bottomNavHeight = 96;

      return SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            0,
            16,
            bottomNavHeight + MediaQuery.of(ctx).padding.bottom + 12,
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
                                fontSize: 16,
                                color: textColor,
                              ),
                            ),
                            const SizedBox(height: 2),
                            SizedBox(
                              height: 16,
                              child: emoji == null || emoji.isEmpty
                                  ? const SizedBox.shrink()
                                  : Text(
                                      emoji,
                                      style: const TextStyle(fontSize: 12),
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
                  final day = DateTime(viewMonth.year, viewMonth.month, d);
                  cells.add(buildDayCell(day));
                }

                final canSubmit = tempStart != null;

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
                                  color: Color(0xFF94A3B8),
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
                            _Weekday('SU'),
                            _Weekday('MO'),
                            _Weekday('TU'),
                            _Weekday('WE'),
                            _Weekday('TH'),
                            _Weekday('FR'),
                            _Weekday('SA'),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      GridView.count(
                        crossAxisCount: 7,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        mainAxisSpacing: 10,
                        crossAxisSpacing: 10,
                        childAspectRatio: 0.86,
                        children: cells,
                      ),
                      const SizedBox(height: 20),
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
                            padding: const EdgeInsets.symmetric(vertical: 18),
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
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: !canSubmit
                              ? null
                              : () {
                                  final start = tempStart!;
                                  final end = tempEnd ?? tempStart!;
                                  final range = start.isAfter(end)
                                      ? DateTimeRange(start: end, end: start)
                                      : DateTimeRange(start: start, end: end);

                                  Navigator.of(ctx).pop(
                                    TimelineRangePickerResult(range: range),
                                  );
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF0B1220),
                            foregroundColor: Colors.white,
                            disabledBackgroundColor: const Color(0xFFE2E8F0),
                            disabledForegroundColor: const Color(0xFF94A3B8),
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(vertical: 16),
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
      width: 28,
      child: Center(
        child: Text(
          text,
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            color: Color(0xFF94A3B8),
            fontSize: 13,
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