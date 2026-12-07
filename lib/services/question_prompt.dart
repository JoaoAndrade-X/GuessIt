import 'dart:convert';
import 'dart:math';

import '../models/question.dart';
import 'question_history.dart';
import 'question_service.dart';

/// Prompt e validação das perguntas, separados do transporte HTTP.

/// Quantas perguntas recentes vão no prompt como "não repita".
const _avoidInPrompt = 50;

/// Subtemas bem específicos: um sorteado para cada pergunta, para
/// fugir das mesmas curiosidades "manjadas" de sempre.
const _subtopics = [
  // natureza e animais
  'mamíferos marinhos', 'insetos', 'aves', 'répteis', 'peixes de água doce',
  'animais da Amazônia', 'animais da savana africana', 'dinossauros',
  'cachorros e raças', 'gatos', 'abelhas e mel', 'tubarões', 'baleias',
  'árvores', 'flores e plantas', 'fungos e cogumelos', 'florestas',
  'vulcões', 'terremotos', 'oceanos', 'rios do Brasil', 'rios do mundo',
  'lagos', 'desertos', 'montanhas', 'cavernas', 'ilhas', 'clima e chuvas',
  'furacões e tornados', 'geleiras e polos',
  'biodiversidade (número de espécies)',
  // ciência e corpo
  'corpo humano: ossos e músculos', 'corpo humano: coração e sangue',
  'cérebro', 'dentes', 'olhos e visão', 'sono', 'genética e DNA',
  'química e elementos da tabela periódica', 'física e velocidades',
  'temperaturas extremas', 'medicina e vacinas', 'nutrição e calorias',
  'matemática curiosa', 'microbiologia',
  // espaço
  'Sistema Solar', 'luas e satélites', 'estrelas', 'missões espaciais',
  'astronautas', 'a Lua', 'Marte', 'telescópios',
  // geografia e sociedade
  'países e fronteiras', 'capitais', 'cidades brasileiras',
  'estados brasileiros', 'população', 'idiomas do mundo', 'bandeiras',
  'Europa', 'Ásia', 'África', 'América do Sul', 'Oceania', 'Japão',
  'Estados Unidos', 'Portugal', 'pontes', 'arranha-céus', 'túneis',
  'estradas e rodovias', 'metrôs', 'aeroportos', 'portos e navios',
  'trens', 'aviação', 'carros e Fórmula 1',
  // história
  'Brasil Colônia', 'Império do Brasil', 'República brasileira',
  'Antiguidade (Egito, Grécia, Roma)', 'Idade Média', 'Grandes Navegações',
  'Revolução Industrial', 'Primeira Guerra Mundial', 'Segunda Guerra Mundial',
  'Guerra Fria', 'reis e rainhas', 'pirâmides e monumentos antigos',
  'descobertas arqueológicas', 'invenções do século XIX',
  'invenções do século XX', 'história da medicina',
  // cultura
  'futebol brasileiro', 'Copa do Mundo', 'Olimpíadas', 'basquete e NBA',
  'tênis', 'vôlei', 'natação', 'atletismo e recordes', 'xadrez',
  'música brasileira', 'rock', 'música clássica', 'instrumentos musicais',
  'cinema de Hollywood', 'animações', 'Oscar', 'séries de TV',
  'novelas brasileiras', 'videogames', 'histórias em quadrinhos',
  'livros e escritores', 'literatura brasileira', 'pintura e museus',
  'teatro e ópera', 'Carnaval', 'festas populares', 'religiões e templos',
  'mitologia', 'brinquedos e jogos de tabuleiro', 'moda',
  // dia a dia
  'culinária brasileira', 'frutas', 'café', 'chocolate', 'pão e massas',
  'queijos', 'bebidas', 'fast food e marcas famosas', 'dinheiro e moedas',
  'economia brasileira', 'empresas e marcas', 'internet', 'celulares',
  'computadores', 'redes sociais', 'robôs e inteligência artificial',
  'energia e eletricidade', 'água e saneamento', 'construção civil',
  'recordes mundiais famosos',
  'medidas do cotidiano', 'tempo e calendários', 'correios e cartas',
  'profissões', 'escola e universidades', 'leis e Constituição',
];

/// Tipos de número pedidos, para variar além de "em que ano…?".
const _angles = [
  'uma quantidade (quantos/quantas)',
  'uma medida (tamanho, altura, distância ou peso)',
  'um ano',
  'uma duração (dias, horas, minutos ou anos)',
  'uma quantidade (quantos/quantas)',
  'uma porcentagem ou proporção (em número inteiro)',
  'uma medida (tamanho, altura, distância ou peso)',
  'uma idade ou velocidade',
];

/// Monta o pedido de [count] perguntas. Cada pergunta recebe um subtema e um
/// tipo de número sorteados; [recent] entra como lista de "não repita".
String buildQuestionPrompt({
  required int count,
  required List<String> recent,
  required Random random,
}) {
  final topics = List.of(_subtopics)..shuffle(random);
  final plan = [
    for (var i = 0; i < count; i++)
      '${i + 1}. tema: ${topics[i % topics.length]} — resposta: '
          '${_angles[random.nextInt(_angles.length)]}',
  ].join('\n');
  final avoid = recent.length > _avoidInPrompt
      ? recent.sublist(recent.length - _avoidInPrompt)
      : recent;
  final avoidBlock = avoid.isEmpty
      ? ''
      : '\nPERGUNTAS JÁ USADAS EM PARTIDAS ANTERIORES — NÃO repita nenhuma '
            'delas, nem o mesmo fato com outras palavras:\n'
            '${avoid.map((q) => '- $q').join('\n')}\n';
  // Muda a cada pedido: ajuda a IA a não cair sempre na mesma saída.
  final seed = random.nextInt(1 << 30);
  return '''
Você está criando perguntas para um jogo presencial de palpites numéricos em português do Brasil, com a regra "mais perto sem passar".

Gere EXATAMENTE $count perguntas de conhecimentos gerais, uma para cada item do plano abaixo, na mesma ordem (código da partida: $seed).

PLANO (tema e tipo de resposta de cada pergunta):
$plan

VARIEDADE (muito importante — o jogo é jogado várias vezes pelas mesmas pessoas):
- Cada pergunta deve ser sobre algo CONHECIDO do público geral (um lugar, animal, objeto, pessoa ou evento famoso), sobre o qual um grupo de amigos consiga dar um palpite razoável. Nada de detalhes obscuros (episódios específicos, medidas de partes de objetos, médias que ninguém mediu).
- O fato deve ser BEM DOCUMENTADO (com número que está na Wikipédia) e você precisa ter CERTEZA do valor. Se não tiver certeza, use outro fato do tema. Nunca invente nomes, eventos ou recordes.
- Revise cada pergunta antes de responder: a unidade da "resposta" é exatamente a do enunciado e a "unidade"; a resposta não aparece no enunciado (nem por extenso, como "mil").
- Nada de pergunta que se resolve com conta usando dados do próprio enunciado (ex.: "quantos anos de 1964 até 2024?") nem de resposta óbvia (ex.: "100%", "todas").
$avoidBlock
Requisitos:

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
- "unidade": OBRIGATÓRIA e nunca vazia; a mesma unidade citada/implícita no enunciado, em português (ex.: "metros", "centímetros", "anos", "kg", "unidades"). Para um ano do calendário use "ano".
- "resposta": apenas o número inteiro, sem texto, sem pontos ou vírgulas.
- "curiosidade": explicação ou curiosidade curta (máx. 200 caracteres) para mostrar na revelação; pode citar o valor exato com decimais.
- Não repita perguntas nem temas idênticos.

Responda somente com o JSON no formato {"perguntas": [ ... ]}.
''';
}

/// Valida o JSON de perguntas devolvido pela IA ({"perguntas": [...]} ou
/// uma lista). Perguntas malformadas, com resposta não inteira, que
/// entregam a resposta, já usadas ([exclude]) ou repetidas são descartadas.
List<Question> parseQuestionsJson(
  String text, {
  int count = 11,
  Set<String> exclude = const {},
}) {
  const invalid = QuestionServiceException(
    'A IA devolveu um formato inesperado. Toque em "Tentar novamente".',
  );
  try {
    // Remove cercas ```json ... ``` caso o modelo as inclua.
    text = text
        .trim()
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
    final seen = {...exclude};
    for (final item in items) {
      if (item is! Map) continue;
      try {
        final q = Question.fromJson(Map<String, dynamic>.from(item));
        if (givesAnswerAway(q)) continue;
        if (seen.add(normalizeQuestion(q.pergunta))) questions.add(q);
      } on FormatException {
        // ignora itens malformados ou com resposta não inteira;
        // a quantidade é validada abaixo
      }
    }

    if (questions.length < count) {
      throw QuestionServiceException(
        'A IA gerou apenas ${questions.length} perguntas válidas '
        '(inéditas e com resposta inteira) de $count. '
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

/// A IA às vezes entrega a resposta no enunciado: o próprio número
/// ("polígono de 1000 lados") ou uma conta com números dele ("quantos anos
/// de 1931 até 2024?"). Respostas zero/negativas também não servem para o
/// jogo. Essas perguntas são descartadas.
bool givesAnswerAway(Question q) {
  if (q.resposta <= 0) return true;
  final text = q.pergunta.replaceAllMapped(
    RegExp(r'(\d)[.\s](?=\d{3}\b)'),
    (m) => m[1]!,
  );
  final numbers = [
    for (final m in RegExp(r'\d+').allMatches(text)) int.parse(m[0]!),
  ];
  // "1", "3"… aparecem à toa no enunciado; só conta a partir de 10.
  if (q.resposta >= 10 && numbers.contains(q.resposta)) return true;
  for (final a in numbers) {
    for (final b in numbers) {
      if (a > b && b >= 100 && a - b == q.resposta) return true;
    }
  }
  return false;
}
