import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// The Mlinzi atmosphere: a gentle vertical gradient with soft, blurred
/// colour regions. Navy dominates; the red is a quiet undertone.
class MlinziBackdrop extends StatelessWidget {
  const MlinziBackdrop({super.key, required this.child, this.intensity = 1});

  final Widget child;

  /// 1 is the standard look; lower values calm the colour (dense pages).
  final double intensity;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(
          child: CustomPaint(painter: _AtmospherePainter(p, intensity)),
        ),
        child,
      ],
    );
  }
}

class _AtmospherePainter extends CustomPainter {
  const _AtmospherePainter(this.p, this.intensity);

  final MlinziPalette p;
  final double intensity;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: const [0, 0.42, 0.75, 1],
          colors: [p.bgTop, p.bgMid, p.bgLow, p.bgBottom],
        ).createShader(rect),
    );

    final w = size.width;
    final h = size.height;
    final k = p.blobStrength * intensity;
    final blur = (w * 0.3).clamp(60.0, 140.0);
    canvas.saveLayer(rect, Paint()..imageFilter = ImageFilter.blur(sigmaX: blur, sigmaY: blur));
    _blob(canvas, Offset(w * 0.1, h * 0.06), w * 0.7, h * 0.2, p.blobBlue, 0.5 * k);
    _blob(canvas, Offset(w * 1.02, h * 0.3), w * 0.45, h * 0.14, p.blobRed, 0.22 * k);
    _blob(canvas, Offset(w * 0.2, h * 0.62), w * 0.8, h * 0.18, p.blobPlum, 0.4 * k);
    _blob(canvas, Offset(w * 0.85, h * 0.98), w * 0.9, h * 0.22, p.blobRed, 0.38 * k);
    canvas.restore();
  }

  void _blob(Canvas canvas, Offset center, double rx, double ry, Color color, double alpha) {
    canvas.drawOval(
      Rect.fromCenter(center: center, width: rx * 2, height: ry * 2),
      Paint()..color = color.withValues(alpha: alpha.clamp(0, 1)),
    );
  }

  @override
  bool shouldRepaint(covariant _AtmospherePainter old) => old.p != p || old.intensity != intensity;
}

/// A transparent Scaffold over the Mlinzi backdrop, for pushed pages.
class MlinziPage extends StatelessWidget {
  const MlinziPage({
    super.key,
    required this.body,
    this.title,
    this.actions,
    this.bottom,
    this.intensity = 1,
  });

  final Widget body;
  final String? title;
  final List<Widget>? actions;
  final Widget? bottom;
  final double intensity;

  @override
  Widget build(BuildContext context) {
    final canPop = Navigator.of(context).canPop();
    return MlinziBackdrop(
      intensity: intensity,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: title == null && actions == null && !canPop
            ? null
            : AppBar(
                leading: canPop ? const MlinziBackButton() : null,
                title: title == null
                    ? null
                    : Text(title!, maxLines: 1, overflow: TextOverflow.ellipsis),
                actions: actions,
              ),
        body: body,
        bottomNavigationBar: bottom,
      ),
    );
  }
}

class MlinziBackButton extends StatelessWidget {
  const MlinziBackButton({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: GlassIconButton(
        icon: Icons.arrow_back_ios_new_rounded,
        tooltip: MaterialLocalizations.of(context).backButtonTooltip,
        onPressed: () => Navigator.of(context).maybePop(),
      ),
    );
  }
}

/// Small frosted square button for app-bar actions.
class GlassIconButton extends StatelessWidget {
  const GlassIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.tooltip,
    this.size = 42,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;
  final double size;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final button = Material(
      color: p.glass,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: p.glassBorder),
      ),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(14),
        child: SizedBox.square(
          dimension: size,
          child: Icon(icon, color: p.onBg, size: 19),
        ),
      ),
    );
    return tooltip == null ? button : Tooltip(message: tooltip!, child: button);
  }
}
