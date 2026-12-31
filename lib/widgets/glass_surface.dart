import 'dart:ui';

import 'package:flutter/material.dart';

class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.child,
    this.borderRadius,
    this.shape = BoxShape.rectangle,
    this.padding,
    this.blur = 16,
    this.tintOpacity = 0.16,
    this.borderOpacity = 0.35,
  });

  final Widget child;
  final BorderRadius? borderRadius;
  final BoxShape shape;
  final EdgeInsetsGeometry? padding;
  final double blur;
  final double tintOpacity;
  final double borderOpacity;

  @override
  Widget build(BuildContext context) {
    final effectiveRadius =
        shape == BoxShape.circle ? null : (borderRadius ?? BorderRadius.circular(24));

    final content = BackdropFilter(
      filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
      child: Container(
        padding: padding,
        decoration: BoxDecoration(
          shape: shape,
          borderRadius: effectiveRadius,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.white.withValues(alpha: tintOpacity + 0.08),
              Colors.white.withValues(alpha: tintOpacity * 0.5),
            ],
          ),
          border: Border.all(
            color: Colors.white.withValues(alpha: borderOpacity),
            width: 1.2,
          ),
        ),
        child: child,
      ),
    );

    if (shape == BoxShape.circle) {
      return ClipOval(child: content);
    }
    return ClipRRect(
      borderRadius: effectiveRadius!,
      child: content,
    );
  }
}
