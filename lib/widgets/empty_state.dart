// 2026-12-14: new file. A friendly picture and line for screens with nothing on them yet.
import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.title,
    required this.message,
    this.icon = Icons.eco_rounded, // 2026-12-19: the picture and its colours can now be changed
    this.color = AppColors.primary,
    this.tint = AppColors.mint,
  });
  final String title;
  final String message;
  final IconData icon;
  final Color color;
  final Color tint;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 48),
        child: Column(children: [
          Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(color: tint, shape: BoxShape.circle),
            child: Icon(icon, size: 44, color: color),
          ),
          const SizedBox(height: 16),
          Text(title,
              style: const TextStyle(
                  fontFamily: 'PlusJakartaSans',
                  fontWeight: FontWeight.w700,
                  fontSize: 18,
                  color: AppColors.text)),
          const SizedBox(height: 6),
          Text(message,
              textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted)),
        ]),
      );
}