import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/mock_question_service.dart';
import '../services/question_service_factory.dart';
import '../state/game_controller.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import '../widgets/centered_content.dart';
import '../widgets/round_view.dart';
import '../widgets/ui/chunky_button.dart';
import '../widgets/ui/glass_card.dart';
import '../widgets/ui/party_background.dart';
import 'scoreboard_view.dart';

/// Tela da partida: carrega perguntas, conduz rodadas e mostra o placar.
class GameScreen extends StatelessWidget {
  const GameScreen({
    super.key,
    required this.playerNames,
    required this.useMock,
  });

  final List<String> playerNames;
  final bool useMock;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => GameController(
        playerNames: playerNames,
        service: createQuestionService(useMock: useMock),
      )..loadQuestions(),
      child: const _GameScaffold(),
    );
  }
}

class _GameScaffold extends StatelessWidget {
  const _GameScaffold();

  bool _inProgress(GamePhase p) =>
      p == GamePhase.guessing ||
      p == GamePhase.revealed ||
      p == GamePhase.tieDetected;

  Future<bool> _confirmLeave(BuildContext context) async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        title: Text('Abandonar partida? 😱', style: AppText.title(24)),
        content: Text(
          'O placar desta partida será perdido.',
          style: AppText.text(16, color: AppColors.textMuted),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        actions: [
          Row(
            children: [
              Expanded(
                child: ChunkyButton(
                  label: 'Ficar',
                  color: AppColors.mint,
                  height: 52,
                  fontSize: 18,
                  onPressed: () => Navigator.pop(ctx, false),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ChunkyButton(
                  label: 'Sair',
                  color: AppColors.danger,
                  height: 52,
                  fontSize: 18,
                  onPressed: () => Navigator.pop(ctx, true),
                ),
              ),
            ],
          ),
        ],
      ),
    );
    return leave ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final game = context.watch<GameController>();
    final phase = game.phase;

    final Widget body = switch (phase) {
      GamePhase.loading => _LoadingView(status: game.loadingStatus),
      GamePhase.error => _ErrorView(game: game),
      GamePhase.guessing || GamePhase.revealed => const RoundView(),
      GamePhase.tieDetected || GamePhase.finished => const ScoreboardView(),
    };

    return PopScope(
      canPop: !_inProgress(phase),
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final navigator = Navigator.of(context);
        if (await _confirmLeave(context)) navigator.pop();
      },
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: PartyBackground(
          child: SafeArea(
            child: CenteredContent(
              child: Column(
                children: [
                  _TopBar(game: game),
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 350),
                      child: KeyedSubtree(
                        key: ValueKey(
                          phase == GamePhase.revealed
                              ? GamePhase.guessing
                              : phase,
                        ),
                        child: body,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.game});
  final GameController game;

  @override
  Widget build(BuildContext context) {
    final phase = game.phase;
    final playing = phase == GamePhase.guessing || phase == GamePhase.revealed;

    final String title = switch (phase) {
      GamePhase.loading || GamePhase.error => 'Preparando…',
      GamePhase.guessing || GamePhase.revealed =>
        game.isTiebreak ? 'Desempate!' : 'Rodada ${game.roundNumber}',
      GamePhase.tieDetected => 'Empatou!',
      GamePhase.finished => 'Fim de jogo',
    };

    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 16, 4),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'Sair',
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(Icons.close_rounded),
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.title(24),
                ),
              ),
              if (playing && !game.isTiebreak)
                Text(
                  '  /${GameController.regularRounds}',
                  style: AppText.title(18, color: AppColors.textFaint),
                ),
            ],
          ),
          if (playing)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 0, 6),
              child: _RoundDots(game: game),
            ),
        ],
      ),
    );
  }
}

/// 10 bolinhas de progresso + raio do desempate.
class _RoundDots extends StatelessWidget {
  const _RoundDots({required this.game});
  final GameController game;

  @override
  Widget build(BuildContext context) {
    final current = game.roundNumber;
    return Row(
      children: [
        for (var r = 1; r <= GameController.regularRounds; r++)
          Expanded(
            flex: r == current ? 3 : 1,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              height: 8,
              margin: const EdgeInsets.symmetric(horizontal: 2),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                color: r < current
                    ? AppColors.mint
                    : r == current
                    ? AppColors.pink
                    : AppColors.glassStrong,
              ),
            ),
          ),
        const SizedBox(width: 6),
        Icon(
          Icons.bolt_rounded,
          size: 20,
          color: game.isTiebreak ? AppColors.yellow : AppColors.textFaint,
        ),
      ],
    );
  }
}

class _LoadingView extends StatefulWidget {
  const _LoadingView({this.status});

  /// Aviso de nova tentativa, exibido abaixo das frases.
  final String? status;

  @override
  State<_LoadingView> createState() => _LoadingViewState();
}

class _LoadingViewState extends State<_LoadingView>
    with SingleTickerProviderStateMixin {
  static const _phrases = [
    'Consultando os universitários…',
    'Contando os ossos do corpo humano…',
    'Medindo o Everest de novo…',
    'Arredondando tudo pra número inteiro…',
    'Escondendo a pergunta do desempate…',
  ];

  late final AnimationController _bounce = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat();
  late final Timer _timer;
  int _phrase = 0;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 2200), (_) {
      setState(() => _phrase = (_phrase + 1) % _phrases.length);
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    _bounce.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const emojis = ['🎲', '🤔', '🎯'];
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedBuilder(
              animation: _bounce,
              builder: (context, _) => Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < emojis.length; i++)
                    Transform.translate(
                      offset: Offset(
                        0,
                        -18 *
                            math.max(
                              0,
                              math.sin(
                                (_bounce.value - i * 0.15) * 2 * math.pi,
                              ),
                            ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Text(
                          emojis[i],
                          style: const TextStyle(fontSize: 48),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 28),
            Text(
              'Gerando as perguntas',
              style: AppText.title(28),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: Text(
                _phrases[_phrase],
                key: ValueKey(_phrase),
                textAlign: TextAlign.center,
                style: AppText.text(16, color: AppColors.textMuted),
              ),
            ),
            if (widget.status != null) ...[
              const SizedBox(height: 20),
              GlassCard(
                accent: AppColors.yellow,
                radius: 18,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.hourglass_top_rounded,
                      color: AppColors.yellow,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Text(
                        widget.status!,
                        style: AppText.text(15, weight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.game});
  final GameController game;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('😵', style: TextStyle(fontSize: 72)),
              const SizedBox(height: 12),
              Text(
                'Ops! Deu ruim nas perguntas',
                style: AppText.title(26),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              GlassCard(
                accent: AppColors.danger,
                child: Text(
                  game.errorMessage ?? 'Erro desconhecido.',
                  style: AppText.text(16),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 24),
              ChunkyButton(
                label: 'Tentar de novo',
                icon: Icons.refresh_rounded,
                color: AppColors.pink,
                onPressed: () => game.loadQuestions(),
              ),
              if (game.errorSuggestsMock) ...[
                const SizedBox(height: 12),
                ChunkyButton(
                  label: 'Usar perguntas de teste',
                  icon: Icons.science_rounded,
                  color: AppColors.sky,
                  onPressed: () =>
                      game.loadQuestions(service: MockQuestionService()),
                ),
              ],
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(
                  'Voltar ao início',
                  style: AppText.text(16, color: AppColors.textMuted),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
