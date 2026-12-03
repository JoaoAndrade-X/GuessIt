import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_text.dart';

/// Botão "3D" que afunda ao ser pressionado.
class ChunkyButton extends StatefulWidget {
  const ChunkyButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.color = AppColors.pink,
    this.height = 60,
    this.expand = true,
    this.fontSize = 20,
  });

  /// Botão quadrado só com ícone.
  const ChunkyButton.icon({
    super.key,
    required IconData this.icon,
    required this.onPressed,
    this.color = AppColors.mint,
    this.height = 60,
  }) : label = null,
       expand = false,
       fontSize = 20;

  final String? label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final Color color;
  final double height;
  final bool expand;
  final double fontSize;

  @override
  State<ChunkyButton> createState() => _ChunkyButtonState();
}

class _ChunkyButtonState extends State<ChunkyButton> {
  static const _depth = 6.0;
  bool _pressed = false;

  bool get _enabled => widget.onPressed != null;

  void _set(bool v) {
    if (_enabled && _pressed != v) setState(() => _pressed = v);
  }

  @override
  Widget build(BuildContext context) {
    final face = _enabled ? widget.color : const Color(0xFF3B2E5E);
    final shadow = _enabled
        ? AppColors.darken(widget.color)
        : const Color(0xFF261C40);
    final fg = _enabled ? AppColors.onColor(face) : AppColors.textFaint;
    final offset = _pressed ? _depth : 0.0;

    final content = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (widget.icon != null)
          Icon(widget.icon, color: fg, size: widget.label == null ? 28 : 24),
        if (widget.icon != null && widget.label != null)
          const SizedBox(width: 10),
        if (widget.label != null)
          Flexible(
            child: Text(
              widget.label!,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: AppText.title(
                widget.fontSize,
                color: fg,
                weight: FontWeight.w600,
              ),
            ),
          ),
      ],
    );

    return Semantics(
      button: true,
      enabled: _enabled,
      label: widget.label,
      child: MouseRegion(
        cursor: _enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
        child: GestureDetector(
          onTapDown: (_) => _set(true),
          onTapUp: (_) => _set(false),
          onTapCancel: () => _set(false),
          onTap: _enabled
              ? () {
                  HapticFeedback.lightImpact();
                  widget.onPressed!();
                }
              : null,
          child: SizedBox(
            height: widget.height + _depth,
            width: widget.expand ? double.infinity : widget.height,
            child: Stack(
              children: [
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: widget.height,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: shadow,
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                ),
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 70),
                  left: 0,
                  right: 0,
                  top: offset,
                  height: widget.height,
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: widget.label == null ? 0 : 16,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color.lerp(face, Colors.white, 0.12)!, face],
                      ),
                    ),
                    alignment: Alignment.center,
                    child: content,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
