import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../view_models/detail_view_models.dart';

class DetailOperate extends StatelessWidget {
  final VoidCallback onRegenerate;
  final VoidCallback onViewOriginal;

  const DetailOperate({
    super.key,
    required this.onRegenerate,
    required this.onViewOriginal,
  });

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<DetailViewModel>();

    return Column(
      children: [
        _ActionRow(
          icon: Icons.autorenew_rounded,
          title: 'Regenerate with AI',
          subtitleBuilder: (vm) {
            if (vm.isRegenerating) {
              return 'Regenerating...';
            }
            return '${vm.remainingRegenerations} regenerations remaining';
          },
          enabled: !vm.isRegenerating && vm.remainingRegenerations > 0,
          onTap: onRegenerate,
        ),
        const SizedBox(height: 10),
        _ActionRow(
          icon: Icons.receipt_long_rounded,
          title: 'View original input',
          subtitle: 'See what you originally wrote',
          enabled: !vm.isRegenerating,
          onTap: onViewOriginal,
        ),
      ],
    );
  }
}

class _ActionRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final String Function(DetailViewModel vm)? subtitleBuilder;
  final VoidCallback onTap;
  final bool enabled;

  const _ActionRow({
    required this.icon,
    required this.title,
    this.subtitle,
    this.subtitleBuilder,
    required this.onTap,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<DetailViewModel>();
    final sub = subtitleBuilder != null ? subtitleBuilder!(vm) : subtitle;

    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(18),
      child: Opacity(
        opacity: enabled ? 1 : 0.45,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, color: const Color(0xFF334155)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      sub ?? '',
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF64748B),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              if (vm.isRegenerating && title == 'Regenerate with AI')
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else
                const Icon(
                  Icons.chevron_right_rounded,
                  color: Color(0xFF94A3B8),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 底部悬浮 +
class DetailPlusFab extends StatelessWidget {
  final VoidCallback onTap;
  const DetailPlusFab({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(28),
        child: Ink(
          width: 64,
          height: 64,
          decoration: const BoxDecoration(
            color: Color(0xFF2B7FFF),
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Color(0x332B7FFF),
                blurRadius: 18,
                offset: Offset(0, 10),
              ),
            ],
          ),
          child: const Icon(Icons.add_rounded, color: Colors.white, size: 30),
        ),
      ),
    );
  }
}