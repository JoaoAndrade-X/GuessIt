import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/champion_result.dart';
import '../models/player.dart';
import '../state/game_controller.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import '../widgets/player_avatar.dart';
import '../widgets/ui/chunky_button.dart';
import '../widgets/ui/confetti.dart';
import '../widgets/ui/glass_card.dart';

/// Placar final: pódio + campeão, ou chamada para o desempate.
class ScoreboardView extends StatelessWidget {
  const ScoreboardView({super.key});

  @override
  Widget build(BuildContext context) {
    final game = context.watch<GameController>();
    final players = game.players;
    final ranking = game.ranking;
    final isTie = game.phase == GamePhase.tieDetected;
    final champion = game.champion;
    final highlight = isTie
        ? game.tiedLeaders
        : (champion?.champions ?? const []);
    final positions = [
      for (var i = 0; i < ranking.length; i++) _position(ranking, players, i),
    ];

    return Stack(
      children: [
        ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (isTie)
                      _TieBanner(game: game)
                    else if (champion != null)
                      _ChampionBanner(players: players, result: champion),
                    const SizedBox(height: 20),
                    _Podium(
                      players: players,
                      ranking: ranking,
                      positions: positions,
                    ),
                    const SizedBox(height: 16),
                    GlassCard(
                      padding: const EdgeInsets.fromLTRB(14, 16, 14, 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(left: 6, bottom: 6),
                            child: Text(
                              '📋  CLASSIFICAÇÃO',
                              style: AppText.label(12),
                            ),
                          ),
                          for (final (pos, idx) in ranking.indexed)
                            _RankRow(
                              position: positions[pos],
                              index: idx,
                              player: players[idx],
                              highlighted: highlight.contains(idx),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    if (!isTie)
                      ChunkyButton(
                        label: 'Jogar de novo',
                        icon: Icons.replay_rounded,
                        color: AppColors.pink,
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
        if (!isTie &&
            champion != null &&
            champion.decision != ChampionDecision.technicalDraw)
          const Positioned.fill(
            child: Confetti(count: 140, duration: Duration(seconds: 5)),
          ),
      ],
    );
  }

  /// Posição com empates compartilhando o número (1, 1, 3…).
  static int _position(List<int> ranking, List<Player> players, int pos) {
    var p = pos;
    while (p > 0 &&
        players[ranking[p - 1]].score == players[ranking[pos]].score) {
      p--;
    }
    return p + 1;
  }
}

class _TieBanner extends StatelessWidget {
  const _TieBanner({required this.game});
  final GameController game;

  @override
  Widget build(BuildContext context) {
    final tied = game.tiedLeaders;
    return GlassCard(
      accent: AppColors.yellow,
      padding: const EdgeInsets.all(22),
      child: Column(
        children: [
          Text('⚖️', style: AppText.text(48)),
          Text(
            'EMPATE NO TOPO!',
            textAlign: TextAlign.center,
            style: AppText.title(30),
          ),
          const SizedBox(height: 14),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final (i, idx) in tied.indexed) ...[
                if (i > 0)
                  Text('VS', style: AppText.title(18, color: AppColors.yellow)),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    PlayerAvatar(
                      name: game.players[idx].name,
                      index: idx,
                      radius: 28,
                      ring: true,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      game.players[idx].name,
                      style: AppText.text(14, weight: FontWeight.w800),
                    ),
                  ],
                ),
              ],
            ],
          ),
          const SizedBox(height: 14),
          Text(
            'Todos com ${game.players[tied.first].score} pontos. Só vocês '
            'respondem a pergunta 11. Se todo mundo estourar, ganha quem '
            'pontuou mais recentemente.',
            textAlign: TextAlign.center,
            style: AppText.text(15, color: AppColors.textMuted),
          ),
          const SizedBox(height: 18),
          ChunkyButton(
            label: 'Jogar desempate',
            icon: Icons.bolt_rounded,
            color: AppColors.yellow,
            onPressed: game.startTiebreak,
          ),
        ],
      ),
    );
  }
}

class _ChampionBanner extends StatelessWidget {
  const _ChampionBanner({required this.players, required this.result});
  final List<Player> players;
  final ChampionResult result;

  String _explanation() {
    final champs = result.champions.map((i) => players[i]).toList();
    switch (result.decision) {
      case ChampionDecision.regular:
        return 'Maior pontuação após ${GameController.regularRounds} rodadas.';
      case ChampionDecision.tiebreakQuestion:
        return 'Venceu a pergunta de desempate chegando mais perto sem estourar!';
      case ChampionDecision.lastScoredRound:
        final r = champs.first.ultimaRodadaPontuada;
        return 'Todos estouraram no desempate. Venceu quem pontuou mais '
            'recentemente${r == null ? '' : ' (rodada $r)'}.';
      case ChampionDecision.accumulatedDifference:
        return 'Todos estouraram no desempate e a última rodada pontuada foi '
            'a mesma. Venceu pela menor diferença acumulada nas 10 rodadas.';
      case ChampionDecision.technicalDraw:
        return 'Empate técnico: igualdade em todos os critérios de desempate.';
    }
  }

  @override
  Widget build(BuildContext context) {
    final draw = result.decision == ChampionDecision.technicalDraw;
    final names = result.champions.map((i) => players[i].name).join(' e ');
    return Column(
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 900),
          curve: Curves.elasticOut,
          builder: (_, s, child) => Transform.scale(scale: s, child: child),
          child: Text(draw ? '🤝' : '👑', style: AppText.text(64)),
        ),
        Text(
          draw ? 'EMPATE TÉCNICO' : 'CAMPEÃO',
          style: AppText.label(14, color: AppColors.yellow),
        ),
        const SizedBox(height: 4),
        ShaderMask(
          shaderCallback: (r) =>
              const LinearGradient(colors: [AppColors.yellow, AppColors.pink])
                  .createShader(r),
          child: Text(
            names,
            textAlign: TextAlign.center,
            style: AppText.title(44, color: Colors.white),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          _explanation(),
          textAlign: TextAlign.center,
          style: AppText.text(15, color: AppColors.textMuted),
        ),
      ],
    );
  }
}

/// Pódio dos 3 primeiros (2º, 1º, 3º).
class _Podium extends StatelessWidget {
  const _Podium({
    required this.players,
    required this.ranking,
    required this.positions,
  });

  final List<Player> players;
  final List<int> ranking;
  final List<int> positions;

  @override
  Widget build(BuildContext context) {
    final top = ranking.take(3).toList();
    // ordem visual: 2º, 1º, 3º
    final order = [if (top.length > 1) 1, 0, if (top.length > 2) 2];
    // altura e cor seguem a posição (empatados ficam no mesmo nível)
    const heights = [120.0, 90.0, 66.0];
    const colors = [AppColors.yellow, Color(0xFFC9D3E6), AppColors.orange];
    int tier(int slot) => (positions[slot] - 1).clamp(0, 2);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final slot in order)
          Expanded(
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: Duration(milliseconds: 600 + slot * 200),
              curve: Curves.easeOutBack,
              builder: (_, t, child) => Transform.translate(
                offset: Offset(0, 40 * (1 - t)),
                child: Opacity(opacity: t.clamp(0, 1), child: child),
              ),
              child: Column(
                children: [
                  PlayerAvatar(
                    name: players[top[slot]].name,
                    index: top[slot],
                    radius: tier(slot) == 0 ? 32 : 26,
                    ring: tier(slot) == 0,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    players[top[slot]].name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.text(15, weight: FontWeight.w800),
                  ),
                  Text(
                    '${players[top[slot]].score} pts',
                    style: AppText.text(13, color: AppColors.textMuted),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    height: heights[tier(slot)],
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    alignment: Alignment.topCenter,
                    padding: const EdgeInsets.only(top: 10),
                    decoration: BoxDecoration(
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(18),
                      ),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          colors[tier(slot)].withValues(alpha: 0.85),
                          colors[tier(slot)].withValues(alpha: 0.25),
                        ],
                      ),
                    ),
                    child: Text(
                      '${positions[slot]}º',
                      style: AppText.title(28, color: AppColors.ink),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _RankRow extends StatelessWidget {
  const _RankRow({
    required this.position,
    required this.index,
    required this.player,
    required this.highlighted,
  });

  final int position;
  final int index;
  final Player player;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final last = player.ultimaRodadaPontuada;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 3),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: highlighted ? AppColors.yellow.withValues(alpha: 0.12) : null,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 34,
            child: Text(
              '$positionº',
              style: AppText.title(
                18,
                color: highlighted ? AppColors.yellow : AppColors.textMuted,
              ),
            ),
          ),
          PlayerAvatar(name: player.name, index: index, radius: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  player.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.text(16, weight: FontWeight.w800),
                ),
                Text(
                  last == null
                      ? 'não pontuou'
                      : 'pontuou por último na rodada $last',
                  style: AppText.text(12, color: AppColors.textFaint),
                ),
              ],
            ),
          ),
          Text(
            '${player.score}',
            style: AppText.title(
              26,
              color: highlighted ? AppColors.yellow : AppColors.text,
            ),
          ),
          Text(' pts', style: AppText.text(13, color: AppColors.textMuted)),
        ],
      ),
    );
  }
}
