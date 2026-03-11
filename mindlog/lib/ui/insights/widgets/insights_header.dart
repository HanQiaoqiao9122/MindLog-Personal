import 'package:flutter/material.dart';

import '../view_models/insights_view_model.dart';

class InsightsHeader extends StatelessWidget {
  final InsightsViewModel viewModel;

  const InsightsHeader({
    super.key,
    required this.viewModel,
  });

  @override
  Widget build(BuildContext context) {
    final vm = viewModel;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        Text(
          vm.title,
          style: const TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w800,
            color: Color(0xFF0D1B3D),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          vm.subtitle,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: Color(0xFF627899),
          ),
        ),
        const SizedBox(height: 28),
        const Text(
          'STATISTICS',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.6,
            color: Color(0xFF95A5C2),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _StatCard(
                isPrimary: true,
                icon: Icons.menu_book_outlined,
                title: 'TOTAL\nENTRIES',
                value: '${vm.totalEntries}',
                subtitle: 'REFLECTIONS LOGGED',
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: _StatCard(
                isPrimary: false,
                icon: Icons.calendar_today_outlined,
                title: 'LAST 7 DAYS',
                value: '${vm.recentEntries}',
                subtitle: 'RECENT ENTRIES',
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        _TabSwitcher(
          selectedTab: vm.selectedTab,
          onChanged: vm.switchTab,
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final bool isPrimary;
  final IconData icon;
  final String title;
  final String value;
  final String subtitle;

  const _StatCard({
    required this.isPrimary,
    required this.icon,
    required this.title,
    required this.value,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final bg = isPrimary ? const Color(0xFF2563FF) : Colors.white;
    final titleColor = isPrimary ? Colors.white : const Color(0xFF2563FF);
    final valueColor = isPrimary ? Colors.white : const Color(0xFF0D1B3D);
    final subtitleColor =
        isPrimary ? Colors.white70 : const Color(0xFF95A5C2);

    return Container(
      height: 158,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
        border: isPrimary ? null : Border.all(color: const Color(0xFFE7EDF6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: titleColor),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.35,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1,
                    color: titleColor,
                  ),
                ),
              ),
            ],
          ),
          const Spacer(),
          Text(
            value,
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: valueColor,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: subtitleColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _TabSwitcher extends StatelessWidget {
  final InsightsTab selectedTab;
  final ValueChanged<InsightsTab> onChanged;

  const _TabSwitcher({
    required this.selectedTab,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF3F8),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          Expanded(
            child: _TabButton(
              text: 'Weekly\nReflection',
              selected: selectedTab == InsightsTab.weekly,
              onTap: () => onChanged(InsightsTab.weekly),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _TabButton(
              text: 'Monthly\nReflection',
              selected: selectedTab == InsightsTab.monthly,
              onTap: () => onChanged(InsightsTab.monthly),
            ),
          ),
        ],
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  final String text;
  final bool selected;
  final VoidCallback onTap;

  const _TabButton({
    required this.text,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? Colors.white : Colors.transparent,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          height: 86,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.06),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : null,
          ),
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              height: 1.5,
              fontWeight: FontWeight.w800,
              color: selected
                  ? const Color(0xFF2563FF)
                  : const Color(0xFF6B7D99),
            ),
          ),
        ),
      ),
    );
  }
}