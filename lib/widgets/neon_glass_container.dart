import 'dart:ui';
import 'package:flutter/material.dart';

/// A production-ready, reusable glassmorphism container with optional neon borders.
/// Used for chat bubbles, dashboard cards, and input fields.
class NeonGlassContainer extends StatelessWidget {
  final Widget child;
  final double width;
  final double? height;
  final double borderRadius;
  final double blur;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final Color baseColor;
  final Color borderColor;
  final double borderOpacity;

  const NeonGlassContainer({
    super.key,
    required this.child,
    this.width = double.infinity,
    this.height,
    this.borderRadius = 16.0,
    this.blur = 15.0,
    this.padding = const EdgeInsets.all(16.0),
    this.margin = EdgeInsets.zero,
  this.baseColor = Colors.transparent,
  this.borderColor = Colors.transparent,
  this.borderOpacity = 0.3,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final effectiveBaseColor =
        baseColor == Colors.transparent ? theme.colorScheme.surface : baseColor;
    final effectiveBorderColor = borderColor == Colors.transparent
        ? theme.colorScheme.outlineVariant
        : borderColor;

    return Padding(
      padding: margin,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: Container(
            width: width,
            height: height,
            padding: padding,
            decoration: BoxDecoration(
              color: effectiveBaseColor.withValues(alpha: 0.92),
              borderRadius: BorderRadius.circular(borderRadius),
              border: Border.all(
                color: effectiveBorderColor.withValues(alpha: borderOpacity),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: theme.colorScheme.shadow.withValues(alpha: 0.10),
                  blurRadius: 12,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}
