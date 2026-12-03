import 'package:flutter/material.dart';

/// Avatar divertido: emoji de bichinho sobre um círculo colorido.
/// Cor e emoji são estáveis pela posição do jogador na lista.
class PlayerAvatar extends StatelessWidget {
  const PlayerAvatar({
    super.key,
    required this.name,
    required this.index,
    this.radius = 22,
    this.ring = false,
  });

  final String name;
  final int index;
  final double radius;

  /// Anel branco ao redor (destaque).
  final bool ring;

  static const _colors = [
    Color(0xFFFF4D8D),
    Color(0xFF3DB8FF),
    Color(0xFF2EE6A6),
    Color(0xFFFF8A3D),
    Color(0xFF8B5CFF),
    Color(0xFFFFC93F),
    Color(0xFFFF5470),
    Color(0xFF00C2C7),
    Color(0xFFB66DFF),
    Color(0xFF7BD34B),
    Color(0xFFFF7AC6),
    Color(0xFF5C7CFF),
  ];

  static const _emojis = [
    '🦊',
    '🐸',
    '🐼',
    '🦄',
    '🐙',
    '🐯',
    '🐵',
    '🐧',
    '🐨',
    '🦁',
    '🐷',
    '🐰',
  ];

  static Color colorFor(int index) => _colors[index % _colors.length];
  static String emojiFor(int index) => _emojis[index % _emojis.length];

  @override
  Widget build(BuildContext context) {
    final color = colorFor(index);
    return Semantics(
      label: name,
      child: Container(
        width: radius * 2,
        height: radius * 2,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color.lerp(color, Colors.white, 0.25)!, color],
          ),
          border: ring
              ? Border.all(color: Colors.white, width: radius * 0.1)
              : null,
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.45),
              blurRadius: radius * 0.6,
              offset: Offset(0, radius * 0.15),
            ),
          ],
        ),
        child: Text(
          emojiFor(index),
          style: TextStyle(fontSize: radius * 1.05, height: 1.1),
        ),
      ),
    );
  }
}
