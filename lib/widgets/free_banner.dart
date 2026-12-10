import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';

class FreeBanner extends StatelessWidget {
  const FreeBanner({super.key});
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: const BoxDecoration(
            color: AppColors.mint, borderRadius: BorderRadius.all(Radius.circular(18))),
        child: const Text("You're free! Everything for today is done.",
            style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w600)),
      );
}
