import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_theme.dart';

class LockedCard extends StatelessWidget {
  const LockedCard(this.label, {super.key});
  final String label;
  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(top: 12),
        padding: const EdgeInsets.all(16),
        decoration: cardBox(),
        child: Row(children: [
          const Icon(Icons.lock_outline, color: AppColors.muted),
          const SizedBox(width: 12),
          Expanded(
              child: Text(label, // 2026-11-21: was 'Register in Settings to unlock $label.'
    style: const TextStyle(color: AppColors.muted))),
        ]),
      );
}
