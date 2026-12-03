/// Estado imutável de um jogador durante a partida.
class Player {
  const Player({
    required this.name,
    this.score = 0,
    this.ultimaRodadaPontuada,
    this.diferencaAcumulada = 0,
  });

  final String name;
  final int score;

  /// Número (1 a 11) da última rodada em que o jogador pontuou.
  /// `null` se nunca pontuou.
  final int? ultimaRodadaPontuada;

  /// Soma de |resposta - palpite| nas rodadas regulares (1 a 10).
  /// Usada apenas como último critério de desempate.
  final int diferencaAcumulada;

  Player copyWith({
    int? score,
    int? ultimaRodadaPontuada,
    int? diferencaAcumulada,
  }) {
    return Player(
      name: name,
      score: score ?? this.score,
      ultimaRodadaPontuada: ultimaRodadaPontuada ?? this.ultimaRodadaPontuada,
      diferencaAcumulada: diferencaAcumulada ?? this.diferencaAcumulada,
    );
  }
}
