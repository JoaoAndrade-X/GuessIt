import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:guessit/services/groq_question_service.dart';
import 'package:guessit/services/question_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:guessit/services/question_history.dart';
import 'package:shared_preferences/shared_preferences.dart';

String _ok() => jsonEncode({
  'choices': [
    {
      'message': {
        'role': 'assistant',
        'content': jsonEncode({
          'perguntas': List.generate(
            16,
            (i) => {
              'pergunta': 'Pergunta ${String.fromCharCode(65 + i)}?',
              'unidade': 'u',
              'resposta': i,
              'curiosidade': '',
            },
          ),
        }),
      },
    },
  ],
});

http.Response _err(int code, String message, {String? codeName}) =>
    http.Response(
      jsonEncode({
        'error': {'message': message, 'code': ?codeName},
      }),
      code,
    );

(GroqQuestionService, List<http.Request>) _service(
  List<http.Response> replies,
) {
  final calls = <http.Request>[];
  var i = 0;
  return (
    GroqQuestionService(
      apiKey: 'k',
      model: 'm',
      client: MockClient((req) async {
        calls.add(req);
        return replies[i++];
      }),
      sleep: (_) async {},
    ),
    calls,
  );
}

void main() {
  test('pede JSON com chave Bearer e devolve 11 perguntas', () async {
    final (s, calls) = _service([http.Response(_ok(), 200)]);
    final qs = await s.fetchQuestions();
    expect(qs, hasLength(11));
    final req = calls.single;
    expect(req.headers['Authorization'], 'Bearer k');
    final body = jsonDecode(req.body) as Map;
    expect(body['model'], 'm');
    expect(body['response_format'], {'type': 'json_object'});
    expect(body['messages'][0]['content'], contains('PLANO'));
  });

  test('429 por minuto e 503 são repetidos', () async {
    final (s, calls) = _service([
      _err(429, 'Rate limit reached ... tokens per minute (TPM)'),
      _err(503, 'over capacity'),
      http.Response(_ok(), 200),
    ]);
    expect(await s.fetchQuestions(), hasLength(11));
    expect(calls, hasLength(3));
  });

  test('JSON inválido gerado (json_validate_failed) é repetido', () async {
    final (s, calls) = _service([
      _err(400, 'Failed to generate JSON', codeName: 'json_validate_failed'),
      http.Response(_ok(), 200),
    ]);
    expect(await s.fetchQuestions(), hasLength(11));
    expect(calls, hasLength(2));
  });

  test('chave inválida falha na hora', () async {
    final (s, calls) = _service([_err(401, 'Invalid API Key')]);
    await expectLater(
      s.fetchQuestions(),
      throwsA(
        isA<QuestionServiceException>().having(
          (e) => e.message,
          'message',
          contains('GROQ_API_KEY'),
        ),
      ),
    );
    expect(calls, hasLength(1));
  });

  test('limite diário esgotado não repete', () async {
    final (s, calls) = _service([
      _err(429, 'Rate limit reached ... requests per day (RPD)'),
    ]);
    await expectLater(
      s.fetchQuestions(),
      throwsA(isA<QuestionServiceException>()),
    );
    expect(calls, hasLength(1));
  });

  test(
    'prompt traz perguntas a evitar e salva as novas no histórico',
    () async {
      SharedPreferences.setMockInitialValues({
        'recent_questions': ['Quantos ossos tem o corpo humano adulto?'],
      });
      String? prompt;
      final s = GroqQuestionService(
        apiKey: 'k',
        model: 'm',
        history: QuestionHistory(),
        client: MockClient((req) async {
          final body = jsonDecode(req.body) as Map<String, dynamic>;
          prompt = body['messages'][0]['content'] as String;
          return http.Response(_ok(), 200);
        }),
        sleep: (_) async {},
      );
      final qs = await s.fetchQuestions();
      expect(prompt, contains('Quantos ossos tem o corpo humano adulto?'));
      final saved = await QuestionHistory().load();
      expect(saved, hasLength(12));
      expect(saved.last, qs.last.pergunta);
    },
  );

  test('com API_URL vai para o backend, sem chave', () async {
    final calls = <http.Request>[];
    final s = GroqQuestionService(
      apiUrl: 'https://api.exemplo.dev/',
      model: 'm',
      client: MockClient((req) async {
        calls.add(req);
        return http.Response(_ok(), 200);
      }),
      sleep: (_) async {},
    );
    expect(await s.fetchQuestions(), hasLength(11));
    expect(calls.single.url.toString(), 'https://api.exemplo.dev/questions');
    expect(calls.single.headers.containsKey('Authorization'), isFalse);
  });
}
