import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:guessit/services/gemini_question_service.dart';
import 'package:guessit/services/question_service.dart';

String _wrap(String text) => jsonEncode({
  'candidates': [
    {
      'content': {
        'parts': [
          {'text': text},
        ],
      },
    },
  ],
});

Map<String, dynamic> _q(int i) => {
  'pergunta': 'Pergunta $i?',
  'unidade': 'unidades',
  'resposta': i,
  'curiosidade': 'c$i',
};

void main() {
  test('parseia 11 perguntas com resposta numérica', () {
    final body = _wrap(jsonEncode({'perguntas': List.generate(11, _q)}));
    final qs = parseGeminiResponse(body);
    expect(qs, hasLength(11));
    expect(qs[3].resposta, 3.0);
  });

  test('aceita cercas markdown, "explicacao" e resposta em string', () {
    final items = List.generate(11, _q);
    items[0] = {
      'pergunta': 'X?',
      'unidade': 'metros',
      'resposta': '42195',
      'explicacao': 'maratona',
    };
    final body = _wrap('```json\n${jsonEncode(items)}\n```');
    final qs = parseGeminiResponse(body);
    expect(qs.first.resposta, 42195);
    expect(qs.first.curiosidade, 'maratona');
  });

  test('aceita 12.0 como inteiro', () {
    final items = List.generate(11, _q);
    items[0] = {..._q(0), 'resposta': 12.0};
    expect(parseGeminiResponse(_wrap(jsonEncode(items))).first.resposta, 12);
  });

  test('descarta perguntas com resposta decimal e usa as reservas', () {
    final items = [
      {..._q(0), 'pergunta': 'Cabelo?', 'resposta': 5.62},
      ...List.generate(13, (i) => _q(i + 1)),
    ];
    final qs = parseGeminiResponse(_wrap(jsonEncode({'perguntas': items})));
    expect(qs, hasLength(11));
    expect(qs.any((q) => q.pergunta == 'Cabelo?'), isFalse);
  });

  test('erro se, sem as decimais, sobrarem menos de 11', () {
    final items = [
      ...List.generate(10, _q),
      {..._q(99), 'resposta': 1.5},
    ];
    expect(
      () => parseGeminiResponse(_wrap(jsonEncode(items))),
      throwsA(isA<QuestionServiceException>()),
    );
  });

  test('JSON inválido gera QuestionServiceException', () {
    expect(
      () => parseGeminiResponse(_wrap('isso não é json')),
      throwsA(isA<QuestionServiceException>()),
    );
  });

  test('menos de 11 perguntas válidas gera erro', () {
    final body = _wrap(jsonEncode({'perguntas': List.generate(5, _q)}));
    expect(
      () => parseGeminiResponse(body),
      throwsA(isA<QuestionServiceException>()),
    );
  });

  test('sem chave de API gera erro claro', () async {
    final service = GeminiQuestionService(apiKey: '', model: 'x');
    expect(service.fetchQuestions(), throwsA(isA<QuestionServiceException>()));
  });
}
