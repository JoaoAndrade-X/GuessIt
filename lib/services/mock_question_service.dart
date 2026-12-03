import 'dart:math';

import '../models/question.dart';
import 'question_service.dart';

/// Perguntas offline para testar o fluxo completo sem gastar cota da API.
class MockQuestionService implements QuestionService {
  MockQuestionService({
    this.delay = const Duration(milliseconds: 700),
    Random? random,
    this.shuffle = true,
  }) : _random = random ?? Random();

  final Duration delay;
  final bool shuffle;
  final Random _random;

  static const List<Question> pool = [
    Question(
      pergunta: 'Em que ano o ser humano pisou na Lua pela primeira vez?',
      unidade: 'ano',
      resposta: 1969,
      curiosidade: 'Neil Armstrong e Buzz Aldrin pousaram com a Apollo 11 em 20 de julho de 1969.',
    ),
    Question(
      pergunta: 'Qual é a altitude oficial do Monte Everest?',
      unidade: 'metros',
      resposta: 8849,
      curiosidade:
          'A medição de 8.848,86 m foi anunciada por China e Nepal em 2020.',
    ),
    Question(
      pergunta: 'Quantos ossos tem o corpo humano adulto?',
      unidade: 'ossos',
      resposta: 206,
      curiosidade: 'Bebês nascem com cerca de 300 ossos; vários se fundem com o crescimento.',
    ),
    Question(
      pergunta: 'Quantas teclas tem um piano padrão?',
      unidade: 'teclas',
      resposta: 88,
      curiosidade: 'São 52 teclas brancas e 36 pretas.',
    ),
    Question(
      pergunta: 'Em que ano foi proclamada a Independência do Brasil?',
      unidade: 'ano',
      resposta: 1822,
      curiosidade: 'Dom Pedro I proclamou a independência às margens do riacho Ipiranga, em 7 de setembro.',
    ),
    Question(
      pergunta: 'Quantos países são membros da ONU?',
      unidade: 'países',
      resposta: 193,
      curiosidade: 'O Sudão do Sul foi o último a entrar, em 2011.',
    ),
    Question(
      pergunta: 'Quantos estados tem o Brasil (sem contar o Distrito Federal)?',
      unidade: 'estados',
      resposta: 26,
      curiosidade: 'Com o Distrito Federal, são 27 unidades federativas.',
    ),
    Question(
      pergunta:
          'Quantos minutos dura uma partida de rúgbi (tempo regulamentar)?',
      unidade: 'minutos',
      resposta: 80,
      curiosidade: 'São dois tempos de 40 minutos.',
    ),
    Question(
      pergunta: 'Qual é a temperatura de ebulição da água ao nível do mar em graus Fahrenheit?',
      unidade: '°F',
      resposta: 212,
      curiosidade: 'Equivale a 100 °C.',
    ),
    Question(
      pergunta: 'Quantos corações tem um polvo?',
      unidade: 'corações',
      resposta: 3,
      curiosidade:
          'Dois bombeiam sangue para as brânquias e um para o resto do corpo.',
    ),
    Question(
      pergunta: 'Em que ano Brasília foi inaugurada?',
      unidade: 'ano',
      resposta: 1960,
      curiosidade:
          'Foi inaugurada em 21 de abril de 1960, por Juscelino Kubitschek.',
    ),
    Question(
      pergunta: 'Quantas casas tem um tabuleiro de xadrez?',
      unidade: 'casas',
      resposta: 64,
      curiosidade: 'É uma grade de 8 × 8.',
    ),
    Question(
      pergunta: 'Quantos dentes tem um adulto com a dentição completa (incluindo sisos)?',
      unidade: 'dentes',
      resposta: 32,
      curiosidade: 'Na dentição de leite são 20 dentes.',
    ),
    Question(
      pergunta:
          'Qual é a altura total do Cristo Redentor, incluindo o pedestal?',
      unidade: 'metros',
      resposta: 38,
      curiosidade: 'A estátua tem 30 m e o pedestal, 8 m.',
    ),
    Question(
      pergunta:
          'Quantos elementos químicos a tabela periódica tem oficialmente?',
      unidade: 'elementos',
      resposta: 118,
      curiosidade: 'O último nomeado foi o oganessônio (Og), em 2016.',
    ),
    Question(
      pergunta: 'Em que ano caiu o Muro de Berlim?',
      unidade: 'ano',
      resposta: 1989,
      curiosidade: 'A queda ocorreu em 9 de novembro de 1989.',
    ),
    Question(
      pergunta: 'Qual é a distância oficial de uma maratona, em metros?',
      unidade: 'metros',
      resposta: 42195,
      curiosidade: 'São 42,195 km, distância padronizada a partir dos Jogos de Londres de 1908.',
    ),
    Question(
      pergunta: 'Quantas cordas tem um violino?',
      unidade: 'cordas',
      resposta: 4,
      curiosidade: 'Afinadas em sol, ré, lá e mi.',
    ),
    Question(
      pergunta: 'Quantos anos durou a Guerra dos Cem Anos?',
      unidade: 'anos',
      resposta: 116,
      curiosidade: 'Ela foi de 1337 a 1453, entre Inglaterra e França.',
    ),
    Question(
      pergunta:
          'Quantos jogadores titulares um time de vôlei de quadra tem em jogo?',
      unidade: 'jogadores',
      resposta: 6,
      curiosidade: 'O líbero é um dos seis em quadra quando entra.',
    ),
    Question(
      pergunta: 'Quantas Copas do Mundo masculinas de futebol o Brasil venceu?',
      unidade: 'títulos',
      resposta: 5,
      curiosidade: '1958, 1962, 1970, 1994 e 2002.',
    ),
    Question(
      pergunta: 'Quantos lados tem um hexágono?',
      unidade: 'lados',
      resposta: 6,
      curiosidade:
          'Favos de mel usam hexágonos por serem eficientes em espaço.',
    ),
    Question(
      pergunta: 'Em que ano Pedro Álvares Cabral chegou ao Brasil?',
      unidade: 'ano',
      resposta: 1500,
      curiosidade: 'A esquadra chegou em 22 de abril de 1500.',
    ),
    Question(
      pergunta: 'Quantos quilômetros por segundo a luz percorre no vácuo (arredondado)?',
      unidade: 'km/s',
      resposta: 299792,
      curiosidade: 'O valor exato é 299.792.458 m/s.',
    ),
  ];

  @override
  Future<List<Question>> fetchQuestions({
    int count = 11,
    void Function(String status)? onStatus,
  }) async {
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    final list = List.of(pool);
    if (shuffle) list.shuffle(_random);
    return list.take(count).toList();
  }
}
