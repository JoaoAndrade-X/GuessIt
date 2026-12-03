import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../state/game_controller.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import '../utils/number_format.dart';
import 'player_avatar.dart';
import 'ui/chunky_button.dart';
import 'ui/glass_card.dart';

/// Cartão "sua vez": campo de palpite do jogador da vez, na cor dele.
class GuessInput extends StatefulWidget {
  const GuessInput({super.key});

  @override
  State<GuessInput> createState() => _GuessInputState();
}

class _GuessInputState extends State<GuessInput> {
  final _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final game = context.read<GameController>();
    final error = game.submitGuess(parseGuess(_controller.text));
    if (error == null) {
      // Fecha o teclado: o próximo jogador abre quando tocar no campo.
      FocusManager.instance.primaryFocus?.unfocus();
      return;
    }
    HapticFeedback.heavyImpact();
    setState(() => _error = error);
  }

  @override
  Widget build(BuildContext context) {
    final game = context.watch<GameController>();
    final idx = game.currentPlayerIndex;
    if (idx == null) return const SizedBox.shrink();
    final player = game.players[idx];
    final color = PlayerAvatar.colorFor(idx);

    return GlassCard(
      accent: color,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.4, end: 1),
                duration: const Duration(milliseconds: 600),
                curve: Curves.elasticOut,
                builder: (_, s, child) =>
                    Transform.scale(scale: s, child: child),
                child: PlayerAvatar(
                  name: player.name,
                  index: idx,
                  radius: 30,
                  ring: true,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('VEZ DE', style: AppText.label(12)),
                    Text(
                      player.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.title(30),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          TextField(
            controller: _controller,
            keyboardType: const TextInputType.numberWithOptions(
              decimal: false,
              signed: true,
            ),
            inputFormatters: [
              // só inteiros: dígitos, sinal opcional e ponto de milhar
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.\-]')),
            ],
            textAlign: TextAlign.center,
            style: AppText.title(38),
            decoration: InputDecoration(
              hintText: '???',
              hintStyle: AppText.title(38, color: AppColors.textFaint),
              helperText: 'Somente números inteiros',
              suffixText: game.currentQuestion.unidade,
              suffixStyle: AppText.text(15, color: AppColors.textMuted),
              errorText: _error,
              errorMaxLines: 3,
              fillColor: Colors.black.withValues(alpha: 0.22),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide: BorderSide(color: color, width: 2.5),
              ),
            ),
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
            onSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: 16),
          ChunkyButton(
            label: 'Confirmar palpite',
            icon: Icons.check_rounded,
            color: color,
            onPressed: _submit,
          ),
          if (game.blockedNumbers.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: TextButton.icon(
                onPressed: game.undoLastGuess,
                icon: const Icon(
                  Icons.undo_rounded,
                  color: AppColors.textMuted,
                ),
                label: Text(
                  'Desfazer último palpite',
                  style: AppText.text(14, color: AppColors.textMuted),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
