import 'question.dart';

/// Palpite de um jogador já avaliado após a revelação.
class GuessEntry {
  const GuessEntry({
    required this.playerIndex,
    required this.playerName,
    required this.guess,
    required this.isWinner,
    required this.busted,
    this.tooLow = false,
  });

  final int playerIndex;
  final String playerName;
  final int guess;
  final bool isWinner;

  /// `true` se o palpite passou da resposta (palpite > resposta).
  final bool busted;

  /// `true` se ficou abaixo do mínimo (80% da resposta, para respostas a
  /// partir de 100).
  final bool tooLow;

  bool get valid => !busted && !tooLow;
}

/// Resultado de uma rodada, exibido no diálogo de revelação.
class RoundResult {
  const RoundResult({
    required this.roundNumber,
    required this.isTiebreak,
    required this.question,
    required this.entries,
  });

  /// 1 a 10 para rodadas regulares, 11 para o desempate.
  final int roundNumber;
  final bool isTiebreak;
  final Question question;

  /// Palpites na ordem em que foram dados.
  final List<GuessEntry> entries;

  List<GuessEntry> get winners => entries.where((e) => e.isWinner).toList();
  bool get allBusted => entries.every((e) => e.busted);

  /// Nenhum palpite valeu (estourou ou ficou longe demais).
  bool get nobodyScored => entries.every((e) => !e.valid);
}
