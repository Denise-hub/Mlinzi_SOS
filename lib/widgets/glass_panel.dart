import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'components.dart';

/// Card that floats on the backdrop: white in Light mode, raised navy in
/// Dark mode. Forms and dense content live here.
class GlassPanel extends StatelessWidget {
  const GlassPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = AppSpace.radiusLg,
    this.onTap,
  });

  final Widget child;
  final EdgeInsets padding;
  final double radius;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(padding: padding, radius: radius, onTap: onTap, child: child);
  }
}
