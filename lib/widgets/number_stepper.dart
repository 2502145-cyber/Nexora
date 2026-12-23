// 2026-12-19: new file. A  -  7  +  control. The number rolls (Odometer) when it changes.
// 2026-12-23: tap the number to type it instead of pressing + or - many times.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/theme/app_colors.dart';
import 'odometer.dart';

class NumberStepper extends StatelessWidget {
  const NumberStepper({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 0,
    this.max = 99,
    this.step = 1,
    this.unit = '', // text after the number, e.g. ' rounds'
    this.width = 64, // room for the number and its unit
    this.zeroLabel, // 2026-12-23: shown instead of 0, e.g. 'None'
  });
  final int value;
  final ValueChanged<int> onChanged;
  final int min;
  final int max;
  final int step;
  final String unit;
  final double width;
  final String? zeroLabel;

  // 2026-12-23: keeps a typed number inside min and max
  int _fit(int v) => v < min ? min : (v > max ? max : v);

  // 2026-12-23: opens the typing pop-up
  Future<void> _type(BuildContext context) async {
    final typed = await showDialog<int>(
      context: context,
      builder: (_) => _NumberDialog(value: value, min: min, max: max, unit: unit.trim()),
    );
    if (typed != null && typed != value) onChanged(_fit(typed));
  }

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        IconButton(
          tooltip: 'Less',
          icon: const Icon(Icons.remove_circle_outline),
          onPressed: value - step >= min ? () => onChanged(value - step) : null,
        ),
        SizedBox(
          width: width,
          // 2026-12-23: tapping the number lets you type it. A thin line under it hints that it is tappable.
          child: Semantics(
            button: true,
            label: 'Type a number',
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _type(context),
              child: Center(
                child: Container(
                  padding: const EdgeInsets.only(bottom: 2),
                  decoration: BoxDecoration(
                      border: Border(bottom: BorderSide(color: AppColors.line, width: 1.5))),
                  child: (zeroLabel != null && value == 0)
                      ? Text(zeroLabel!,
                          style: TextStyle(
                              fontWeight: FontWeight.w600, fontSize: 16, color: AppColors.text))
                      : Odometer(
                          value: value,
                          suffix: unit,
                          // 2026-12-20: not const any more (AppColors.text changes in dark mode)
                          style: TextStyle(
                              fontWeight: FontWeight.w600, fontSize: 16, color: AppColors.text),
                        ),
                ),
              ),
            ),
          ),
        ),
        IconButton(
          tooltip: 'More',
          icon: const Icon(Icons.add_circle_outline),
          onPressed: value + step <= max ? () => onChanged(value + step) : null,
        ),
      ]);
}

// 2026-12-23: the small pop-up with a number keyboard. Returns the typed number, or null if cancelled.
class _NumberDialog extends StatefulWidget {
  const _NumberDialog(
      {required this.value, required this.min, required this.max, required this.unit});
  final int value;
  final int min;
  final int max;
  final String unit;

  @override
  State<_NumberDialog> createState() => _NumberDialogState();
}

class _NumberDialogState extends State<_NumberDialog> {
  late final TextEditingController _c = TextEditingController(text: '${widget.value}')
    ..selection = TextSelection(baseOffset: 0, extentOffset: '${widget.value}'.length); // select all, so typing replaces it

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _ok() => Navigator.pop(context, int.tryParse(_c.text)); // empty text = null = no change

  @override
  Widget build(BuildContext context) => AlertDialog(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(widget.unit.isEmpty ? 'Enter a number' : 'Enter ${widget.unit}'),
        content: TextField(
          controller: _c,
          autofocus: true,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(4)],
          decoration: InputDecoration(helperText: 'Between ${widget.min} and ${widget.max}'),
          onSubmitted: (_) => _ok(),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(onPressed: _ok, child: const Text('OK')),
        ],
      );
}