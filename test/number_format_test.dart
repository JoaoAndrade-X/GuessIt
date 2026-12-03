import 'package:flutter_test/flutter_test.dart';
import 'package:guessit/utils/number_format.dart';

void main() {
  test('parseGuess aceita só inteiros', () {
    expect(parseGuess('8'), 8);
    expect(parseGuess(' 1500 '), 1500);
    expect(parseGuess('1.500'), 1500);
    expect(parseGuess('299.792'), 299792);
    expect(parseGuess('-3'), -3);
    expect(parseGuess('2,5'), isNull);
    expect(parseGuess('8.5'), isNull);
    expect(parseGuess(''), isNull);
    expect(parseGuess('abc'), isNull);
  });

  test('formatNumber', () {
    expect(formatNumber(1969), '1969');
    expect(formatNumber(42195), '42.195');
    expect(formatNumber(299792), '299.792');
    expect(formatNumber(3), '3');
    expect(formatNumber(-12), '-12');
  });
}
