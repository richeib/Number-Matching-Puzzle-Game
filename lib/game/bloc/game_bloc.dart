import 'dart:math';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../models/level_config.dart';
import '../models/cell.dart';
import 'game_event.dart';
import 'game_state.dart';

class GameBloc extends Bloc<GameEvent, GameState> {
  late final Random _rng;
  late List<int> _deck; // numbers to feed Add Row

  GameBloc({required LevelConfig initialLevel})
    : super(_buildInitialState(initialLevel)) {
    _rng = Random(DateTime.now().millisecondsSinceEpoch);

    on<GameStarted>((e, emit) {
      final s = _newLevel(state.config);
      emit(s);
    });

    on<RestartLevelPressed>((e, emit) {
      emit(_newLevel(state.config));
    });

    on<AddRowPressed>((e, emit) {
      final s = state;
      if (s.filledRows >= s.config.startFilledRows + s.config.maxExtraRows)
        return;
      if (_deck.length < s.cols) return; // nothing left to add

      final newGrid = _cloneGrid(s.grid);
      final nextRowIndex =
          s.filledRows; // append directly under current filled area
      // populate a fresh row at nextRowIndex
      for (int c = 0; c < s.cols; c++) {
        newGrid[nextRowIndex][c] = newGrid[nextRowIndex][c].copyWith(
          value: _deck.removeAt(0),
          matched: false,
          selected: false,
          version: newGrid[nextRowIndex][c].version + 1,
        );
      }
      var newState = s.copyWith(
        grid: newGrid,
        filledRows: s.filledRows + 1,
        deckRemaining: _deck.length,
        selected: null,
        flash: FlashType.none,
        tick: s.tick + 1,
      );

      // Ensure board remains solvable after adding
      newState = _ensureSolvable(newState);
      emit(newState);
    });

    on<CellTapped>((e, emit) {
      final s = state;
      if (s.phase != GamePhase.playing) return;
      if (e.row >= s.filledRows) return; // taps outside filled area ignored

      final cell = s.grid[e.row][e.col];
      if (!cell.hasNumber) return;

      // ignore taps on already matched cells
      if (cell.matched) return;

      if (s.selected == null) {
        emit(_selectCell(s, cell));
      } else {
        final first = s.selected!;
        if (first.row == cell.row && first.col == cell.col) {
          // de-select same cell
          emit(
            s.copyWith(selected: null, flash: FlashType.none, tick: s.tick + 1),
          );
          return;
        }

        final valid = _isValidPair(first, cell, s);
        if (valid) {
          final newGrid = _cloneGrid(s.grid);
          final a = newGrid[first.row][first.col];
          final b = newGrid[cell.row][cell.col];
          newGrid[first.row][first.col] = a.copyWith(
            matched: true,
            selected: false,
            version: a.version + 1,
          );
          newGrid[cell.row][cell.col] = b.copyWith(
            matched: true,
            selected: false,
            version: b.version + 1,
          );

          var nextScore = s.score + 10; // basic scoring
          var nextPhase = s.phase;

          // Create intermediate state after match
          var intermediate = s.copyWith(
            grid: newGrid,
            selected: null,
            score: nextScore,
            flash: FlashType.success,
            tick: s.tick + 1,
          );

          // Ensure the board remains solvable (inject/replace if needed)
          intermediate = _ensureSolvable(intermediate);

          // Level complete when: all currently visible numbers are matched (dulled)
          final remainingUnmatched = _countUnmatched(
            intermediate.grid,
            intermediate.filledRows,
          );
          if (remainingUnmatched == 0) {
            if (intermediate.config.level == 3) {
              nextPhase = GamePhase.gameComplete;
            } else {
              nextPhase = GamePhase.levelComplete;
            }
          }

          emit(intermediate.copyWith(phase: nextPhase));
        } else {
          // invalid -> flash/shake & increase mistakes
          final updated = s.copyWith(
            selected: null,
            mistakes: s.mistakes + 1,
            flash: FlashType.error,
            tick: s.tick + 1,
          );

          // Also ensure solvable if somehow invalid plays caused dead state
          emit(_ensureSolvable(updated));
        }
      }
    });

    on<NextLevelTriggered>((e, emit) {
      final next = state.config.level == 1
          ? LevelConfig.level2()
          : state.config.level == 2
          ? LevelConfig.level3()
          : state.config; // if already level 3, keep
      emit(_newLevel(next));
    });
  }

  static GameState _buildInitialState(LevelConfig config) {
    final List<List<Cell>> grid = List.generate(
      config.rows,
      (r) =>
          List.generate(config.cols, (c) => Cell(row: r, col: c, value: null)),
    );
    return GameState(
      config: config,
      grid: grid,
      filledRows: 0,
      deckRemaining: 0,
      selected: null,
      phase: GamePhase.playing,
      score: 0,
      mistakes: 0,
      flash: FlashType.none,
      tick: 0,
    );
  }

  GameState _newLevel(LevelConfig config) {
    // Prepare deck with numbers 1..9 repeated deckRows*cols times
    final totalNums = config.deckRows * config.cols;
    _deck = List.generate(totalNums, (i) => (i % 9) + 1);
    _deck.shuffle(_rng);

    // Build empty grid then fill startFilledRows from the deck
    final List<List<Cell>> grid = List.generate(
      config.rows,
      (r) =>
          List.generate(config.cols, (c) => Cell(row: r, col: c, value: null)),
    );
    var filledRows = 0;
    for (int r = 0; r < config.startFilledRows; r++) {
      for (int c = 0; c < config.cols; c++) {
        grid[r][c] = grid[r][c].copyWith(value: _deck.removeAt(0));
      }
      filledRows++;
    }

    var state = GameState(
      config: config,
      grid: grid,
      filledRows: filledRows,
      deckRemaining: _deck.length,
      selected: null,
      phase: GamePhase.playing,
      score: 0,
      mistakes: 0,
      flash: FlashType.none,
      tick: 0,
    );

    // Ensure initial board has at least one match
    state = _ensureSolvable(state);
    return state;
  }

  List<List<Cell>> _cloneGrid(List<List<Cell>> g) => [
    for (final r in g) [for (final c in r) c],
  ];

  int _countUnmatched(List<List<Cell>> grid, int filledRows) {
    int count = 0;
    for (int r = 0; r < filledRows; r++) {
      for (final cell in grid[r]) {
        if (cell.value != null && !cell.matched) count++;
      }
    }
    return count;
  }

  GameState _selectCell(GameState s, Cell cell) {
    final newGrid = _cloneGrid(s.grid);
    newGrid[cell.row][cell.col] = cell.copyWith(
      selected: true,
      version: cell.version + 1,
    );
    return s.copyWith(
      grid: newGrid,
      selected: newGrid[cell.row][cell.col],
      flash: FlashType.none,
      tick: s.tick + 1,
    );
  }

  bool _isValidPair(Cell a, Cell b, GameState s) {
    if (a.value == null || b.value == null) return false;
    if (a.matched || b.matched) return false;

    final equal = a.value == b.value;
    final sum10 = (a.value! + b.value!) == 10;
    if (!(equal || sum10)) return false;

    // Position no longer matters (user requested free-position matching)
    return true;
  }

  // --- NEW: solvability helpers ---
  bool _hasValidMatch(GameState s) {
    final values = <int>[];
    for (int r = 0; r < s.filledRows; r++) {
      for (final cell in s.grid[r]) {
        if (cell.value != null && !cell.matched) values.add(cell.value!);
      }
    }
    for (int i = 0; i < values.length; i++) {
      for (int j = i + 1; j < values.length; j++) {
        if (_isValueMatch(values[i], values[j])) return true;
      }
    }
    return false;
  }

  bool _isValueMatch(int a, int b) => a == b || a + b == 10;

  GameState _ensureSolvable(GameState s) {
    var state = s;
    // quick check
    if (_hasValidMatch(state)) {
      return state.copyWith(deckRemaining: _deck.length);
    }

    // Count unmatched
    int unmatched = _countUnmatched(state.grid, state.filledRows);

    // Strategy:
    // 1) Try to use deck to place a number that pairs with an existing unmatched cell.
    // 2) If deck doesn't contain suitable number, or deck empty, replace a cell to create pair.
    // 3) If only 1 unmatched cell exists, we may need to turn a matched cell into unmatched to create a pair.

    // Collect unmatched cells (positions)
    final unmatchedCoords = <List<int>>[];
    for (int r = 0; r < state.filledRows; r++) {
      for (int c = 0; c < state.cols; c++) {
        final cell = state.grid[r][c];
        if (cell.value != null && !cell.matched) unmatchedCoords.add([r, c]);
      }
    }

    // If zero unmatched -> nothing to do
    if (unmatchedCoords.isEmpty)
      return state.copyWith(deckRemaining: _deck.length);

    // Attempt to create a pair using deck
    bool created = false;

    // Try each unmatched cell and look for a matcher in deck
    for (final coord in unmatchedCoords) {
      final r = coord[0];
      final c = coord[1];
      final val = state.grid[r][c].value!;
      final candidates = [val, (10 - val)];
      int foundIndex = -1;
      for (int i = 0; i < _deck.length; i++) {
        if (candidates.contains(_deck[i])) {
          foundIndex = i;
          break;
        }
      }
      if (foundIndex != -1) {
        // place this deck number into a blank cell if available, else replace a matched cell (prefer blank)
        final place = _findBlankCell(state);
        if (place != null) {
          final placeR = place[0];
          final placeC = place[1];
          final valueToPlace = _deck.removeAt(foundIndex);
          final newGrid = _cloneGrid(state.grid);
          newGrid[placeR][placeC] = newGrid[placeR][placeC].copyWith(
            value: valueToPlace,
            matched: false,
            selected: false,
            version: newGrid[placeR][placeC].version + 1,
          );
          state = state.copyWith(
            grid: newGrid,
            deckRemaining: _deck.length,
            tick: state.tick + 1,
          );
        } else {
          final valueToPlace = _deck.removeAt(foundIndex);
          // No blank cell; replace a matched cell if possible, else replace a random unmatched (shouldn't happen)
          final replaced = _replaceMatchedOrUnmatchedCell(state, valueToPlace);
          state = replaced.copyWith(
            deckRemaining: _deck.length,
            tick: state.tick + 1,
          );
        }
        created = true;
        break;
      }
    }

    if (created) {
      // verify
      if (_hasValidMatch(state)) return state;
    }

    // If deck didn't produce a pair, or deck empty, force-create by replacing a cell's value.
    // If only 1 unmatched exists, we must create one more unmatched cell by un-dulling a matched cell.

    if (unmatched == 1) {
      // pick the single unmatched
      final only = unmatchedCoords.first;
      final r = only[0];
      final c = only[1];
      final val = state.grid[r][c].value!;
      final needed = val; // make a same-number to be simple

      // find any matched cell to turn back to unmatched
      for (int rr = 0; rr < state.filledRows; rr++) {
        for (int cc = 0; cc < state.cols; cc++) {
          final cell = state.grid[rr][cc];
          if (cell.matched) {
            final newGrid = _cloneGrid(state.grid);
            newGrid[rr][cc] = newGrid[rr][cc].copyWith(
              value: needed,
              matched: false,
              selected: false,
              version: newGrid[rr][cc].version + 1,
            );
            state = state.copyWith(grid: newGrid, tick: state.tick + 1);
            return state.copyWith(deckRemaining: _deck.length);
          }
        }
      }
      // if no matched cell (shouldn't happen), fall through
    }

    // general replace: pick two unmatched coords and set one to a value that pairs
    if (unmatchedCoords.length >= 2) {
      final a = unmatchedCoords[_rng.nextInt(unmatchedCoords.length)];
      final b = unmatchedCoords[_rng.nextInt(unmatchedCoords.length)];
      if (a[0] == b[0] && a[1] == b[1]) {
        // pick different
        for (final t in unmatchedCoords)
          if (t[0] != a[0] || t[1] != a[1]) {
            b[0] = t[0];
            b[1] = t[1];
            break;
          }
      }
      final valA = state.grid[a[0]][a[1]].value!;
      final neededForA = valA; // make equal
      final newGrid = _cloneGrid(state.grid);
      newGrid[b[0]][b[1]] = newGrid[b[0]][b[1]].copyWith(
        value: neededForA,
        matched: false,
        selected: false,
        version: newGrid[b[0]][b[1]].version + 1,
      );
      state = state.copyWith(
        grid: newGrid,
        tick: state.tick + 1,
        deckRemaining: _deck.length,
      );
      return state;
    }

    return state.copyWith(deckRemaining: _deck.length);
  }

  List<int>? _findBlankCell(GameState s) {
    for (int r = 0; r < s.rows; r++) {
      for (int c = 0; c < s.cols; c++) {
        if (s.grid[r][c].value == null) return [r, c];
      }
    }
    return null;
  }

  GameState _replaceMatchedOrUnmatchedCell(GameState s, int newValue) {
    // Prefer replacing a matched cell (we'll make it unmatched)
    for (int r = 0; r < s.filledRows; r++) {
      for (int c = 0; c < s.cols; c++) {
        final cell = s.grid[r][c];
        if (cell.matched) {
          final newGrid = _cloneGrid(s.grid);
          newGrid[r][c] = newGrid[r][c].copyWith(
            value: newValue,
            matched: false,
            selected: false,
            version: newGrid[r][c].version + 1,
          );
          return s.copyWith(grid: newGrid);
        }
      }
    }
    // No matched found — replace a random unmatched (should be rare)
    final coords = <List<int>>[];
    for (int r = 0; r < s.filledRows; r++) {
      for (int c = 0; c < s.cols; c++) {
        final cell = s.grid[r][c];
        if (!cell.matched) coords.add([r, c]);
      }
    }
    if (coords.isNotEmpty) {
      final pick = coords[_rng.nextInt(coords.length)];
      final newGrid = _cloneGrid(s.grid);
      newGrid[pick[0]][pick[1]] = newGrid[pick[0]][pick[1]].copyWith(
        value: newValue,
        matched: false,
        selected: false,
        version: newGrid[pick[0]][pick[1]].version + 1,
      );
      return s.copyWith(grid: newGrid);
    }
    return s;
  }
}
