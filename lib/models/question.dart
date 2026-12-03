/// Uma pergunta com resposta numérica exata.
class Question {
  const Question({
    required this.pergunta,
    required this.unidade,
    required this.resposta,
    required this.curiosidade,
  });

  final String pergunta;
  final String unidade;

  /// Sempre inteira: perguntas devem ser formuladas para resposta inteira.
  final int resposta;
  final String curiosidade;

  /// Constrói a partir do JSON vindo da IA. Aceita `curiosidade` ou
  /// `explicacao` e `resposta` como número ou string numérica.
  /// Lança [FormatException] se o item for inválido — inclusive quando a
  /// resposta não é um número inteiro (pergunta mal formulada).
  factory Question.fromJson(Map<String, dynamic> json) {
    final pergunta = (json['pergunta'] ?? '').toString().trim();
    final unidade = (json['unidade'] ?? '').toString().trim();
    final curiosidade = (json['curiosidade'] ?? json['explicacao'] ?? '')
        .toString()
        .trim();

    final raw = json['resposta'];
    num? parsed;
    if (raw is num) {
      parsed = raw;
    } else if (raw is String) {
      parsed = num.tryParse(raw.trim());
    }

    if (pergunta.isEmpty) {
      throw const FormatException('Pergunta vazia.');
    }
    if (parsed == null || parsed.isNaN || parsed.isInfinite) {
      throw FormatException('Resposta numérica inválida: $raw');
    }
    if (parsed != parsed.roundToDouble()) {
      throw FormatException('Resposta não inteira: $raw');
    }
    final resposta = parsed.toInt();
    return Question(
      pergunta: pergunta,
      unidade: unidade,
      resposta: resposta,
      curiosidade: curiosidade,
    );
  }

  Map<String, dynamic> toJson() => {
    'pergunta': pergunta,
    'unidade': unidade,
    'resposta': resposta,
    'curiosidade': curiosidade,
  };
}
