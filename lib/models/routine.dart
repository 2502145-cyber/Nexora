// 2026-12-19: new file. Everything in Nexora's routines is a block.
// A Block is one step, a Routine is an ordered list of blocks repeated for some rounds.
// Most blocks are timed. A Reps block has no timer: you do your reps, then tap Done.
import 'package:flutter/material.dart';
import 'routine_schedule.dart'; // 2026-12-20

int _idCounter = 0;

// Unique id for a block or routine (the counter stops two ids made in the same microsecond clashing)
String newId() => '${DateTime.now().microsecondsSinceEpoch}_${_idCounter++}';

// 45 -> "45 s", 1500 -> "25 min", 150 -> "2 min 30 s", 7140 -> "1 h 59 min"
String durationText(int seconds) {
  final h = seconds ~/ 3600;
  final m = (seconds % 3600) ~/ 60;
  final s = seconds % 60;
  final parts = <String>[
    if (h > 0) '$h h',
    if (m > 0) '$m min',
    if (s > 0) '$s s',
  ];
  return parts.isEmpty ? '0 s' : parts.join(' ');
}

// The block widgets shown at the bottom of the builder. Tapping one adds it to the routine.
enum BlockType {
  focus('Focus', Icons.timer_outlined, 25 * 60, false, 0),
  shortBreak('Break', Icons.coffee_outlined, 5 * 60, true, 0),
  longBreak('Long break', Icons.spa_outlined, 15 * 60, true, 0),
  exercise('Exercise', Icons.fitness_center_rounded, 45, false, 0),
  // 2026-12-19: new. No timer: you do the reps and tap Done. Its own icon (repeat arrows).
  reps('Reps', Icons.repeat_rounded, 0, false, 12),
  rest('Rest', Icons.pause_circle_outline_rounded, 15, true, 0),
  stretch('Stretch', Icons.self_improvement_rounded, 2 * 60, true, 0),
  custom('Custom', Icons.edit_outlined, 10 * 60, false, 0);

  const BlockType(this.label, this.icon, this.defaultSeconds, this.isRest, this.defaultReps);
  final String label;
  final IconData icon;
  final int defaultSeconds;
  final bool isRest; // rest blocks can be skipped while running, work blocks cannot
  final int defaultReps; // 2026-12-19: only the Reps block uses this

  bool get hasReps => this == BlockType.reps; // 2026-12-19
}

class Block {
  const Block({
    required this.id,
    required this.type,
    required this.name,
    required this.seconds,
    this.reps = 0,
  });
  final String id;
  final BlockType type;
  final String name;
  final int seconds; // 0 for a Reps block
  final int reps; // 2026-12-19: how many reps to do (Reps blocks only)

  bool get isRest => type.isRest;
  bool get isReps => type == BlockType.reps; // 2026-12-19

  // 2026-12-19: "12 reps" for a plain Reps block, "Push-ups · 12 reps" if you renamed it, otherwise just the name
  String get title {
    if (!isReps) return name;
    final n = '$reps ${reps == 1 ? 'rep' : 'reps'}';
    return name == type.label ? n : '$name · $n';
  }

  // A fresh block of this type with its default name and length
  factory Block.fromType(BlockType t) => Block(
      id: newId(),
      type: t,
      name: t.label,
      seconds: t.defaultSeconds,
      reps: t.defaultReps); // 2026-12-19

  // Blocks never change once made. Editing makes a new copy.
  Block copyWith({String? name, int? seconds, int? reps}) => Block(
      id: id,
      type: type,
      name: name ?? this.name,
      seconds: seconds ?? this.seconds,
      reps: reps ?? this.reps);

  Map<String, dynamic> toJson() =>
      {'id': id, 'type': type.name, 'name': name, 'seconds': seconds, 'reps': reps};

  factory Block.fromJson(Map<String, dynamic> j) => Block(
        id: j['id'] as String,
        type: BlockType.values.firstWhere((t) => t.name == j['type'], orElse: () => BlockType.custom),
        name: j['name'] as String,
        seconds: j['seconds'] as int,
        reps: (j['reps'] as int?) ?? 0, // routines saved before reps existed load as 0
      );
}

// One step of a running routine: a block in a certain round
class RunStep {
  const RunStep({required this.block, required this.round, required this.rounds});
  final Block block;
  final int round;
  final int rounds;
  int get seconds => block.seconds;
  bool get isRest => block.isRest;
  bool get isReps => block.isReps; // 2026-12-19

  // 2026-12-19: how long this step counts for in the overall progress bar (a reps set counts as 30 s)
  int get weight => isReps ? 30 : seconds;

  // 2026-12-19: for "Up next": the length, or "tap Done" for a reps block
  String get detail => isReps ? 'tap Done' : durationText(seconds);
}

class Routine {
  const Routine({required this.id, required this.name, required this.blocks, this.rounds = 1, this.schedule});
  final String id;
  final String name;
  final List<Block> blocks;
  final int rounds; // how many times the whole list of blocks repeats
  final RoutineSchedule? schedule; // 2026-12-20: when it reminds you (null = no reminder)

  int get totalSeconds => blocks.fold<int>(0, (sum, b) => sum + b.seconds) * rounds;

  bool get hasReps => blocks.any((b) => b.isReps); // 2026-12-19

  // 2026-12-19: the length for cards. Reps have no length, so a routine with them says "+ reps".
  String get timeText => hasReps
      ? (totalSeconds == 0 ? 'reps only' : '${durationText(totalSeconds)} + reps')
      : durationText(totalSeconds);

  // The full list the timer walks through: every block, in every round
  List<RunStep> get steps => [
        for (var r = 1; r <= rounds; r++)
          for (final b in blocks) RunStep(block: b, round: r, rounds: rounds),
      ];

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'rounds': rounds,
        'schedule': schedule?.toJson(), // 2026-12-20
        'blocks': blocks.map((b) => b.toJson()).toList(),
      };

  factory Routine.fromJson(Map<String, dynamic> j) => Routine(
        id: j['id'] as String,
        name: j['name'] as String,
        rounds: j['rounds'] as int,
        schedule: j['schedule'] == null
            ? null
            : RoutineSchedule.fromJson(j['schedule'] as Map<String, dynamic>), // 2026-12-20
        blocks: (j['blocks'] as List).map((b) => Block.fromJson(b as Map<String, dynamic>)).toList(),
      );
}

// Ready-made starting points. Pomodoro is just one of them.
class RoutinePreset {
  const RoutinePreset({
    required this.name,
    required this.icon,
    required this.items,
    required this.rounds,
    this.reps = 0, // reps given to every Reps block in the preset (0 = the block's default)
  });
  final String name;
  final IconData icon;
  final List<(BlockType, int)> items; // block type and its length in seconds
  final int rounds;
  final int reps;

  int get totalSeconds => items.fold<int>(0, (sum, e) => sum + e.$2) * rounds;

  // 2026-12-19: same idea as Routine.timeText
  String get timeText => items.any((e) => e.$1.hasReps)
      ? (totalSeconds == 0 ? 'reps only' : '${durationText(totalSeconds)} + reps')
      : durationText(totalSeconds);

  // Makes a real, editable routine (with new ids) from the preset
  Routine toRoutine() => Routine(
        id: newId(),
        name: name,
        rounds: rounds,
        blocks: [
          for (final (type, seconds) in items)
            Block(
                id: newId(),
                type: type,
                name: type.label,
                seconds: seconds,
                reps: type.hasReps ? (reps > 0 ? reps : type.defaultReps) : 0),
        ],
      );

  static const all = [
    RoutinePreset(
        name: 'Pomodoro',
        icon: Icons.timer_outlined,
        items: [(BlockType.focus, 25 * 60), (BlockType.shortBreak, 5 * 60)],
        rounds: 4),
    // 2026-12-19: was Exercise 45 s + Rest 15 s. Now: do 12 reps, tap Done, then a 15 s rest.
    RoutinePreset(
        name: 'Gym circuit',
        icon: Icons.fitness_center_rounded,
        items: [(BlockType.reps, 0), (BlockType.rest, 15)],
        rounds: 8,
        reps: 12),
    RoutinePreset(
        name: 'Deep work',
        icon: Icons.menu_book_outlined,
        items: [(BlockType.focus, 50 * 60), (BlockType.shortBreak, 10 * 60)],
        rounds: 2),
  ];
}