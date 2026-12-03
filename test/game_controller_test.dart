import 'package:flutter_test/flutter_test.dart';
import 'package:guessit/models/question.dart';
import 'package:guessit/services/question_service.dart';
import 'package:guessit/state/game_controller.dart';

/// 11 perguntas com resposta 100 (fácil de controlar o resultado).
class _FixedService implements QuestionService {
  @override
  Future<List<Question>> fetchQuestions({
    int count = 11,
    void Function(String status)? onStatus,
  }) async => List.generate(
    count,
    (i) =>
        Question(pergunta: 'Q$i', unidade: 'u', resposta: 100, curiosidade: ''),
  );
}

Future<GameController> _start(List<String> names) async {
  final c = GameController(playerNames: names, service: _FixedService());
  await c.loadQuestions();
  return c;
}

/// Joga uma rodada: [guessesByPlayer] mapeia índice do jogador → palpite.
void _playRound(GameController c, Map<int, int> guessesByPlayer) {
  while (!c.allGuessed) {
    expect(c.submitGuess(guessesByPlayer[c.currentPlayerIndex!]), isNull);
  }
  c.revealRound();
  c.advance();
}

void main() {
  test('rotação de quem começa: r % total', () async {
    final c = await _start(['A', 'B', 'C']);
    expect(c.turnOrder, [0, 1, 2]);
    _playRound(c, {0: 1, 1: 2, 2: 3});
    expect(c.turnOrder, [1, 2, 0]);
    _playRound(c, {0: 1, 1: 2, 2: 3});
    expect(c.turnOrder, [2, 0, 1]);
    _playRound(c, {0: 1, 1: 2, 2: 3});
    expect(c.turnOrder, [0, 1, 2]);
  });

  test('número repetido é bloqueado na rodada', () async {
    final c = await _start(['A', 'B']);
    expect(c.submitGuess(8), isNull);
    final err = c.submitGuess(8);
    expect(err, contains('já foi escolhido'));
    expect(c.currentPlayerIndex, 1);
  });

  test('pontuação e ultimaRodadaPontuada', () async {
    final c = await _start(['A', 'B']);
    _playRound(c, {0: 90, 1: 101}); // A vence rodada 1
    _playRound(c, {0: 200, 1: 300}); // todos estouram
    expect(c.players[0].score, 1);
    expect(c.players[0].ultimaRodadaPontuada, 1);
    expect(c.players[1].score, 0);
  });

  test('campeão sem empate após 10 rodadas', () async {
    final c = await _start(['A', 'B']);
    for (var i = 0; i < 10; i++) {
      _playRound(c, {0: 99, 1: 50});
    }
    expect(c.phase, GamePhase.finished);
    expect(c.champion!.champions, [0]);
  });

  test('empate -> desempate só entre líderes; todos estouram -> última rodada pontuada', () async {
    final c = await _start(['A', 'B', 'C']);
    // 5 rodadas para A, 5 para B (B pontua por último, rodada 10). C nunca.
    for (var i = 0; i < 10; i++) {
      final aWins = i < 5;
      _playRound(c, {0: aWins ? 99 : 10, 1: aWins ? 10 : 99, 2: 1});
    }
    expect(c.phase, GamePhase.tieDetected);
    expect(c.tiedLeaders, [0, 1]);

    c.startTiebreak();
    expect(c.isTiebreak, isTrue);
    expect(c.roundNumber, 11);
    expect(c.turnOrder.toSet(), {0, 1}); // C não participa

    _playRound(c, {0: 500, 1: 600}); // ambos estouram
    expect(c.phase, GamePhase.finished);
    expect(c.champion!.champions, [1]);
  });

  test('desempate decidido na 11ª pergunta', () async {
    final c = await _start(['A', 'B']);
    for (var i = 0; i < 10; i++) {
      _playRound(c, {0: i.isEven ? 99 : 10, 1: i.isEven ? 10 : 99});
    }
    c.startTiebreak();
    _playRound(c, {0: 98, 1: 101});
    expect(c.champion!.champions, [0]);
  });
}
