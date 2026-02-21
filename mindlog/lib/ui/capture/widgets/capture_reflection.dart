import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../view_models/capture_view_model.dart';

class CaptureReflection extends StatelessWidget {
  const CaptureReflection({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CaptureViewModel>();

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 72, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: vm.reflectionController,
            maxLines: null,
            minLines: 10,
            onChanged: (_) => vm.notifyListeners(),
            decoration: const InputDecoration(
              hintText: "What's on your mind? Just let it flow...",
              hintStyle: TextStyle(color: Color(0xFFCBD5E1)),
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
          const SizedBox(height: 24),
          _RowTile(
            icon: Icons.image_outlined,
            title: 'Add photos (up to 9)',
            onTap: () {},
          ),
          const Divider(height: 28),
          _RowTile(
            icon: Icons.tag_outlined,
            title: 'Topic Tags',
            subtitle: 'Tap to add topics and labels...',
            onTap: () {},
          ),
        ],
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
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded,
                  color: Color(0xFFCBD5E1)),
            ],
          ),
        ),
      ),
    );
  }
}