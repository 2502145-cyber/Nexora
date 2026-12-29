// 2026-12-29: new file. The add / edit task sheet, shared by To Do and Day Plan so they behave the same.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/due_format.dart';
import '../models/task.dart';
import '../providers/auth_provider.dart';
import '../providers/task_provider.dart';
import 'due_picker.dart';
import 'number_stepper.dart';

// viewing = the day on screen (null = all). startAt = the hour a new task was dropped on.
void showTaskSheet(BuildContext context, {Task? edit, DateTime? viewing, DateTime? startAt}) {
  final c = TextEditingController(text: edit?.title ?? '');
  c.selection = TextSelection.collapsed(offset: c.text.length);
  var target = edit?.target ?? 0;
  final canDue = context.read<AuthProvider>().canUseDeadlines;
  DateTime? due = edit != null ? edit.due : (canDue ? startAt ?? viewing : null);
  var hasTime = edit != null ? edit.hasTime : startAt != null;
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => StatefulBuilder(builder: (ctx, setS) {
      void submit() {
        final text = c.text.trim();
        final tasks = context.read<TaskProvider>();
        if (edit != null) {
          // an empty title keeps the old one, the other changes are still saved
          tasks.update(edit,
              title: text.isEmpty ? edit.title : text,
              target: target,
              setDeadline: canDue,
              due: due,
              hasTime: hasTime);
        } else if (text.isNotEmpty) {
          tasks.add(text, target: target, due: due, hasTime: hasTime);
          final day = due;
          if (viewing != null && (day == null || !sameDay(day, viewing))) {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(SnackBar(
                  content: Text(
                      day == null ? 'Added without a date' : 'Added to ${dayLabel(day)}')));
          }
        }
        Navigator.pop(ctx);
      }

      return SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 4, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
        child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(edit == null ? 'New task' : 'Edit task', style: heading),
              const SizedBox(height: 12),
              TextField(
                controller: c,
                autofocus: edit == null,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(hintText: 'What do you want to get done?'),
                onSubmitted: (_) => submit(),
              ),
              const SizedBox(height: 12),
              if (canDue) ...[
                Text('Deadline', style: TextStyle(color: AppColors.muted)),
                const SizedBox(height: 8),
                DuePicker(
                    due: due,
                    hasTime: hasTime,
                    viewing: viewing,
                    onChanged: (d, h) => setS(() {
                          due = d;
                          hasTime = h;
                        })),
              ] else
                Row(children: [
                  Icon(Icons.lock_outline_rounded, size: 16, color: AppColors.muted),
                  const SizedBox(width: 8),
                  Text('Deadlines · Not available in Guest mode',
                      style: TextStyle(color: AppColors.muted)),
                ]),
              const SizedBox(height: 12),
              Row(children: [
                Text('Pomodoros', style: TextStyle(color: AppColors.muted)),
                const Spacer(),
                NumberStepper(
                    value: target,
                    min: 0,
                    max: 12,
                    zeroLabel: 'None',
                    onChanged: (v) => setS(() => target = v)),
              ]),
              const SizedBox(height: 8),
              SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                      onPressed: submit, child: Text(edit == null ? 'Add task' : 'Save'))),
            ]),
      );
    }),
  );
}