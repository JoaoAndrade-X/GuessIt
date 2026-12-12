import 'package:flutter_test/flutter_test.dart';
import 'package:guessit/logic/scoring.dart';
import 'package:guessit/models/champion_result.dart';
import 'package:guessit/models/player.dart';

void main() {
  group('evaluateRound', () {
    test('vence o maior palpite <= resposta', () {
      final r = evaluateRound(answer: 100, guesses: {0: 90, 1: 99, 2: 101});
      expect(r.winners, [1]);
    });

    test('acertar em cheio vence', () {
      final r = evaluateRound(answer: 100, guesses: {0: 100, 1: 99});
      expect(r.winners, [0]);
    });

    test('todos estouram => ninguém pontua', () {
      final r = evaluateRound(answer: 10, guesses: {0: 11, 1: 50});
      expect(r.nobodyScored, isTrue);
    });

    test('empate no melhor palpite válido pontua todos', () {
      final r = evaluateRound(answer: 10, guesses: {0: 8, 1: 8, 2: 3});
      expect(r.winners, [0, 1]);
    });

    test('números grandes', () {
      final r = evaluateRound(answer: 42195, guesses: {0: 42196, 1: 42000});
      expect(r.winners, [1]);
    });
  });

  group('resolveTiebreak', () {
    const players = [
      Player(
        name: 'A',
        score: 5,
        ultimaRodadaPontuada: 6,
        diferencaAcumulada: 10,
      ),
      Player(
        name: 'B',
        score: 5,
        ultimaRodadaPontuada: 8,
        diferencaAcumulada: 50,
      ),
      Player(
        name: 'C',
        score: 5,
        ultimaRodadaPontuada: 8,
        diferencaAcumulada: 20,
      ),
    ];

    test('vencedor da 11ª leva', () {
      final r = resolveTiebreak(
        players: players,
        participants: [0, 1],
        tiebreakWinners: [0],
      );
      expect(r.champions, [0]);
      expect(r.decision, ChampionDecision.tiebreakQuestion);
    });

    test('ninguém pontua na 11ª => última rodada pontuada mais recente', () {
      final r = resolveTiebreak(
        players: players,
        participants: [0, 1],
        tiebreakWinners: [],
      );
      expect(r.champions, [1]);
      expect(r.decision, ChampionDecision.lastScoredRound);
    });

    test('empate na última rodada => menor diferença acumulada', () {
      final r = resolveTiebreak(
        players: players,
        participants: [1, 2],
        tiebreakWinners: [],
      );
      expect(r.champions, [2]);
      expect(r.decision, ChampionDecision.accumulatedDifference);
    });

    test('empate em tudo => empate técnico', () {
      const same = [Player(name: 'A', score: 1), Player(name: 'B', score: 1)];
      final r = resolveTiebreak(
        players: same,
        participants: [0, 1],
        tiebreakWinners: [],
      );
      expect(r.champions, [0, 1]);
      expect(r.decision, ChampionDecision.technicalDraw);
    });
  });

  group('mínimo de 80% (respostas a partir de 100)', () {
    test('limite calculado e arredondado para cima', () {
      expect(minValidGuess(99), isNull);
      expect(minValidGuess(100), 80);
      expect(minValidGuess(200), 160);
      expect(minValidGuess(104), 84);
      expect(minValidGuess(5000), 4000);
    });

    test('80% exato vale; abaixo não', () {
      expect(isValidGuess(80, 100), isTrue);
      expect(isValidGuess(79, 100), isFalse);
      expect(isTooLow(79, 100), isTrue);
      expect(isValidGuess(100, 100), isTrue);
      expect(isValidGuess(101, 100), isFalse);
    });

    test('respostas abaixo de 100 aceitam qualquer palpite baixo', () {
      expect(isValidGuess(1, 99), isTrue);
      expect(evaluateRound(answer: 50, guesses: {0: 1}).winners, [0]);
    });

    test('palpite longe demais não pontua, mesmo sendo o único válido', () {
      final r = evaluateRound(answer: 5000, guesses: {0: 1000, 1: 5200});
      expect(r.nobodyScored, isTrue);
    });

    test('vence o mais perto dentro da faixa', () {
      final r = evaluateRound(
        answer: 5000,
        guesses: {0: 1000, 1: 4000, 2: 4500, 3: 5001},
      );
      expect(r.winners, [2]);
    });
  });
}
