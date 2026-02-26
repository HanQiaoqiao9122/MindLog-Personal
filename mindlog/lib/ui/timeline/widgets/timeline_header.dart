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
        )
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