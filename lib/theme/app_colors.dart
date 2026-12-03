import 'package:flutter/material.dart';

/// Paleta "festa à noite": fundo índigo profundo com acentos neon.
class AppColors {
  const AppColors._();

  static const bgTop = Color(0xFF241056);
  static const bgBottom = Color(0xFF0D0726);
  static const surface = Color(0xFF231446);

  static const violet = Color(0xFF8B5CFF);
  static const pink = Color(0xFFFF4D8D);
  static const yellow = Color(0xFFFFD23F);
  static const mint = Color(0xFF2EE6A6);
  static const sky = Color(0xFF3DB8FF);
  static const orange = Color(0xFFFF8A3D);
  static const danger = Color(0xFFFF5470);

  static const text = Colors.white;
  static const textMuted = Color(0xB8FFFFFF);
  static const textFaint = Color(0x73FFFFFF);
  static const ink = Color(0xFF1B0F3B); // texto sobre amarelo/menta

  static const glass = Color(0x17FFFFFF);
  static const glassStrong = Color(0x26FFFFFF);
  static const glassBorder = Color(0x2EFFFFFF);

  /// Escurece uma cor (sombra dos botões 3D).
  static Color darken(Color c, [double amount = 0.18]) {
    final hsl = HSLColor.fromColor(c);
    return hsl
        .withLightness((hsl.lightness - amount).clamp(0.0, 1.0))
        .toColor();
  }

  /// Cor de texto legível sobre [background].
  static Color onColor(Color background) =>
      background.computeLuminance() > 0.5 ? ink : Colors.white;
}
