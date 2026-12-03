import '../models/question.dart';

/// Fonte de perguntas. Implementações: [GeminiQuestionService] (real) e
/// [MockQuestionService] (offline, para testes/desenvolvimento).
abstract interface class QuestionService {
  /// Retorna exatamente [count] perguntas ou lança [QuestionServiceException].
  /// [onStatus] recebe mensagens de progresso (ex.: novas tentativas).
  Future<List<Question>> fetchQuestions({
    int count = 11,
    void Function(String status)? onStatus,
  });
}

/// Erro com mensagem amigável para exibir ao usuário.
class QuestionServiceException implements Exception {
  const QuestionServiceException(this.message, {this.canUseMock = true});

  final String message;

  /// Sugere à UI oferecer o modo teste como alternativa.
  final bool canUseMock;

  @override
  String toString() => 'QuestionServiceException: $message';
}
