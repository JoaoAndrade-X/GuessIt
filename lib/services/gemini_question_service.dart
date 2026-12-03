import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:http/http.dart' as http;

import '../models/question.dart';
import 'question_service.dart';

/// Gera as perguntas com **uma única chamada** à Gemini API, pedindo
/// JSON estruturado (`responseSchema`).
///
/// Se [proxyUrl] for informado, a requisição vai para ele (sem chave no
/// app) — basta o backend repassar o corpo ao Gemini.
///
/// Resiliência: erros temporários (5xx, timeout, queda de rede, JSON ruim)
/// são repetidos com espera crescente; se o modelo principal seguir
/// indisponível ou sem cota (429), tenta os [fallbackModels].
class GeminiQuestionService implements QuestionService {
  GeminiQuestionService({
    required this.apiKey,
    required this.model,
    this.proxyUrl = '',
    http.Client? client,
    this.timeout = const Duration(seconds: 60),
    this.fallbackModels = const ['gemini-flash-lite-latest'],
    this.maxAttemptsPerModel = 3,
    this.retryBaseDelay = const Duration(seconds: 2),
    Future<void> Function(Duration)? sleep,
    Random? random,
  }) : _client = client ?? http.Client(),
       _sleep = sleep ?? Future<void>.delayed,
       _random = random ?? Random();

  final String apiKey;
  final String model;
  final String proxyUrl;
  final Duration timeout;
  final List<String> fallbackModels;
  final int maxAttemptsPerModel;
  final Duration retryBaseDelay;
  final http.Client _client;
  final Future<void> Function(Duration) _sleep;
  final Random _random;

  static const _baseUrl = 'https://generativelanguage.googleapis.com/v1beta';

  /// Perguntas extras pedidas na mesma chamada como margem: itens com
  /// resposta não inteira (ou malformados) são descartados no parser.
  static const spareQuestions = 3;

  static const _themes = [
    'geografia',
    'história do Brasil',
    'história mundial',
    'ciência',
    'corpo humano',
    'animais',
    'espaço e astronomia',
    'esportes',
    'música',
    'cinema',
    'tecnologia',
    'culinária',
    'arquitetura',
    'literatura',
    'economia',
    'natureza',
    'invenções',
    'transportes',
  ];

  @override
  Future<List<Question>> fetchQuestions({
    int count = 11,
    void Function(String status)? onStatus,
  }) async {
    final useProxy = proxyUrl.isNotEmpty;
    if (!useProxy && apiKey.isEmpty) {
      throw const QuestionServiceException(
        'Chave da Gemini API não configurada.\n'
        'Rode com --dart-define=GEMINI_API_KEY=sua_chave ou ative o Modo teste.',
      );
    }

    // Com proxy, a escolha de modelo fica a cargo do backend.
    final models = useProxy
        ? const ['proxy']
        : [model, ...fallbackModels.where((m) => m != model)];
    final body = jsonEncode(_buildBody(count + spareQuestions));
    final headers = {
      'Content-Type': 'application/json',
      if (!useProxy) 'x-goog-api-key': apiKey,
    };

    QuestionServiceException? lastError;

    for (final (modelIndex, m) in models.indexed) {
      if (modelIndex > 0) {
        onStatus?.call(
          'Servidor principal ocupado. Tentando um modelo reserva…',
        );
      }
      final uri = useProxy
          ? Uri.parse(proxyUrl)
          : Uri.parse('$_baseUrl/models/$m:generateContent');

      for (var attempt = 1; attempt <= maxAttemptsPerModel; attempt++) {
        if (attempt > 1) {
          // 2s, 4s, 8s… + até 1s aleatório para não bater todos juntos.
          final wait =
              retryBaseDelay * (1 << (attempt - 2)) +
              Duration(milliseconds: _random.nextInt(1000));
          onStatus?.call(
            'A IA está ocupada. Tentando de novo ($attempt/$maxAttemptsPerModel)…',
          );
          await _sleep(wait);
        }

        final http.Response response;
        try {
          response = await _client
              .post(uri, headers: headers, body: body)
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
            return parseGeminiResponse(response.body, count: count);
          } on QuestionServiceException catch (e) {
            // Geração ruim (JSON inválido, poucas perguntas inteiras):
            // outra tentativa costuma resolver.
            lastError = e;
            continue;
          }
        }

        lastError = QuestionServiceException(_httpErrorMessage(response, m));
        if (status >= 500) continue; // temporário: repete
        if (status == 429 || status == 404) break; // próximo modelo
        throw lastError; // 400/401/403…: chave ou pedido inválido
      }
    }

    throw lastError ??
        const QuestionServiceException('Não foi possível gerar as perguntas.');
  }

  Map<String, dynamic> _buildBody(int count) {
    final themes = (List.of(_themes)..shuffle(_random)).take(6).join(', ');
    final prompt =
        '''
Você está criando perguntas para um jogo presencial de palpites numéricos em português do Brasil, com a regra "mais perto sem passar".

Gere EXATAMENTE $count perguntas de conhecimentos gerais. Requisitos:

RESPOSTA SEMPRE INTEIRA (regra mais importante):
- Toda resposta deve ser um NÚMERO INTEIRO. Nunca use decimais nem frações.
- Se o valor real de um fato não for inteiro, REFORMULE A PERGUNTA para que a resposta seja inteira:
  escolha uma unidade menor e/ou peça explicitamente o valor aproximado/arredondado, deixando a unidade no enunciado.
  Exemplos:
  • Ruim: "Qual o tamanho do maior cabelo do mundo registrado no Guinness?" (resposta decimal em metros)
    Bom: "Qual o tamanho aproximado, em centímetros, do maior cabelo do mundo registrado no Guinness?"
  • Ruim: "Qual a distância de uma maratona?" (42,195 km)
    Bom: "Qual a distância de uma maratona, em metros?" (42195)
  • Ruim: "Quanto pesa um elefante africano adulto, em toneladas?"
    Bom: "Quanto pesa, aproximadamente, em quilos, um elefante africano macho adulto?"
- Quando a resposta for aproximada, o enunciado deve dizer "aproximadamente"/"arredondado" e a unidade em que se deve responder.

DEMAIS REGRAS:
- Cada pergunta tem uma resposta objetiva, consensual e verificável (evite fatos com fontes divergentes ou que mudam com frequência).
- A resposta NÃO pode aparecer no enunciado.
- Varie a magnitude das respostas (algumas pequenas, outras com centenas, milhares ou mais) e a dificuldade (média, divertida para um grupo).
- Temas sugeridos para variar: $themes.
- "unidade": a mesma unidade citada/implícita no enunciado, em português (ex.: "metros", "centímetros", "anos", "kg", "unidades"). Para um ano do calendário use "ano".
- "resposta": apenas o número inteiro, sem texto, sem pontos ou vírgulas.
- "curiosidade": explicação ou curiosidade curta (máx. 200 caracteres) para mostrar na revelação; pode citar o valor exato com decimais.
- Não repita perguntas nem temas idênticos.

Responda somente com o JSON no formato {"perguntas": [ ... ]}.
''';

    return {
      'contents': [
        {
          'role': 'user',
          'parts': [
            {'text': prompt},
          ],
        },
      ],
      'generationConfig': {
        'temperature': 1.0,
        'responseMimeType': 'application/json',
        'responseSchema': {
          'type': 'OBJECT',
          'properties': {
            'perguntas': {
              'type': 'ARRAY',
              'items': {
                'type': 'OBJECT',
                'properties': {
                  'pergunta': {'type': 'STRING'},
                  'unidade': {'type': 'STRING'},
                  'resposta': {'type': 'INTEGER'},
                  'curiosidade': {'type': 'STRING'},
                },
                'required': ['pergunta', 'unidade', 'resposta', 'curiosidade'],
              },
            },
          },
          'required': ['perguntas'],
        },
      },
    };
  }

  String _httpErrorMessage(http.Response response, String model) {
    String? apiMessage;
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map && decoded['error'] is Map) {
        apiMessage = (decoded['error'] as Map)['message']?.toString();
      }
    } catch (_) {
      /* corpo não-JSON */
    }

    final detail = apiMessage == null ? '' : '\nDetalhe: $apiMessage';
    switch (response.statusCode) {
      case 400:
      case 401:
      case 403:
        return 'A API recusou a requisição (chave inválida ou sem permissão).$detail';
      case 404:
        return 'Modelo "$model" não encontrado. Ajuste GEMINI_MODEL.$detail';
      case 429:
        return 'Cota da Gemini API esgotada ou muitas requisições. '
            'Aguarde um pouco ou use o Modo teste.$detail';
      default:
        if (response.statusCode >= 500) {
          return 'Os servidores do Gemini estão sobrecarregados agora '
              '(erro ${response.statusCode}). Já tentamos algumas vezes '
              'automaticamente; aguarde um minuto e tente de novo, ou jogue '
              'com as perguntas de teste.';
        }
        return 'Erro ${response.statusCode} ao gerar perguntas.$detail';
    }
  }
}

/// Extrai e valida as perguntas da resposta do `generateContent`.
/// Público para facilitar testes.
List<Question> parseGeminiResponse(String body, {int count = 11}) {
  const invalid = QuestionServiceException(
    'A IA devolveu um formato inesperado. Toque em "Tentar novamente".',
  );

  try {
    final decoded = jsonDecode(body);
    if (decoded is! Map<String, dynamic>) throw invalid;

    final blockReason = (decoded['promptFeedback'] as Map?)?['blockReason'];
    if (blockReason != null) {
      throw QuestionServiceException('A IA bloqueou o pedido ($blockReason).');
    }

    final candidates = decoded['candidates'];
    if (candidates is! List || candidates.isEmpty) throw invalid;
    final parts = (candidates.first as Map?)?['content']?['parts'];
    if (parts is! List) throw invalid;

    var text = parts
        .map((p) => (p is Map ? p['text'] : null)?.toString() ?? '')
        .join()
        .trim();
    // Remove cercas ```json ... ``` caso o modelo as inclua.
    text = text
        .replaceFirst(RegExp(r'^```(?:json)?\s*'), '')
        .replaceFirst(RegExp(r'\s*```$'), '');

    final payload = jsonDecode(text);
    final List<dynamic> items;
    if (payload is List) {
      items = payload;
    } else if (payload is Map && payload['perguntas'] is List) {
      items = payload['perguntas'] as List;
    } else {
      throw invalid;
    }

    final questions = <Question>[];
    for (final item in items) {
      if (item is! Map) continue;
      try {
        questions.add(Question.fromJson(Map<String, dynamic>.from(item)));
      } on FormatException {
        // ignora itens malformados ou com resposta não inteira;
        // a quantidade é validada abaixo
      }
    }

    if (questions.length < count) {
      throw QuestionServiceException(
        'A IA gerou apenas ${questions.length} perguntas válidas '
        '(com resposta inteira) de $count. '
        'Tente novamente.',
      );
    }
    return questions.take(count).toList();
  } on QuestionServiceException {
    rethrow;
  } on FormatException {
    throw invalid;
  } on TypeError {
    throw invalid;
  }
}
