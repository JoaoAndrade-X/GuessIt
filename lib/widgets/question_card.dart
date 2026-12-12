import 'package:flutter/material.dart';

import '../models/question.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import 'ui/glass_card.dart';

class QuestionCard extends StatelessWidget {
  const QuestionCard({
    super.key,
    required this.question,
    required this.roundNumber,
    required this.isTiebreak,
  });

  final Question question;
  final int roundNumber;
  final bool isTiebreak;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      accent: isTiebreak ? AppColors.yellow : AppColors.violet,
      padding: const EdgeInsets.fromLTRB(22, 18, 22, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Pill(
              text: isTiebreak
                  ? 'Pergunta 11 • desempate'
                  : 'Pergunta $roundNumber',
              icon: isTiebreak ? Icons.bolt_rounded : Icons.help_rounded,
              color: isTiebreak ? AppColors.yellow : AppColors.violet,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            question.pergunta,
            style: AppText.title(25, weight: FontWeight.w600, height: 1.25),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (question.unidade.isNotEmpty)
                Pill(
                  text: 'em ${question.unidade}',
                  icon: Icons.straighten_rounded,
                  color: AppColors.mint,
                ),
              Text(
                '🎯 mais perto sem passar!',
                style: AppText.text(14, color: AppColors.textMuted),
              ),
              Text(
                'Respostas de 100 pra cima: vale só até 20% abaixo.',
                style: AppText.text(13, color: AppColors.textMuted),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
