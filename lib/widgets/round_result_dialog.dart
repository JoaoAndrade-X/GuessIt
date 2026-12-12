import 'package:flutter/material.dart';

import '../logic/scoring.dart';
import '../models/question.dart';
import '../models/round_result.dart';
import '../services/report_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import '../utils/number_format.dart';
import 'player_avatar.dart';
import 'ui/chunky_button.dart';
import 'ui/confetti.dart';
import 'ui/glass_card.dart';

/// Abre o diálogo de revelação com animação de entrada e confete.
Future<void> showRoundResultDialog(BuildContext context, RoundResult result) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: false,
    barrierColor: Colors.black.withValues(alpha: 0.7),
    transitionDuration: const Duration(milliseconds: 420),
    pageBuilder: (_, _, _) => Stack(
      children: [
        Center(child: RoundResultDialog(result: result)),
        if (!result.nobodyScored) const Positioned.fill(child: Confetti()),
      ],
    ),
    transitionBuilder: (_, anim, _, child) => FadeTransition(
      opacity: anim,
      child: ScaleTransition(
        scale: Tween(
          begin: 0.85,
          end: 1.0,
        ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOutBack)),
        child: child,
      ),
    ),
  );
}

/// Diálogo de revelação: resposta, curiosidade e quem pontuou.
class RoundResultDialog extends StatelessWidget {
  const RoundResultDialog({super.key, required this.result});

  final RoundResult result;

  @override
  Widget build(BuildContext context) {
    final q = result.question;
    final winners = result.winners;

    // Válidos do mais perto para o mais longe; inválidos no fim, também do
    // mais perto para o mais longe.
    final sorted = List.of(result.entries)
      ..sort((a, b) {
        if (a.valid != b.valid) return a.valid ? -1 : 1;
        final da = (q.resposta - a.guess).abs();
        final db = (q.resposta - b.guess).abs();
        return da.compareTo(db);
      });
    final minGuess = minValidGuess(q.resposta);

    return Material(
      type: MaterialType.transparency,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 480,
            maxHeight: MediaQuery.sizeOf(context).height * 0.9,
          ),
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(32),
              border: Border.all(color: AppColors.glassBorder),
              boxShadow: [
                BoxShadow(
                  color: AppColors.violet.withValues(alpha: 0.4),
                  blurRadius: 40,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(22, 22, 22, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                          child: Pill(
                            text: result.isTiebreak
                                ? 'Desempate'
                                : 'Rodada ${result.roundNumber}',
                            color: result.isTiebreak
                                ? AppColors.yellow
                                : AppColors.violet,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          q.pergunta,
                          textAlign: TextAlign.center,
                          style: AppText.text(15, color: AppColors.textMuted),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'A RESPOSTA É',
                          textAlign: TextAlign.center,
                          style: AppText.label(12),
                        ),
                        _AnimatedAnswer(value: q.resposta, unit: q.unidade),
                        if (minGuess != null)
                          Text(
                            'Valiam palpites de ${formatNumber(minGuess)} '
                            'a ${formatNumber(q.resposta)}',
                            textAlign: TextAlign.center,
                            style: AppText.text(13, color: AppColors.textMuted),
                          ),
                        if (q.curiosidade.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          GlassCard(
                            padding: const EdgeInsets.all(14),
                            radius: 18,
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  '💡',
                                  style: TextStyle(fontSize: 20),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    q.curiosidade,
                                    style: AppText.text(
                                      14,
                                      color: AppColors.textMuted,
                                      weight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 14),
                        _Verdict(result: result, winners: winners),
                        const SizedBox(height: 10),
                        for (final e in sorted)
                          _GuessRow(entry: e, answer: q.resposta),
                        const SizedBox(height: 6),
                        _ReportLink(question: q),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 8, 22, 20),
                  child: ChunkyButton(
                    label: 'Continuar',
                    icon: Icons.arrow_forward_rounded,
                    color: AppColors.pink,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Número "rolando" até a resposta.
class _AnimatedAnswer extends StatelessWidget {
  const _AnimatedAnswer({required this.value, required this.unit});
  final int value;
  final String unit;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 1100),
      curve: Curves.easeOutCubic,
      builder: (_, t, _) => Column(
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              formatNumber((value * t).round()),
              style: AppText.title(60, color: AppColors.yellow, height: 1.1),
            ),
          ),
          if (unit.isNotEmpty)
            Text(unit, style: AppText.title(20, color: AppColors.yellow)),
        ],
      ),
    );
  }
}

class _Verdict extends StatelessWidget {
  const _Verdict({required this.result, required this.winners});
  final RoundResult result;
  final List<GuessEntry> winners;

  @override
  Widget build(BuildContext context) {
    if (result.nobodyScored) {
      return GlassCard(
        accent: AppColors.danger,
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Text(
              result.allBusted ? '💥' : '🥶',
              style: const TextStyle(fontSize: 36),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    result.allBusted
                        ? 'Todo mundo estourou!'
                        : 'Ninguém acertou a faixa!',
                    style: AppText.title(20),
                  ),
                  Text(
                    'Ninguém pontua nesta rodada.',
                    style: AppText.text(14, color: AppColors.textMuted),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final names = winners.map((w) => w.playerName).join(' e ');
    return GlassCard(
      accent: AppColors.mint,
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          SizedBox(
            width: 44.0 + (winners.length - 1).clamp(0, 3) * 22,
            height: 44,
            child: Stack(
              children: [
                for (final (i, w) in winners.take(4).indexed)
                  Positioned(
                    left: i * 22.0,
                    child: PlayerAvatar(
                      name: w.playerName,
                      index: w.playerIndex,
                      ring: true,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('🏆 $names', style: AppText.title(20)),
                Text(
                  winners.length == 1
                      ? 'ganhou +1 ponto!'
                      : 'empataram e ganharam +1 ponto cada!',
                  style: AppText.text(
                    14,
                    color: AppColors.mint,
                    weight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GuessRow extends StatelessWidget {
  const _GuessRow({required this.entry, required this.answer});
  final GuessEntry entry;
  final int answer;

  @override
  Widget build(BuildContext context) {
    final e = entry;
    final diff = (answer - e.guess).abs();
    final tag = e.busted
        ? 'estourou +${formatNumber(diff)}'
        : e.tooLow
        ? 'longe demais −${formatNumber(diff)}'
        : diff == 0
        ? 'na mosca! 🎯'
        : 'faltou ${formatNumber(diff)}';

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 3),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: e.isWinner ? AppColors.mint.withValues(alpha: 0.14) : null,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          PlayerAvatar(name: e.playerName, index: e.playerIndex, radius: 16),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  e.playerName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.text(15, weight: FontWeight.w800),
                ),
                Text(
                  tag,
                  style: AppText.text(
                    12,
                    color: e.valid ? AppColors.textMuted : AppColors.danger,
                    weight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          Text(
            formatNumber(e.guess),
            style: AppText.title(
              20,
              color: e.valid ? AppColors.text : AppColors.danger,
              weight: FontWeight.w600,
            ).copyWith(decoration: e.valid ? null : TextDecoration.lineThrough),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 26,
            child: Text(
              e.isWinner
                  ? '🏆'
                  : e.busted
                  ? '💥'
                  : e.tooLow
                  ? '🥶'
                  : '',
              style: const TextStyle(fontSize: 18),
            ),
          ),
        ],
      ),
    );
  }
}

/// Aviso de conteúdo gerado por IA + denúncia sem sair do app
/// (política da Google Play para IA generativa).
class _ReportLink extends StatefulWidget {
  const _ReportLink({required this.question});
  final Question question;

  @override
  State<_ReportLink> createState() => _ReportLinkState();
}

class _ReportLinkState extends State<_ReportLink> {
  bool _sent = false;

  Future<void> _report() async {
    final reason = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('🚩 Reportar pergunta', style: AppText.title(20)),
              const SizedBox(height: 4),
              Text(
                'O que há de errado com ela?',
                style: AppText.text(14, color: AppColors.textMuted),
              ),
              const SizedBox(height: 8),
              for (final r in ReportService.reasons)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(r, style: AppText.text(16)),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context).pop(r),
                ),
            ],
          ),
        ),
      ),
    );
    if (reason == null || !mounted) return;
    setState(() => _sent = true);
    await ReportService().report(widget.question, reason);
  }

  @override
  Widget build(BuildContext context) {
    final muted = AppText.text(12, color: AppColors.textMuted);
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text('🤖 Pergunta gerada por IA: pode conter erros.', style: muted),
        if (_sent)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
            child: Text('Obrigado! Vamos revisar. 💜', style: muted),
          )
        else
          TextButton(
            onPressed: _report,
            child: Text(
              'Reportar',
              style: AppText.text(
                12,
                color: AppColors.pink,
                weight: FontWeight.w700,
              ),
            ),
          ),
      ],
    );
  }
}
