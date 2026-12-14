import 'package:flutter/material.dart';

class GradientBackground extends StatelessWidget {
  const GradientBackground({super.key, required this.child, this.colors});

  final Widget child;
  final List<Color>? colors;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors:
              colors ??
              <Color>[
                scheme.primary.withValues(alpha: 0.10),
                scheme.surface.withValues(alpha: 0.0),
                scheme.secondary.withValues(alpha: 0.06),
              ],
          stops: const <double>[0, 0.55, 1],
        ),
      ),
      child: child,
    );
  }
}
