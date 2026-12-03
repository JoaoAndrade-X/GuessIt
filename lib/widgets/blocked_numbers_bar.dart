import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import '../utils/number_format.dart';
import 'player_avatar.dart';
import 'ui/glass_card.dart';

/// Números já escolhidos (bloqueados) na rodada, com o dono de cada um.
class BlockedNumbersBar extends StatelessWidget {
  const BlockedNumbersBar({
    super.key,
    required this.blocked,
    required this.unit,
  });

  /// índice do jogador → palpite
  final Map<int, int> blocked;
  final String unit;

  @override
  Widget build(BuildContext context) {
    final entries = blocked.entries.toList()
      ..sort((a, b) => a.value.compareTo(b.value));
    return GlassCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('🚫  NÚMEROS JÁ ESCOLHIDOS', style: AppText.label(12)),
          const SizedBox(height: 12),
          if (entries.isEmpty)
            Text(
              'Nenhum ainda, todos os números estão livres.',
              style: AppText.text(15, color: AppColors.textFaint),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final e in entries)
                  Container(
                    padding: const EdgeInsets.fromLTRB(6, 5, 14, 5),
                    decoration: BoxDecoration(
                      color: PlayerAvatar.colorFor(e.key)
                          .withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(
                        color: PlayerAvatar.colorFor(e.key),
                        width: 1.5,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          PlayerAvatar.emojiFor(e.key),
                          style: const TextStyle(fontSize: 18),
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            formatWithUnit(e.value, unit),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.title(17, weight: FontWeight.w600)
                                .copyWith(
                                  decoration: TextDecoration.lineThrough,
                                  decorationThickness: 2,
                                ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
