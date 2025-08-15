import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:number_match_game/game/ui/screens/game_completion.dart';
import 'package:number_match_game/game/ui/screens/game_over_screen.dart';
import '../../bloc/game_bloc.dart';
import '../../bloc/game_event.dart';
import '../../bloc/game_state.dart';
import '../widgets/number_cell.dart';

class GamePage extends StatelessWidget {
  const GamePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: BlocBuilder<GameBloc, GameState>(
          buildWhen: (p, c) =>
              p.config.level != c.config.level || p.score != c.score,
          builder: (context, state) {
            return Row(
              children: [
                Text('Level ${state.config.level}'),
                const SizedBox(width: 12),
                const Icon(Icons.stars, size: 18),
                const SizedBox(width: 4),
                Text('${state.score}'),
                const Spacer(),
                IconButton(
                  tooltip: 'Restart Level',
                  onPressed: () =>
                      context.read<GameBloc>().add(RestartLevelPressed()),
                  icon: const Icon(Icons.refresh),
                ),
              ],
            );
          },
        ),
      ),
      body: SafeArea(
        child: BlocConsumer<GameBloc, GameState>(
          listenWhen: (p, c) => p.phase != c.phase,
          listener: (context, state) {
            if (state.phase == GamePhase.levelComplete) {
              Future.delayed(
                const Duration(milliseconds: 600),
                () => context.read<GameBloc>().add(NextLevelTriggered()),
              );
            }
            if (state.phase == GamePhase.gameComplete) {
              Future.delayed(const Duration(milliseconds: 600), () {
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute(builder: (_) => const GameCompleteScreen()),
                );
              });
            }
          },

          builder: (context, state) {
            return Column(
              children: [
                _TopBar(state: state),
                Expanded(
                  child: Center(
                    child: AspectRatio(
                      aspectRatio: state.cols / state.rows,
                      child: _Grid(state: state),
                    ),
                  ),
                ),
                _BottomBar(state: state),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  final GameState state;
  const _TopBar({required this.state});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // Decide icon and colors
    IconData iconData;
    Color circleColor;
    Color iconColor;

    if (state.flash == FlashType.success) {
      iconData = Icons.check;
      circleColor = Colors.green.withOpacity(0.2);
      iconColor = Colors.green;
    } else if (state.flash == FlashType.error) {
      iconData = Icons.flag;
      circleColor = Colors.red.withOpacity(0.2);
      iconColor = Colors.red;
    } else {
      iconData = Icons.gamepad;
      circleColor = Colors.grey.withOpacity(0.2);
      iconColor = Colors.grey;
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: circleColor,
            radius: 18, // Increase to make it bigger
            child: Icon(
              iconData,
              color: iconColor,
              size: 32, // Increase icon size
            ),
          ),
          const SizedBox(width: 8),
          Text(
            state.phase == GamePhase.playing
                ? 'Find pairs that are equal or sum to 10'
                : state.phase == GamePhase.levelComplete
                ? 'Level ${state.config.level} complete!'
                : 'Game complete!',
            style: theme.textTheme.bodyMedium,
          ),
          const Spacer(),
          if (state.config.timeLimit != null)
            _TimerBadge(
              limit: const Duration(minutes: 2), // 2-minute limit
            ),
        ],
      ),
    );
  }
}

class _TimerBadge extends StatefulWidget {
  final Duration limit;
  const _TimerBadge({required this.limit});

  @override
  State<_TimerBadge> createState() => _TimerBadgeState();
}

class _TimerBadgeState extends State<_TimerBadge> {
  late int _remaining;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _remaining = widget.limit.inSeconds;

    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        _remaining--;
        if (_remaining <= 0) {
          _timer?.cancel();
          _goToGameOver();
        }
      });
    });
  }

  void _goToGameOver() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const GameOverScreen()),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final m = (_remaining ~/ 60).toString().padLeft(2, '0');
    final s = (_remaining % 60).toString().padLeft(2, '0');
    return Chip(label: Text('$m:$s'));
  }
}

class _Grid extends StatelessWidget {
  final GameState state;
  const _Grid({required this.state});

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<GameBloc>();
    return GridView.builder(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(8),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: state.cols,
        mainAxisSpacing: 0,
        crossAxisSpacing: 0,
        childAspectRatio: 1,
      ),
      itemCount: state.rows * state.cols,
      itemBuilder: (context, index) {
        final r = index ~/ state.cols;
        final c = index % state.cols;
        final cell = state.grid[r][c];
        return NumberCell(
          cell: cell,
          state: state,
          onTap: () => bloc.add(CellTapped(r, c)),
        );
      },
    );
  }
}

class _BottomBar extends StatelessWidget {
  final GameState state;
  const _BottomBar({required this.state});

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<GameBloc>();
    final canAdd =
        state.deckRemaining >= state.cols &&
        state.filledRows <
            state.config.startFilledRows + state.config.maxExtraRows &&
        state.phase == GamePhase.playing;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Row(
        children: [
          FilledButton.icon(
            onPressed: canAdd ? () => bloc.add(AddRowPressed()) : null,
            icon: const Icon(Icons.add),
            label: const Text('Add Row'),
          ),
          const SizedBox(width: 12),
          Text('${state.deckRemaining ~/ state.cols} rows left'),
          const Spacer(),
          if (state.phase == GamePhase.levelComplete)
            FilledButton(
              onPressed: () => bloc.add(NextLevelTriggered()),
              child: const Text('Next Level'),
            ),
          if (state.phase == GamePhase.gameComplete)
            FilledButton(
              onPressed: () => bloc.add(RestartLevelPressed()),
              child: const Text('Restart'),
            ),
        ],
      ),
    );
  }
}
