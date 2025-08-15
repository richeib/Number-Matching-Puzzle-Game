import 'package:flutter/material.dart';
import '../../bloc/game_state.dart';
import '../../models/cell.dart';
import 'shake_widget.dart';

class NumberCell extends StatelessWidget {
  final Cell cell;
  final GameState state;
  final VoidCallback onTap;
  const NumberCell({super.key, required this.cell, required this.state, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final isSelected = cell.selected;
    final isMatched = cell.matched;

    final borderColor = isSelected
        ? theme.colorScheme.primary
        : isMatched
            ? theme.colorScheme.outline
            : theme.colorScheme.outlineVariant;

    final bg = isMatched ? theme.colorScheme.surfaceVariant : theme.colorScheme.surface;

    final textStyle = TextStyle(
      fontWeight: FontWeight.w700,
      fontSize: 18,
      color: isMatched ? theme.colorScheme.onSurface.withOpacity(0.4) : theme.colorScheme.onSurface,
    );

    final cellBox = AnimatedScale(
      duration: const Duration(milliseconds: 140),
      scale: isMatched ? 0.96 : (isSelected ? 1.02 : 1.0),
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 180),
        opacity: isMatched ? 0.45 : 1,
        child: Container(
          margin: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: borderColor, width: isSelected ? 2 : 1),
            boxShadow: [
              if (!isMatched)
                BoxShadow(
                  blurRadius: 6,
                  spreadRadius: 0,
                  offset: const Offset(0, 1),
                  color: Colors.black.withOpacity(0.06),
                )
            ],
          ),
          child: Center(
            child: cell.value != null
                ? Text('${cell.value}', style: textStyle)
                : Icon(Icons.circle_outlined, size: 14, color: theme.colorScheme.outlineVariant),
          ),
        ),
      ),
    );

    // When last action was error, shake all cells slightly (version	ick change handled outside)
    final shouldShake = state.flash == FlashType.error && !isMatched && cell.hasNumber;

    return GestureDetector(
      onTap: onTap,
      child: shouldShake ? ShakeWidget(trigger: state.tick, child: cellBox) : cellBox,
    );
  }
}
