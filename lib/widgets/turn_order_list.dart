import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/game_controller.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import '../utils/number_format.dart';
import 'player_avatar.dart';
import 'ui/glass_card.dart';

/// Ordem de palpite da rodada, status de cada jogador e o placar.
class TurnOrderList extends StatelessWidget {
  const TurnOrderList({super.key});

  @override
  Widget build(BuildContext context) {
    final game = context.watch<GameController>();
    final current = game.currentPlayerIndex;

    return GlassCard(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('🔁  ORDEM DA RODADA', style: AppText.label(12)),
          const SizedBox(height: 8),
          for (final (pos, idx) in game.turnOrder.indexed)
            _Row(
              position: pos + 1,
              index: idx,
              name: game.players[idx].name,
              score: game.players[idx].score,
              guess: game.guessOf(idx),
              isCurrent: idx == current,
            ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.position,
    required this.index,
    required this.name,
    required this.score,
    required this.guess,
    required this.isCurrent,
  });

  final int position;
  final int index;
  final String name;
  final int score;
  final int? guess;
  final bool isCurrent;

  @override
  Widget build(BuildContext context) {
    final color = PlayerAvatar.colorFor(index);

    final Widget status;
    if (guess != null) {
      status = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.check_circle_rounded,
            color: AppColors.mint,
            size: 18,
          ),
          const SizedBox(width: 4),
          Text(
            formatNumber(guess!),
            style: AppText.title(16, weight: FontWeight.w600),
          ),
        ],
      );
    } else if (isCurrent) {
      status = Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(99),
        ),
        child: Text(
          'AGORA',
          style: AppText.label(11, color: AppColors.onColor(color)),
        ),
      );
    } else {
      status = Text('⏳', style: AppText.text(16));
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      margin: const EdgeInsets.symmetric(vertical: 3),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: isCurrent ? color.withValues(alpha: 0.18) : Colors.transparent,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 22,
            child: Text(
              '$position',
              style: AppText.title(15, color: AppColors.textFaint),
            ),
          ),
          PlayerAvatar(name: name, index: index, radius: 17),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.text(
                    16,
                    weight: isCurrent ? FontWeight.w900 : FontWeight.w700,
                  ),
                ),
                Text(
                  '⭐ $score pt${score == 1 ? '' : 's'}',
                  style: AppText.text(12, color: AppColors.textMuted),
                ),
              ],
            ),
          ),
          status,
        ],
      ),
    );
  }
}
