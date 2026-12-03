import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:guessit/services/gemini_question_service.dart';
import 'package:guessit/services/question_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

String _okBody() => jsonEncode({
  'candidates': [
    {
      'content': {
        'parts': [
          {
            'text': jsonEncode({
              'perguntas': List.generate(
                14,
                (i) => {
                  'pergunta': 'P$i?',
                  'unidade': 'u',
                  'resposta': i,
                  'curiosidade': '',
                },
              ),
            }),
          },
        ],
      },
    },
  ],
});

http.Response _err(int code) => http.Response(
  jsonEncode({
    'error': {'message': 'The model is overloaded.'},
  }),
  code,
);

/// Responde em sequência e registra os modelos chamados.
(GeminiQuestionService, List<String>) _service(List<http.Response> replies) {
  final calls = <String>[];
  var i = 0;
  final client = MockClient((req) async {
    calls.add(req.url.pathSegments.last.split(':').first);
    return replies[i++];
  });
  return (
    GeminiQuestionService(
      apiKey: 'k',
      model: 'principal',
      fallbackModels: const ['reserva'],
      client: client,
      sleep: (_) async {},
    ),
    calls,
  );
}

void main() {
  test('503 é repetido até dar certo', () async {
    final (s, calls) = _service([
      _err(503),
      _err(503),
      http.Response(_okBody(), 200),
    ]);
    final status = <String>[];
    final qs = await s.fetchQuestions(onStatus: status.add);
    expect(qs, hasLength(11));
    expect(calls, ['principal', 'principal', 'principal']);
    expect(status, isNotEmpty);
  });

  test('principal sempre 503 → usa o modelo reserva', () async {
    final (s, calls) = _service([
      _err(503),
      _err(503),
      _err(503),
      http.Response(_okBody(), 200),
    ]);
    expect(await s.fetchQuestions(), hasLength(11));
    expect(calls, ['principal', 'principal', 'principal', 'reserva']);
  });

  test('429 pula direto para o reserva', () async {
    final (s, calls) = _service([_err(429), http.Response(_okBody(), 200)]);
    expect(await s.fetchQuestions(), hasLength(11));
    expect(calls, ['principal', 'reserva']);
  });

  test('403 (chave inválida) falha na hora, sem repetir', () async {
    final (s, calls) = _service([_err(403)]);
    await expectLater(
      s.fetchQuestions(),
      throwsA(isA<QuestionServiceException>()),
    );
    expect(calls, ['principal']);
  });

  test('tudo 503 → erro amigável de sobrecarga', () async {
    final (s, calls) = _service(List.generate(6, (_) => _err(503)));
    await expectLater(
      s.fetchQuestions(),
      throwsA(
        isA<QuestionServiceException>().having(
          (e) => e.message,
          'message',
          contains('sobrecarregados'),
        ),
      ),
    );
    expect(calls, hasLength(6));
  });
}
