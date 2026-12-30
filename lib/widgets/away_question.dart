// 2026-12-30: new file. Asks about routine blocks that ended while you were away.
import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';

class AwayQuestion extends StatelessWidget {
  const AwayQuestion({super.key, required this.blocks, required this.onAnswer});
  final int blocks; // how many more work blocks would be counted
  final ValueChanged<bool> onAnswer; // true = I did them

  @override
  Widget build(BuildContext context) {
    final one = blocks == 1;
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Text(
          '$blocks more work ${one ? 'block' : 'blocks'} ended while you were away. Did you do ${one ? 'it' : 'them'}?',
          textAlign: TextAlign.center,
          style: const TextStyle(fontWeight: FontWeight.w600)),
      const SizedBox(height: 12),
      FilledButton(
        onPressed: () => onAnswer(true),
        style: FilledButton.styleFrom(backgroundColor: AppColors.routine),
        child: Text('Yes, count ${one ? 'it' : 'them'}'),
      ),
      TextButton(onPressed: () => onAnswer(false), child: const Text('No, wait here')),
    ]);
  }
}