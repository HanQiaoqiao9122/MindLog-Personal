import 'package:flutter/material.dart';
import '../../../routing/app_view.dart';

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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Colors.grey.shade200)),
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
          FloatingActionButton(
            elevation: 4,
            backgroundColor: Colors.blue,
            onPressed: () => onTap(AppView.capture),
            child: const Icon(Icons.add),
          ),
          _item(
            icon: Icons.bar_chart,
            label: 'Insights',
            active: currentView == AppView.insights,
            onTap: () => onTap(AppView.insights),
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
          Icon(icon, color: active ? Colors.blue : Colors.grey),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: active ? Colors.blue : Colors.grey,
            ),
          ),
        ],
      ),
    );
  }
}
