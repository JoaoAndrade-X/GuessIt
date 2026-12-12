import '../models/champion_result.dart';
import '../models/player.dart';

/// Resultado bruto da avaliação de uma rodada.
class RoundOutcome {
  const RoundOutcome({required this.winners});

  /// Índices dos jogadores que pontuaram (vazio se nenhum palpite valeu).
  final List<int> winners;

  bool get nobodyScored => winners.isEmpty;
}

/// Regra "mais perto sem estourar":
/// - só vale palpite <= resposta;
/// - para respostas a partir de 100, o palpite também precisa ser pelo menos
///   80% da resposta (ver [minValidGuess]);
/// - vence a menor diferença (resposta - palpite);
/// - empates no melhor palpite válido pontuam todos.
RoundOutcome evaluateRound({
  required int answer,
  required Map<int, int> guesses,
}) {
  int? bestDiff;
  final winners = <int>[];

  guesses.forEach((player, guess) {
    if (!isValidGuess(guess, answer)) return;
    final diff = answer - guess;
    if (bestDiff == null || diff < bestDiff!) {
      bestDiff = diff;
      winners
        ..clear()
        ..add(player);
    } else if (diff == bestDiff) {
      winners.add(player);
    }
  });

  return RoundOutcome(winners: winners);
}

bool isBusted(int guess, int answer) => guess > answer;

/// Respostas a partir deste valor exigem um palpite mínimo.
const minAnswerForFloor = 100;

/// Menor palpite válido: 80% da resposta, arredondado para cima
/// (100 → 80, 200 → 160, 104 → 84). `null` para respostas abaixo de 100.
int? minValidGuess(int answer) =>
    answer >= minAnswerForFloor ? (4 * answer + 4) ~/ 5 : null;

/// Palpite abaixo do mínimo: longe demais para pontuar.
bool isTooLow(int guess, int answer) {
  final min = minValidGuess(answer);
  return min != null && guess < min;
}

bool isValidGuess(int guess, int answer) =>
    !isBusted(guess, answer) && !isTooLow(guess, answer);

/// Índices dos jogadores com a maior pontuação.
List<int> leaders(List<Player> players) {
  if (players.isEmpty) return const [];
  final maxScore = players.map((p) => p.score).reduce((a, b) => a > b ? a : b);
  return [
    for (var i = 0; i < players.length; i++)
      if (players[i].score == maxScore) i,
  ];
}

/// Define o campeão após a 11ª pergunta.
///
/// [participants]: jogadores empatados que disputaram o desempate.
/// [tiebreakWinners]: quem pontuou na 11ª (vazio se nenhum palpite valeu).
/// [players]: estado *antes* de aplicar o ponto da 11ª, para que
/// `ultimaRodadaPontuada` reflita apenas as rodadas 1–10.
ChampionResult resolveTiebreak({
  required List<Player> players,
  required List<int> participants,
  required List<int> tiebreakWinners,
}) {
  if (tiebreakWinners.length == 1) {
    return ChampionResult(
      champions: tiebreakWinners,
      decision: ChampionDecision.tiebreakQuestion,
    );
  }

  // Ninguém pontuou na 11ª (ou, em tese, empate nela): critérios secundários.
  var candidates = tiebreakWinners.isNotEmpty ? tiebreakWinners : participants;

  final bestLast = candidates
      .map((i) => players[i].ultimaRodadaPontuada ?? 0)
      .reduce((a, b) => a > b ? a : b);
  candidates = candidates
      .where((i) => (players[i].ultimaRodadaPontuada ?? 0) == bestLast)
      .toList();
  if (candidates.length == 1) {
    return ChampionResult(
      champions: candidates,
      decision: ChampionDecision.lastScoredRound,
    );
  }

  final bestDiff = candidates
      .map((i) => players[i].diferencaAcumulada)
      .reduce((a, b) => a < b ? a : b);
  candidates = candidates
      .where((i) => players[i].diferencaAcumulada == bestDiff)
      .toList();
  if (candidates.length == 1) {
    return ChampionResult(
      champions: candidates,
      decision: ChampionDecision.accumulatedDifference,
    );
  }

  return ChampionResult(
    champions: candidates,
    decision: ChampionDecision.technicalDraw,
  );
}
