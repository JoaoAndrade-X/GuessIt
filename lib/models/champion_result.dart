/// Critério que definiu o(s) campeão(ões).
enum ChampionDecision {
  /// Maior pontuação ao fim das 10 rodadas, sem empate.
  regular,

  /// Venceu a 11ª pergunta.
  tiebreakQuestion,

  /// Ninguém pontuou na 11ª; venceu quem pontuou mais recentemente.
  lastScoredRound,

  /// Empate também na última rodada pontuada; menor diferença acumulada.
  accumulatedDifference,

  /// Empate em todos os critérios.
  technicalDraw,
}

class ChampionResult {
  const ChampionResult({required this.champions, required this.decision});

  /// Índices dos jogadores campeões (mais de um apenas em empate técnico).
  final List<int> champions;
  final ChampionDecision decision;
}
