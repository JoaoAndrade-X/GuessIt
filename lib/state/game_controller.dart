import 'package:flutter/foundation.dart';

import '../logic/scoring.dart' as scoring;
import '../models/champion_result.dart';
import '../models/player.dart';
import '../models/question.dart';
import '../models/round_result.dart';
import '../services/question_service.dart';
import '../utils/number_format.dart';

enum GamePhase {
  /// Gerando as 11 perguntas.
  loading,

  /// Falha ao gerar perguntas.
  error,

  /// Jogadores dando palpites.
  guessing,

  /// Rodada revelada; aguardando o diálogo ser fechado.
  revealed,

  /// Fim das 10 rodadas com empate na liderança.
  tieDetected,

  /// Partida encerrada com campeão definido.
  finished,
}

/// Toda a regra da partida. A UI apenas lê o estado e chama ações.
class GameController extends ChangeNotifier {
  GameController({required List<String> playerNames, required this._service})
    : assert(playerNames.length >= 2),
      _players = [for (final n in playerNames) Player(name: n)];

  static const int regularRounds = 10;
  static const int totalQuestions = regularRounds + 1;

  QuestionService _service;
  final List<Player> _players;
  List<Question> _questions = const [];

  GamePhase _phase = GamePhase.loading;
  String? _errorMessage;
  String? _loadingStatus;
  bool _errorSuggestsMock = false;

  /// 0..9 rodadas regulares; 10 = desempate.
  int _roundIndex = 0;

  /// Índices dos jogadores desta rodada, já na ordem de palpite.
  List<int> _turnOrder = const [];

  /// Palpites da rodada (ordem de inserção preservada).
  final Map<int, int> _guesses = {};

  final List<RoundResult> _history = [];
  List<int> _tiedLeaders = const [];
  ChampionResult? _champion;
  bool _disposed = false;

  // ---------------------------------------------------------------- getters

  GamePhase get phase => _phase;
  String? get errorMessage => _errorMessage;

  /// Mensagem extra durante o carregamento (ex.: "tentando de novo…").
  String? get loadingStatus => _loadingStatus;
  bool get errorSuggestsMock => _errorSuggestsMock;
  List<Player> get players => List.unmodifiable(_players);
  List<RoundResult> get history => List.unmodifiable(_history);

  bool get isTiebreak => _roundIndex >= regularRounds;

  /// Número da rodada para exibição (1 a 11).
  int get roundNumber => _roundIndex + 1;

  Question get currentQuestion => _questions[_roundIndex];
  List<int> get turnOrder => List.unmodifiable(_turnOrder);
  List<int> get tiedLeaders => List.unmodifiable(_tiedLeaders);
  ChampionResult? get champion => _champion;

  /// Índice do jogador da vez, ou `null` se todos já palpitaram.
  int? get currentPlayerIndex =>
      _guesses.length < _turnOrder.length ? _turnOrder[_guesses.length] : null;

  bool get allGuessed =>
      _turnOrder.isNotEmpty && _guesses.length == _turnOrder.length;

  bool hasGuessed(int playerIndex) => _guesses.containsKey(playerIndex);
  int? guessOf(int playerIndex) => _guesses[playerIndex];

  /// Números já usados nesta rodada, com o dono de cada um.
  Map<int, int> get blockedNumbers => Map.unmodifiable(_guesses);

  /// Índices ordenados pelo placar (desc); empate mantém a ordem da lista.
  List<int> get ranking {
    final idx = List.generate(_players.length, (i) => i);
    idx.sort((a, b) {
      final byScore = _players[b].score.compareTo(_players[a].score);
      return byScore != 0 ? byScore : a.compareTo(b);
    });
    return idx;
  }

  // ---------------------------------------------------------------- ações

  /// Faz a chamada única que gera as 11 perguntas e inicia a 1ª rodada.
  Future<void> loadQuestions({QuestionService? service}) async {
    if (service != null) _service = service;
    _phase = GamePhase.loading;
    _errorMessage = null;
    _loadingStatus = null;
    _notify();

    try {
      final questions = await _service.fetchQuestions(
        count: totalQuestions,
        onStatus: (status) {
          _loadingStatus = status;
          _notify();
        },
      );
      if (questions.length < totalQuestions) {
        throw const QuestionServiceException(
          'Não foi possível obter as 11 perguntas necessárias.',
        );
      }
      _questions = questions.take(totalQuestions).toList();
      _startRound(0, eligible: List.generate(_players.length, (i) => i));
    } on QuestionServiceException catch (e) {
      _fail(e.message, suggestMock: e.canUseMock);
    } catch (e) {
      _fail('Erro inesperado ao gerar perguntas: $e', suggestMock: true);
    }
  }

  /// Valida um palpite para o jogador da vez. Retorna mensagem de erro
  /// ou `null` se válido.
  String? validateGuess(int? value) {
    if (_phase != GamePhase.guessing || currentPlayerIndex == null) {
      return 'Não é momento de palpitar.';
    }
    if (value == null) return 'Digite um número inteiro válido.';
    for (final entry in _guesses.entries) {
      if (entry.value == value) {
        return 'O número ${formatNumber(value)} já foi escolhido nesta rodada '
            'por ${_players[entry.key].name}. Escolha outro número.';
      }
    }
    return null;
  }

  /// Registra o palpite do jogador da vez. Retorna erro ou `null`.
  String? submitGuess(int? value) {
    final error = validateGuess(value);
    if (error != null) return error;
    _guesses[currentPlayerIndex!] = value!;
    _notify();
    return null;
  }

  /// Desfaz o último palpite da rodada (antes da revelação).
  void undoLastGuess() {
    if (_phase != GamePhase.guessing || _guesses.isEmpty) return;
    _guesses.remove(_guesses.keys.last);
    _notify();
  }

  /// Aplica a regra da rodada, atualiza o placar e retorna o resultado
  /// para o diálogo de revelação.
  RoundResult revealRound() {
    if (_phase != GamePhase.guessing || !allGuessed) {
      throw StateError('Ainda há jogadores sem palpite.');
    }
    final question = currentQuestion;
    final answer = question.resposta;
    final outcome = scoring.evaluateRound(answer: answer, guesses: _guesses);

    // Snapshot antes do ponto da 11ª (usado nos critérios de desempate).
    final playersBefore = List<Player>.of(_players);

    for (final entry in _guesses.entries) {
      final i = entry.key;
      var p = _players[i];
      if (!isTiebreak) {
        p = p.copyWith(
          diferencaAcumulada:
              p.diferencaAcumulada + (answer - entry.value).abs(),
        );
      }
      if (outcome.winners.contains(i)) {
        p = p.copyWith(score: p.score + 1, ultimaRodadaPontuada: roundNumber);
      }
      _players[i] = p;
    }

    final result = RoundResult(
      roundNumber: roundNumber,
      isTiebreak: isTiebreak,
      question: question,
      entries: [
        for (final entry in _guesses.entries)
          GuessEntry(
            playerIndex: entry.key,
            playerName: _players[entry.key].name,
            guess: entry.value,
            isWinner: outcome.winners.contains(entry.key),
            busted: scoring.isBusted(entry.value, answer),
            tooLow: scoring.isTooLow(entry.value, answer),
          ),
      ],
    );
    _history.add(result);

    if (isTiebreak) {
      _champion = scoring.resolveTiebreak(
        players: playersBefore,
        participants: _turnOrder,
        tiebreakWinners: outcome.winners,
      );
    }

    _phase = GamePhase.revealed;
    _notify();
    return result;
  }

  /// Avança após o diálogo de revelação ser fechado.
  void advance() {
    if (_phase != GamePhase.revealed) return;

    if (isTiebreak) {
      _phase = GamePhase.finished;
      _notify();
      return;
    }
    if (_roundIndex < regularRounds - 1) {
      _startRound(
        _roundIndex + 1,
        eligible: List.generate(_players.length, (i) => i),
      );
      return;
    }

    // Fim da 10ª rodada.
    final top = scoring.leaders(_players);
    if (top.length == 1) {
      _champion = ChampionResult(
        champions: top,
        decision: ChampionDecision.regular,
      );
      _phase = GamePhase.finished;
    } else {
      _tiedLeaders = top;
      _phase = GamePhase.tieDetected;
    }
    _notify();
  }

  /// Inicia a 11ª pergunta apenas entre os empatados na liderança.
  void startTiebreak() {
    if (_phase != GamePhase.tieDetected) return;
    _startRound(regularRounds, eligible: _tiedLeaders);
  }

  // ---------------------------------------------------------------- interno

  /// Rotação: na rodada r (base 0) começa o jogador `r % total`,
  /// seguindo a ordem da lista: `(start + i) % total`.
  void _startRound(int index, {required List<int> eligible}) {
    _roundIndex = index;
    _guesses.clear();
    final start = index % eligible.length;
    _turnOrder = [
      for (var i = 0; i < eligible.length; i++)
        eligible[(start + i) % eligible.length],
    ];
    _phase = GamePhase.guessing;
    _notify();
  }

  void _fail(String message, {required bool suggestMock}) {
    _errorMessage = message;
    _errorSuggestsMock = suggestMock;
    _phase = GamePhase.error;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
