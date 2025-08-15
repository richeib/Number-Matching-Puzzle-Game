class LevelConfig {
  final int level;
  final int cols;
  final int rows; // visible grid rows
  final int startFilledRows; // initially filled with numbers
  final int
  maxExtraRows; // how many extra rows you can add beyond the initially filled rows
  final int
  deckRows; // how many rows of numbers are in the deck (consumed by Add Row)
  final bool allowDiagonal;
  final bool
  allowWrapLineEnds; // treat end-of-line and next-line-start as adjacent
  final bool
  allowLineOfSight; // allow connecting with only matched/empty cells in between
  final Duration? timeLimit; // null = no timer
  final int mistakesAllowed; // soft cap (UI feedback)

  const LevelConfig({
    required this.level,
    required this.cols,
    required this.rows,
    required this.startFilledRows,
    required this.maxExtraRows,
    required this.deckRows,
    required this.allowDiagonal,
    required this.allowWrapLineEnds,
    required this.allowLineOfSight,
    required this.timeLimit,
    required this.mistakesAllowed,
  });

  factory LevelConfig.level1() => const LevelConfig(
    level: 1,
    cols: 6,
    rows: 4,
    startFilledRows: 3,
    maxExtraRows: 3, // user requested: max 3 extra rows
    deckRows: 9,
    allowDiagonal: true,
    allowWrapLineEnds: true,
    allowLineOfSight: true, // no adjacency: use line-of-sight connections
    timeLimit: null,
    mistakesAllowed: 999,
  );

  factory LevelConfig.level2() => const LevelConfig(
    level: 2,
    cols: 7,
    rows: 4,
    startFilledRows: 4,
    maxExtraRows: 3, // user requested: max 3 extra rows
    deckRows: 12,
    allowDiagonal: true,
    allowWrapLineEnds: true,
    allowLineOfSight: true, // no adjacency: line-of-sight enabled
    timeLimit: null,
    mistakesAllowed: 8,
  );

  factory LevelConfig.level3() => const LevelConfig(
    level: 3,
    cols: 8,
    rows: 4,
    startFilledRows: 4,
    maxExtraRows: 3, // user requested: max 3 extra rows
    deckRows: 14,
    allowDiagonal: true,
    allowWrapLineEnds: true,
    allowLineOfSight: true, // no adjacency: line-of-sight enabled
    timeLimit: Duration(minutes: 3),
    mistakesAllowed: 5,
  );
}
