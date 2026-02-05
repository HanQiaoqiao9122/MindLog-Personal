import 'package:flutter/material.dart';
import '../../../routing/app_view.dart';
import "diary_button.dart";

class BottomNav extends StatelessWidget {
  final AppView currentView;
  final ValueChanged<AppView> onTap;

  const BottomNav({
    super.key,
    required this.currentView,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
  height: 96, // 给足高度
  child: Stack(
    clipBehavior: Clip.none, // ⭐ 关键
    alignment: Alignment.bottomCenter,
    children: [
      // 底部栏
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _item(
              icon: Icons.history,
              label: 'Timeline',
              active: currentView == AppView.timeline,
              onTap: () => onTap(AppView.timeline),
            ),
            const SizedBox(width: 72), // 给中间按钮让位
            _item(
              icon: Icons.bar_chart,
              label: 'Insights',
              active: currentView == AppView.insights,
              onTap: () => onTap(AppView.insights),
            ),
          ],
        ),
      ),

      // 中间 DiaryButton（真正悬浮）
      Positioned(
        bottom: 36,
        child: DiaryButton(
          onTap: () => onTap(AppView.capture),
        ),
      ),
    ],
  ),
);
  }

  Widget _item({
    required IconData icon,
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: active ? Color(0xFF155DFC) : Color(0xFF98A8BE)),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: active ? Color(0xFF155DFC) : Color(0xFF98A8BE),
            ),
          ),
        ],
      ),
    );
  }
}
