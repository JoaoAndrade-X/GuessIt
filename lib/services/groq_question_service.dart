import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:http/http.dart' as http;

import '../models/question.dart';
import 'question_history.dart';
import 'question_prompt.dart';
import 'question_service.dart';

/// Gera as perguntas com **uma única chamada** à Groq
/// (API compatível com a da OpenAI), pedindo JSON.
///
/// Com [apiUrl] (produção), o pedido vai para o backend do GuessIt, que
/// guarda a chave; sem ele, vai direto à Groq com [apiKey] (desenvolvimento).
///
/// Erros temporários (5xx, timeout, rede, JSON ruim, limite por minuto)
/// são repetidos com espera crescente.
class GroqQuestionService implements QuestionService {
  GroqQuestionService({
    this.apiKey = '',
    required this.model,
    this.apiUrl = '',
    http.Client? client,
    this.timeout = const Duration(seconds: 90),
    this.maxAttempts = 4,
    this.retryBaseDelay = const Duration(seconds: 2),
    this.history,
    Future<void> Function(Duration)? sleep,
    Random? random,
  }) : _client = client ?? http.Client(),
       _sleep = sleep ?? Future<void>.delayed,
       _random = random ?? Random();

  final String apiKey;
  final String model;
  final String apiUrl;
  final Duration timeout;
  final int maxAttempts;
  final Duration retryBaseDelay;
  final QuestionHistory? history;
  final http.Client _client;
  final Future<void> Function(Duration) _sleep;
  final Random _random;

  static final _groqEndpoint = Uri.parse(
    'https://api.groq.com/openai/v1/chat/completions',
  );

  bool get _useBackend => apiUrl.isNotEmpty;

  Uri get _endpoint => _useBackend
      ? Uri.parse('${apiUrl.replaceFirst(RegExp(r'/+$'), '')}/questions')
      : _groqEndpoint;

  /// Margem para itens descartados (não inteiros, repetidos…).
  static const spareQuestions = 5;

  /// Espera máxima quando a Groq pede para aguardar (limite por minuto).
  static const _maxRetryAfter = Duration(seconds: 30);

  @override
  Future<List<Question>> fetchQuestions({
    int count = 11,
    void Function(String status)? onStatus,
  }) async {
    if (!_useBackend && apiKey.isEmpty) {
      throw const QuestionServiceException(
        'Servidor de perguntas não configurado.\n'
        'Coloque API_URL (ou GROQ_API_KEY) no env.json, ou ative o Modo teste.',
      );
    }

    final recent = await _loadHistory();
    final exclude = {for (final q in recent) normalizeQuestion(q)};
    final body = jsonEncode({
      'model': model,
      'messages': [
        {
          'role': 'user',
          'content': buildQuestionPrompt(
            count: count + spareQuestions,
            recent: recent,
            random: _random,
          ),
        },
      ],
      'temperature': 1.0,
      'response_format': {'type': 'json_object'},
    });
    final headers = {
      'Content-Type': 'application/json',
      if (!_useBackend) 'Authorization': 'Bearer $apiKey',
    };

    QuestionServiceException? lastError;
    Duration? retryAfter;

    for (var attempt = 1; attempt <= maxAttempts; attempt++) {
      if (attempt > 1) {
        final backoff =
            retryBaseDelay * (1 << (attempt - 2)) +
            Duration(milliseconds: _random.nextInt(1000));
        final wait = retryAfter != null && retryAfter > backoff
            ? retryAfter
            : backoff;
        onStatus?.call(
          'A IA está ocupada. Tentando de novo ($attempt/$maxAttempts)…',
        );
        await _sleep(wait);
        retryAfter = null;
      }

      final http.Response response;
      try {
        response = await _client
            .post(_endpoint, headers: headers, body: body)
            .timeout(timeout);
      } on TimeoutException {
        lastError = const QuestionServiceException(
          'A IA demorou demais para responder. Verifique a conexão e tente de novo.',
        );
        continue;
      } on http.ClientException {
        lastError = const QuestionServiceException(
          'Sem conexão com a internet (ou servidor inacessível).',
        );
        continue;
      } catch (_) {
        lastError = const QuestionServiceException(
          'Falha de rede ao gerar perguntas.',
        );
        continue;
      }

      final status = response.statusCode;
      if (status == 200) {
        try {
          final questions = parseGroqResponse(
            response.body,
            count: count,
            exclude: exclude,
          );
          await _saveHistory(questions);
          return questions;
        } on QuestionServiceException catch (e) {
          lastError = e; // geração ruim: outra tentativa costuma resolver
          continue;
        }
      }

      final (code, message) = _apiError(response);
      lastError = QuestionServiceException(_errorMessage(status, message));

      if (status == 429) {
        // Limite por minuto: espera o que a Groq pedir. Limite diário
        // esgotado não adianta repetir.
        if (message.contains('per day') || message.contains('(RPD)')) {
          throw lastError;
        }
        retryAfter = _parseRetryAfter(response);
        continue;
      }
      if (status >= 500) continue;
      // JSON gerado inválido: a Groq devolve 400 json_validate_failed.
      if (code == 'json_validate_failed') continue;
      throw lastError; // chave inválida, modelo inexistente…
    }

    throw lastError ??
        const QuestionServiceException('Não foi possível gerar as perguntas.');
  }

  Future<List<String>> _loadHistory() async {
    try {
      return await history?.load() ?? const [];
    } catch (_) {
      return const []; // histórico é só uma ajuda; nunca impede o jogo
    }
  }

  Future<void> _saveHistory(List<Question> questions) async {
    try {
      await history?.add(questions.map((q) => q.pergunta));
    } catch (_) {
      /* idem */
    }
  }

  Duration? _parseRetryAfter(http.Response response) {
    final seconds = double.tryParse(response.headers['retry-after'] ?? '');
    if (seconds == null) return null;
    final d = Duration(milliseconds: (seconds * 1000).ceil());
    return d > _maxRetryAfter ? _maxRetryAfter : d;
  }

  (String code, String message) _apiError(http.Response response) {
    try {
      final error = (jsonDecode(response.body) as Map)['error'] as Map;
      return (
        error['code']?.toString() ?? '',
        error['message']?.toString() ?? '',
      );
    } catch (_) {
      return ('', '');
    }
  }

  String _errorMessage(int status, String apiMessage) {
    final detail = apiMessage.isEmpty ? '' : '\nDetalhe: $apiMessage';
    switch (status) {
      case 401:
      case 403:
        return 'A Groq recusou a chave (GROQ_API_KEY inválida ou sem '
            'permissão).$detail';
      case 404:
        return 'Modelo "$model" não encontrado na Groq. Ajuste GROQ_MODEL.'
            '$detail';
      case 429:
        return 'Limite de uso gratuito da Groq atingido. Aguarde um pouco '
            'ou use o Modo teste.$detail';
      default:
        if (status >= 500) {
          return 'Os servidores da Groq estão instáveis agora (erro $status). '
              'Já tentamos algumas vezes automaticamente; aguarde um minuto e '
              'tente de novo, ou jogue com as perguntas de teste.';
        }
        return 'Erro $status ao gerar perguntas.$detail';
    }
  }
}

/// Extrai e valida as perguntas da resposta do `chat/completions`.
/// Público para facilitar testes.
List<Question> parseGroqResponse(
  String body, {
  int count = 11,
  Set<String> exclude = const {},
}) {
  const invalid = QuestionServiceException(
    'A IA devolveu um formato inesperado. Toque em "Tentar novamente".',
  );
  final String text;
  try {
    final decoded = jsonDecode(body) as Map;
    final choice = (decoded['choices'] as List).first as Map;
    text = (choice['message'] as Map)['content'] as String;
  } catch (_) {
    throw invalid;
  }
  return parseQuestionsJson(text, count: count, exclude: exclude);
}
