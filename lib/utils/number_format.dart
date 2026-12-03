// Formatação e leitura de números inteiros no padrão pt-BR
// (ponto como separador de milhar).

/// Formata [value]. Números com até 4 dígitos (ex.: anos) ficam sem
/// separador; acima disso usa ponto de milhar: `299.792`.
String formatNumber(int value) {
  final digits = value.abs().toString();
  var text = digits;
  if (digits.length > 4) {
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('.');
      buffer.write(digits[i]);
    }
    text = buffer.toString();
  }
  return value < 0 ? '-$text' : text;
}

/// Converte o texto digitado em inteiro. Retorna `null` se inválido.
///
/// Pontos são aceitos apenas como separador de milhar (`1.500` → 1500).
/// Decimais (`2,5`, `8.5`) são rejeitados.
int? parseGuess(String input) {
  final text = input.trim().replaceAll(' ', '');
  if (text.isEmpty) return null;
  if (RegExp(r'^-?\d+$').hasMatch(text)) return int.tryParse(text);
  if (RegExp(r'^-?\d{1,3}(\.\d{3})+$').hasMatch(text)) {
    return int.tryParse(text.replaceAll('.', ''));
  }
  return null;
}

/// Ex.: `"8849 metros"`.
String formatWithUnit(int value, String unit) =>
    unit.isEmpty ? formatNumber(value) : '${formatNumber(value)} $unit';
