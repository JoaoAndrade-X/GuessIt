import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guessit/screens/game_screen.dart';
import 'package:guessit/screens/lobby_screen.dart';
import 'package:guessit/services/player_storage.dart';
import 'package:guessit/state/game_controller.dart';
import 'package:guessit/state/lobby_controller.dart';
import 'package:guessit/theme/app_theme.dart';
import 'package:guessit/widgets/round_view.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Overflows lançam erro no teste: garante que a tela inicial cabe em
/// celulares pequenos mesmo com o teclado aberto.
void main() {
  for (final (size, keyboard) in [
    (const Size(320, 568), 0.0),
    (const Size(320, 568), 300.0),
    (const Size(392, 820), 330.0),
    (const Size(1280, 800), 0.0),
  ]) {
    testWidgets('lobby sem overflow em $size, teclado $keyboard', (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = size;
      t.view.viewInsets = FakeViewPadding(bottom: keyboard);
      addTearDown(t.view.reset);

      SharedPreferences.setMockInitialValues({
        'last_players': ['Ana', 'Beto', 'Carla', 'Daniel', 'Eduarda'],
      });
      final prefs = await SharedPreferences.getInstance();
      await t.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => LobbyController(PlayerStorage(prefs)),
          child: MaterialApp(theme: buildAppTheme(), home: const LobbyScreen()),
        ),
      );
      await t.pump(const Duration(milliseconds: 300));
      expect(t.takeException(), isNull);
      expect(find.text('JOGAR!'), findsOneWidget);
    });
  }

  testWidgets('partida inteira sem overflow em celular pequeno', (t) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(320, 568);
    addTearDown(t.view.reset);

    Future<void> frames(int ms) async {
      for (var i = 0; i < ms ~/ 50; i++) {
        await t.pump(const Duration(milliseconds: 50));
      }
      expect(t.takeException(), isNull);
    }

    // A lista da rodada é preguiçosa: rola até o botão existir.
    Future<void> reveal() async {
      await t.scrollUntilVisible(
        find.text('Revelar resposta'),
        200,
        scrollable: find
            .descendant(
              of: find.byType(RoundView),
              matching: find.byType(Scrollable),
            )
            .first,
        duration: const Duration(milliseconds: 50),
      );
      await frames(100);
      await t.tap(find.text('Revelar resposta'));
    }

    await t.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: const GameScreen(
          playerNames: ['Ana', 'Beto', 'Carla Eduarda'],
          useMock: true,
        ),
      ),
    );
    await frames(1500);
    final game = t.element(find.byType(RoundView)).read<GameController>();

    // rodada 1 com diálogo; Beto vence
    final a = game.currentQuestion.resposta;
    game.submitGuess(a - 3);
    await frames(400);
    game.submitGuess(a - 1);
    game.submitGuess(a + 7);
    await frames(400);
    await reveal();
    await frames(1500);
    await t.ensureVisible(find.text('Continuar'));
    await frames(100);
    await t.tap(find.text('Continuar'));
    await frames(600);

    // rodadas 2–10 alternando Ana/Beto → empate
    while (game.phase == GamePhase.guessing) {
      final ans = game.currentQuestion.resposta;
      final r = game.roundNumber;
      while (!game.allGuessed) {
        final p = game.currentPlayerIndex!;
        final win = (r.isEven && p == 0) || (r.isOdd && p == 1);
        game.submitGuess(win ? ans : ans + 1000 + p);
      }
      game.revealRound();
      game.advance();
    }
    expect(game.phase, GamePhase.tieDetected);
    await frames(1500);

    await t.ensureVisible(find.text('Jogar desempate'));
    await frames(100);
    await t.tap(find.text('Jogar desempate'));
    await frames(600);
    expect(game.isTiebreak, isTrue);
    final ans = game.currentQuestion.resposta;
    while (!game.allGuessed) {
      game.submitGuess(game.currentPlayerIndex == 0 ? ans - 2 : ans + 5);
    }
    await frames(400);
    await reveal();
    await frames(1500);
    await t.ensureVisible(find.text('Continuar'));
    await frames(100);
    await t.tap(find.text('Continuar'));
    await frames(1500);
    expect(game.phase, GamePhase.finished);
    expect(find.text('Jogar de novo'), findsOneWidget);
  });
}
