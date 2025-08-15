import 'package:equatable/equatable.dart';

class Cell extends Equatable {
  final int row;
  final int col;
  final int? value; // null = blank slot (no number)
  final bool matched; // dulled when true
  final bool selected;
  final int version; // used to trigger animations

  const Cell({
    required this.row,
    required this.col,
    required this.value,
    this.matched = false,
    this.selected = false,
    this.version = 0,
  });

  bool get hasNumber => value != null;

  Cell copyWith({
    int? row,
    int? col,
    int? value,
    bool? matched,
    bool? selected,
    int? version,
  }) {
    return Cell(
      row: row ?? this.row,
      col: col ?? this.col,
      value: value ?? this.value,
      matched: matched ?? this.matched,
      selected: selected ?? this.selected,
      version: version ?? this.version,
    );
  }

  @override
  List<Object?> get props => [row, col, value, matched, selected, version];
}