import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:guessit/services/groq_question_service.dart';
import 'package:guessit/services/question_history.dart';
import 'package:guessit/services/question_service.dart';

String _wrap(String text) => jsonEncode({
  'choices': [
    {
      'message': {'role': 'assistant', 'content': text},
    },
  ],
});

Map<String, dynamic> _q(int i) => {
  'pergunta': 'Pergunta ${String.fromCharCode(65 + i)}?',
  'unidade': 'unidades',
  'resposta': i + 1,
  'curiosidade': 'c$i',
};

void main() {
  test('parseia 11 perguntas com resposta numérica', () {
    final body = _wrap(jsonEncode({'perguntas': List.generate(11, _q)}));
    final qs = parseGroqResponse(body);
    expect(qs, hasLength(11));
    expect(qs[3].resposta, 4);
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
    final qs = parseGroqResponse(body);
    expect(qs.first.resposta, 42195);
    expect(qs.first.curiosidade, 'maratona');
  });

  test('aceita 12.0 como inteiro', () {
    final items = List.generate(11, _q);
    items[0] = {..._q(0), 'resposta': 12.0};
    expect(parseGroqResponse(_wrap(jsonEncode(items))).first.resposta, 12);
  });

  test('descarta perguntas com resposta decimal e usa as reservas', () {
    final items = [
      {..._q(0), 'pergunta': 'Cabelo?', 'resposta': 5.62},
      ...List.generate(13, (i) => _q(i + 1)),
    ];
    final qs = parseGroqResponse(_wrap(jsonEncode({'perguntas': items})));
    expect(qs, hasLength(11));
    expect(qs.any((q) => q.pergunta == 'Cabelo?'), isFalse);
  });

  test('erro se, sem as decimais, sobrarem menos de 11', () {
    final items = [
      ...List.generate(10, _q),
      {..._q(99), 'resposta': 1.5},
    ];
    expect(
      () => parseGroqResponse(_wrap(jsonEncode(items))),
      throwsA(isA<QuestionServiceException>()),
    );
  });

  test('JSON inválido gera QuestionServiceException', () {
    expect(
      () => parseGroqResponse(_wrap('isso não é json')),
      throwsA(isA<QuestionServiceException>()),
    );
  });

  test('menos de 11 perguntas válidas gera erro', () {
    final body = _wrap(jsonEncode({'perguntas': List.generate(5, _q)}));
    expect(
      () => parseGroqResponse(body),
      throwsA(isA<QuestionServiceException>()),
    );
  });

  test('sem chave de API gera erro claro', () async {
    final service = GroqQuestionService(apiKey: '', model: 'x');
    expect(service.fetchQuestions(), throwsA(isA<QuestionServiceException>()));
  });

  test('descarta perguntas repetidas e já usadas', () {
    String body(List<String> perguntas) => _wrap(
      jsonEncode({
        'perguntas': [
          for (final (i, p) in perguntas.indexed)
            {
              'pergunta': p,
              'unidade': 'u',
              'resposta': i + 1,
              'curiosidade': '',
            },
        ],
      }),
    );
    final qs = parseGroqResponse(
      body([
        'Quantas patas tem uma aranha?',
        'Quantas PATAS tem uma aranha',
        'Em que ano o homem pisou na Lua?',
        'Quantos dentes tem um tubarão?',
      ]),
      count: 2,
      exclude: {normalizeQuestion('Em que ano o homem pisou na Lua?')},
    );
    expect(qs.map((q) => q.pergunta), [
      'Quantas patas tem uma aranha?',
      'Quantos dentes tem um tubarão?',
    ]);
  });

  test('descarta pergunta que entrega a resposta', () {
    final qs = parseGroqResponse(
      _wrap(
        jsonEncode({
          'perguntas': [
            {
              'pergunta': 'Quantos lados tem um polígono de 1.000 lados?',
              'unidade': 'lados',
              'resposta': 1000,
              'curiosidade': '',
            },
            {
              'pergunta': 'Em que ano acabou a 2ª Guerra?',
              'unidade': 'ano',
              'resposta': 1945,
              'curiosidade': '',
            },
          ],
        }),
      ),
      count: 1,
    );
    expect(qs.single.resposta, 1945);
  });

  test('descarta conta com números do enunciado e resposta zero', () {
    Map<String, dynamic> q(String p, int r) => {
      'pergunta': p,
      'unidade': 'u',
      'resposta': r,
      'curiosidade': '',
    };
    final qs = parseGroqResponse(
      _wrap(
        jsonEncode({
          'perguntas': [
            q('Quantos anos se passaram de 1931 até 2024?', 93),
            q('Quanto mede a moeda de 1 centavo, em metros?', 0),
            q('Quantos dias durou o Cerco de Leningrado?', 872),
          ],
        }),
      ),
      count: 1,
    );
    expect(qs.single.resposta, 872);
  });
}
