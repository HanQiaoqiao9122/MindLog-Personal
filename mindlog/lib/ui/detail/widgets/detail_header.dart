import 'package:flutter/material.dart';

class DetailHeader extends StatelessWidget {
  final VoidCallback onBack;
  const DetailHeader({super.key, required this.onBack});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        InkWell(
          onTap: onBack,
          borderRadius: BorderRadius.circular(16),
          child: const Padding(
            padding: EdgeInsets.all(8),
            child: Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          ),
        ),
      ],
    );
  }
}