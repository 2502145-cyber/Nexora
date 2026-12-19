// 2026-12-19: new file. Everything in Nexora's routines is a block.
// A Block is one timed step, a Routine is an ordered list of blocks repeated for some rounds.
import 'package:flutter/material.dart';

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
  focus('Focus', Icons.timer_outlined, 25 * 60, false),
  shortBreak('Break', Icons.coffee_outlined, 5 * 60, true),
  longBreak('Long break', Icons.spa_outlined, 15 * 60, true),
  exercise('Exercise', Icons.fitness_center_rounded, 45, false),
  rest('Rest', Icons.pause_circle_outline_rounded, 15, true),
  stretch('Stretch', Icons.self_improvement_rounded, 2 * 60, true),
  custom('Custom', Icons.edit_outlined, 10 * 60, false);

  const BlockType(this.label, this.icon, this.defaultSeconds, this.isRest);
  final String label;
  final IconData icon;
  final int defaultSeconds;
  final bool isRest; // rest blocks can be skipped while running, work blocks cannot
}

class Block {
  const Block({required this.id, required this.type, required this.name, required this.seconds});
  final String id;
  final BlockType type;
  final String name;
  final int seconds;

  bool get isRest => type.isRest;

  // A fresh block of this type with its default name and length
  factory Block.fromType(BlockType t) =>
      Block(id: newId(), type: t, name: t.label, seconds: t.defaultSeconds);

  // Blocks never change once made. Editing makes a new copy.
  Block copyWith({String? name, int? seconds}) =>
      Block(id: id, type: type, name: name ?? this.name, seconds: seconds ?? this.seconds);

  Map<String, dynamic> toJson() => {'id': id, 'type': type.name, 'name': name, 'seconds': seconds};

  factory Block.fromJson(Map<String, dynamic> j) => Block(
        id: j['id'] as String,
        type: BlockType.values.firstWhere((t) => t.name == j['type'], orElse: () => BlockType.custom),
        name: j['name'] as String,
        seconds: j['seconds'] as int,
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
}

class Routine {
  const Routine({required this.id, required this.name, required this.blocks, this.rounds = 1});
  final String id;
  final String name;
  final List<Block> blocks;
  final int rounds; // how many times the whole list of blocks repeats

  int get totalSeconds => blocks.fold<int>(0, (sum, b) => sum + b.seconds) * rounds;

  // The full list the timer walks through: every block, in every round
  List<RunStep> get steps => [
        for (var r = 1; r <= rounds; r++)
          for (final b in blocks) RunStep(block: b, round: r, rounds: rounds),
      ];

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'rounds': rounds,
        'blocks': blocks.map((b) => b.toJson()).toList(),
      };

  factory Routine.fromJson(Map<String, dynamic> j) => Routine(
        id: j['id'] as String,
        name: j['name'] as String,
        rounds: j['rounds'] as int,
        blocks: (j['blocks'] as List).map((b) => Block.fromJson(b as Map<String, dynamic>)).toList(),
      );
}

// Ready-made starting points. Pomodoro is just one of them.
class RoutinePreset {
  const RoutinePreset(
      {required this.name, required this.icon, required this.items, required this.rounds});
  final String name;
  final IconData icon;
  final List<(BlockType, int)> items; // block type and its length in seconds
  final int rounds;

  int get totalSeconds => items.fold<int>(0, (sum, e) => sum + e.$2) * rounds;

  // Makes a real, editable routine (with new ids) from the preset
  Routine toRoutine() => Routine(
        id: newId(),
        name: name,
        rounds: rounds,
        blocks: [
          for (final (type, seconds) in items)
            Block(id: newId(), type: type, name: type.label, seconds: seconds),
        ],
      );

  static const all = [
    RoutinePreset(
        name: 'Pomodoro',
        icon: Icons.timer_outlined,
        items: [(BlockType.focus, 25 * 60), (BlockType.shortBreak, 5 * 60)],
        rounds: 4),
    RoutinePreset(
        name: 'Gym circuit',
        icon: Icons.fitness_center_rounded,
        items: [(BlockType.exercise, 45), (BlockType.rest, 15)],
        rounds: 8),
    RoutinePreset(
        name: 'Deep work',
        icon: Icons.menu_book_outlined,
        items: [(BlockType.focus, 50 * 60), (BlockType.shortBreak, 10 * 60)],
        rounds: 2),
  ];
}