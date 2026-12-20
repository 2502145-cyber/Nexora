// 2026-12-19: new file. A two-sided switch (Log in | Register). The capsule slides to the side you tap.
import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/utils/motion.dart';

class AuthPill extends StatelessWidget {
  const AuthPill({
    super.key,
    required this.isLogin,
    required this.onChanged,
    this.enabled = true, // false while the app is busy hashing a password
  });
  final bool isLogin;
  final ValueChanged<bool> onChanged; // true = Log in, false = Register
  final bool enabled;

  @override
  Widget build(BuildContext context) => Container(
        height: 48,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
            color: AppColors.mint, borderRadius: BorderRadius.circular(24)),
        child: Stack(children: [
          // the sliding capsule: it is half the width, and moves left or right
          AnimatedAlign(
            alignment: isLogin ? Alignment.centerLeft : Alignment.centerRight,
            duration: Motion.of(context),
            curve: Motion.curve,
            child: FractionallySizedBox(
              widthFactor: 0.5,
              heightFactor: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.surface, // 2026-12-20: was Colors.white
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: const [
                    BoxShadow(color: Color(0x14111C18), blurRadius: 6, offset: Offset(0, 2))
                  ],
                ),
              ),
            ),
          ),
          Row(children: [
            Expanded(
                child: _PillLabel(
                    text: 'Log in',
                    selected: isLogin,
                    onTap: enabled ? () => onChanged(true) : null)),
            Expanded(
                child: _PillLabel(
                    text: 'Register',
                    selected: !isLogin,
                    onTap: enabled ? () => onChanged(false) : null)),
          ]),
        ]),
      );
}

class _PillLabel extends StatelessWidget {
  const _PillLabel({required this.text, required this.selected, required this.onTap});
  final String text;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        selected: selected,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Center(
            // the text colour fades as the capsule arrives
            child: AnimatedDefaultTextStyle(
              duration: Motion.of(context),
              curve: Motion.curve,
              style: TextStyle(
                fontFamily: 'PlusJakartaSans',
                fontWeight: FontWeight.w600,
                fontSize: 15,
                color: selected ? AppColors.primary : AppColors.muted,
              ),
              child: Text(text),
            ),
          ),
        ),
      );
}