import 'package:shared_preferences/shared_preferences.dart';

/// Guarda as perguntas das últimas partidas para a IA não repeti-las.
class QuestionHistory {
  QuestionHistory({this.maxSize = 120});

  static const _key = 'recent_questions';
  final int maxSize;

  Future<List<String>> load() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_key) ?? const [];
  }

  /// Adiciona [questions] (mais recentes no fim), mantendo só as últimas
  /// [maxSize].
  Future<void> add(Iterable<String> questions) async {
    final prefs = await SharedPreferences.getInstance();
    final all = [...?prefs.getStringList(_key), ...questions];
    final trimmed = all.length > maxSize
        ? all.sublist(all.length - maxSize)
        : all;
    await prefs.setStringList(_key, trimmed);
  }
}

/// Normaliza o enunciado para comparar perguntas (sem acento, caixa,
/// pontuação).
String normalizeQuestion(String text) {
  const from = 'áàâãäéèêëíìîïóòôõöúùûüçñ';
  const to = 'aaaaaeeeeiiiiooooouuuucn';
  final lower = text.toLowerCase();
  final buf = StringBuffer();
  for (final ch in lower.split('')) {
    final i = from.indexOf(ch);
    buf.write(i >= 0 ? to[i] : ch);
  }
  return buf
      .toString()
      .replaceAll(RegExp(r'[^a-z0-9 ]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}
