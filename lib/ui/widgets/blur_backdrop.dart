import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

/// Fondo degradado con círculos difuminados para pantallas de acceso.
class BlurBackdrop extends StatelessWidget {
  const BlurBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                scheme.primary,
                Color.lerp(scheme.primary, scheme.tertiary, 0.55)!,
                scheme.tertiary,
              ],
            ),
          ),
        ),
        Positioned(
          top: -70,
          left: -50,
          child: _Blob(
            size: 240,
            color: scheme.secondary.withValues(alpha: isDark ? 0.35 : 0.55),
          ),
        ),
        Positioned(
          top: 160,
          right: -80,
          child: _Blob(
            size: 260,
            color: scheme.primary.withValues(alpha: 0.55),
          ),
        ),
        Positioned(
          bottom: -80,
          left: 30,
          child: _Blob(
            size: 230,
            color: scheme.tertiary.withValues(alpha: 0.55),
          ),
        ),
        Container(
          color: (isDark ? Colors.black : Colors.white)
              .withValues(alpha: isDark ? 0.25 : 0.18),
        ),
        child,
      ],
    );
  }
}

class _Blob extends StatelessWidget {
  const _Blob({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ImageFiltered(
      imageFilter: ui.ImageFilter.blur(sigmaX: 55, sigmaY: 55),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
    );
  }
}

/// Tarjeta tipo vidrio esmerilado.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 20,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: scheme.surface.withValues(alpha: isDark ? 0.68 : 0.78),
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(
              color: Colors.white.withValues(alpha: isDark ? 0.16 : 0.5),
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}
