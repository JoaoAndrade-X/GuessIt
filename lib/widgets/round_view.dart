import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/game_controller.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import 'blocked_numbers_bar.dart';
import 'guess_input.dart';
import 'question_card.dart';
import 'round_result_dialog.dart';
import 'turn_order_list.dart';
import 'ui/chunky_button.dart';
import 'ui/glass_card.dart';

/// Layout de uma rodada; em telas largas usa duas colunas.
class RoundView extends StatelessWidget {
  const RoundView({super.key});

  Future<void> _reveal(BuildContext context) async {
    final game = context.read<GameController>();
    final result = game.revealRound();
    await showRoundResultDialog(context, result);
    game.advance();
  }

  @override
  Widget build(BuildContext context) {
    final game = context.watch<GameController>();

    final action = AnimatedSwitcher(
      duration: const Duration(milliseconds: 320),
      transitionBuilder: (child, anim) => FadeTransition(
        opacity: anim,
        child: ScaleTransition(
          scale: Tween(
            begin: 0.92,
            end: 1.0,
          ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOutBack)),
          child: child,
        ),
      ),
      child: game.allGuessed
          ? _RevealCard(
              key: const ValueKey('reveal'),
              onReveal: () => _reveal(context),
              onUndo: game.undoLastGuess,
            )
          : GuessInput(
              // recria o campo a cada novo jogador da vez
              key: ValueKey('${game.roundNumber}-${game.currentPlayerIndex}'),
            ),
    );

    final left = <Widget>[
      QuestionCard(
        question: game.currentQuestion,
        roundNumber: game.roundNumber,
        isTiebreak: game.isTiebreak,
      ),
      const SizedBox(height: 14),
      action,
    ];
    final right = <Widget>[
      BlockedNumbersBar(
        blocked: game.blockedNumbers,
        unit: game.currentQuestion.unidade,
      ),
      const SizedBox(height: 14),
      const TurnOrderList(),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 840) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 3,
                  child: ListView(
                    children: [...left, const SizedBox(height: 24)],
                  ),
                ),
                const SizedBox(width: 24),
                Expanded(
                  flex: 2,
                  child: ListView(
                    children: [...right, const SizedBox(height: 24)],
                  ),
                ),
              ],
            ),
          );
        }
        return ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [...left, const SizedBox(height: 14), ...right],
        );
      },
    );
  }
}

class _RevealCard extends StatelessWidget {
  const _RevealCard({super.key, required this.onReveal, required this.onUndo});
  final VoidCallback onReveal;
  final VoidCallback onUndo;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      accent: AppColors.yellow,
      child: Column(
        children: [
          const Text('🥁', style: TextStyle(fontSize: 52)),
          const SizedBox(height: 6),
          Text(
            'Todo mundo palpitou!',
            style: AppText.title(26),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            'Preparados pra resposta?',
            style: AppText.text(16, color: AppColors.textMuted),
          ),
          const SizedBox(height: 18),
          ChunkyButton(
            label: 'Revelar resposta',
            icon: Icons.visibility_rounded,
            color: AppColors.yellow,
            onPressed: onReveal,
          ),
          const SizedBox(height: 4),
          TextButton.icon(
            onPressed: onUndo,
            icon: const Icon(Icons.undo_rounded, color: AppColors.textMuted),
            label: Text(
              'Desfazer último palpite',
              style: AppText.text(14, color: AppColors.textMuted),
            ),
          ),
        ],
      ),
    );
  }
}
