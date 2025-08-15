import 'package:equatable/equatable.dart';
import '../models/cell.dart';
import '../models/level_config.dart';

enum GamePhase {
  playing,
  levelComplete,
  gameComplete,

}

enum FlashType { none, success, error }

class GameState extends Equatable {
  final LevelConfig config;
  final List<List<Cell>> grid; // size = rows x cols
  final int
  filledRows; // how many top rows currently contain numbers (others blank)
  final int deckRemaining; // how many numbers left in deck
  final Cell? selected;
  final GamePhase phase;
  final int score;
  final int mistakes;
  final FlashType flash; // transient UI signal (success/error) on last action
  final int tick; // increments to force per-cell animation updates

  const GameState({
    required this.config,
    required this.grid,
    required this.filledRows,
    required this.deckRemaining,
    required this.selected,
    required this.phase,
    required this.score,
    required this.mistakes,
    required this.flash,
    required this.tick,
  });

  int get rows => config.rows;
  int get cols => config.cols;

  int get unmatchedCount {
    int c = 0;
    for (final r in grid) {
      for (final cell in r) {
        if (cell.value != null && !cell.matched) c++;
      }
    }
    return c;
  }

  GameState copyWith({
    LevelConfig? config,
    List<List<Cell>>? grid,
    int? filledRows,
    int? deckRemaining,
    Cell? selected,
    GamePhase? phase,
    int? score,
    int? mistakes,
    FlashType? flash,
    int? tick,
  }) {
    return GameState(
      config: config ?? this.config,
      grid: grid ?? this.grid,
      filledRows: filledRows ?? this.filledRows,
      deckRemaining: deckRemaining ?? this.deckRemaining,
      selected: selected,
      phase: phase ?? this.phase,
      score: score ?? this.score,
      mistakes: mistakes ?? this.mistakes,
      flash: flash ?? this.flash,
      tick: tick ?? this.tick,
    );
  }

  @override
  List<Object?> get props => [
    config,
    grid,
    filledRows,
    deckRemaining,
    selected,
    phase,
    score,
    mistakes,
    flash,
    tick,
  ];
}
