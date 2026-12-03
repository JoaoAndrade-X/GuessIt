import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guessit/services/mock_question_service.dart';
import 'package:guessit/state/game_controller.dart';
import 'package:guessit/widgets/round_view.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('rodada mostra pergunta, vez e bloqueio de número', (
    tester,
  ) async {
    final game = GameController(
      playerNames: ['Ana', 'Beto'],
      service: MockQuestionService(delay: Duration.zero, shuffle: false),
    );
    await game.loadQuestions();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChangeNotifierProvider.value(
            value: game,
            child: const RoundView(),
          ),
        ),
      ),
    );

    expect(find.text(MockQuestionService.pool.first.pergunta), findsOneWidget);
    expect(find.text('Ana'), findsWidgets);

    await tester.enterText(find.byType(TextField), '8');
    await tester.tap(find.text('Confirmar palpite'));
    await tester.pumpAndSettle();
    expect(game.currentPlayerIndex, 1);

    await tester.enterText(find.byType(TextField), '8');
    await tester.tap(find.text('Confirmar palpite'));
    await tester.pumpAndSettle();
    expect(find.textContaining('já foi escolhido'), findsOneWidget);
  });
}
