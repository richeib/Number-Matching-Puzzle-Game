import 'package:equatable/equatable.dart';

abstract class GameEvent extends Equatable {
  @override
  List<Object?> get props => [];
}

class GameStarted extends GameEvent {}

class CellTapped extends GameEvent {
  final int row;
  final int col;
  CellTapped(this.row, this.col);
  @override
  List<Object?> get props => [row, col];
}

class AddRowPressed extends GameEvent {}

class NextLevelTriggered extends GameEvent {}

class RestartLevelPressed extends GameEvent {}