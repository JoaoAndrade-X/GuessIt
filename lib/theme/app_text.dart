import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Tipografia: Fredoka (arredondada, divertida) para títulos e números;
/// Nunito para texto corrido.
class AppText {
  const AppText._();

  static const display = 'Fredoka';
  static const body = 'Nunito';

  static TextStyle title(
    double size, {
    Color color = AppColors.text,
    FontWeight weight = FontWeight.w700,
    double? height,
  }) => TextStyle(
    fontFamily: display,
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height ?? 1.15,
    letterSpacing: 0.2,
  );

  static TextStyle text(
    double size, {
    Color color = AppColors.text,
    FontWeight weight = FontWeight.w600,
    double? height,
  }) => TextStyle(
    fontFamily: body,
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
  );

  /// Rótulos em caixa alta, espaçados (ex.: "VEZ DE").
  static TextStyle label(double size, {Color color = AppColors.textMuted}) =>
      TextStyle(
        fontFamily: body,
        fontSize: size,
        fontWeight: FontWeight.w900,
        color: color,
        letterSpacing: 1.6,
      );
}
