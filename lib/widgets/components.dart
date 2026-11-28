import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/models.dart';
import '../theme/app_theme.dart';

/// Main call to action: a pill with the red-to-navy gradient.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.urgent = false,
    this.background,
    this.foreground,
    this.icon,
    this.busy = false,
    this.gradient,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool urgent;
  final Color? background;
  final Color? foreground;
  final IconData? icon;
  final bool busy;
  final Gradient? gradient;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !busy;
    final solid = background;
    final fg = foreground ?? (solid == null ? Colors.white : AppColors.charcoal);
    final radius = BorderRadius.circular(AppSpace.pill);
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 180),
      opacity: onPressed == null ? 0.5 : 1,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          color: solid,
          gradient: solid != null
              ? null
              : gradient ?? (urgent ? AppDecor.urgentGradient : AppDecor.buttonFor(context.palette)),
          boxShadow: enabled && solid == null
              ? AppDecor.glow(urgent ? AppColors.alert : AppColors.burgundy, alpha: urgent ? 0.42 : 0.3)
              : null,
        ),
        child: Material(
          color: Colors.transparent,
          shape: RoundedRectangleBorder(borderRadius: radius),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: enabled ? onPressed : null,
            child: SizedBox(
              height: 54,
              width: double.infinity,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (busy) ...[
                      SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2.2, color: fg),
                      ),
                      const SizedBox(width: 12),
                    ] else if (icon != null) ...[
                      Icon(icon, color: fg, size: 20),
                      const SizedBox(width: 10),
                    ],
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: AppTheme.font,
                          color: fg,
                          fontWeight: FontWeight.w700,
                          fontSize: 15.5,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Outlined pill. On the backdrop by default, or inside a card with [onLight].
class SecondaryButton extends StatelessWidget {
  const SecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.onLight = false,
    this.icon,
    this.danger = false,
  });

  final String label;
  final VoidCallback? onPressed;

  /// True when the button sits inside a surface card rather than on the backdrop.
  final bool onLight;
  final IconData? icon;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final color = danger ? p.accentText : (onLight ? p.brand : p.onBg);
    return SizedBox(
      height: 52,
      width: double.infinity,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: color,
          backgroundColor: onLight ? Colors.transparent : p.glass,
          disabledForegroundColor: color.withValues(alpha: 0.4),
          padding: const EdgeInsets.symmetric(horizontal: 18),
          side: BorderSide(color: color.withValues(alpha: 0.4), width: 1.3),
          shape: const StadiumBorder(),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 19),
              const SizedBox(width: 8),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AppField extends StatelessWidget {
  const AppField({
    super.key,
    required this.controller,
    required this.hint,
    this.obscure = false,
    this.onToggleObscure,
    this.errorText,
    this.keyboardType,
    this.maxLines = 1,
    this.prefixIcon,
    this.compact = false,
    this.onChanged,
    this.suffix,
    this.textInputAction,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String hint;
  final bool obscure;
  final VoidCallback? onToggleObscure;
  final String? errorText;
  final TextInputType? keyboardType;
  final int maxLines;
  final IconData? prefixIcon;
  final bool compact;
  final ValueChanged<String>? onChanged;
  final Widget? suffix;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final radius = BorderRadius.circular(AppSpace.radius);
    return TextField(
      controller: controller,
      obscureText: obscure,
      keyboardType: keyboardType,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      textInputAction: textInputAction,
      maxLines: maxLines,
      style: TextStyle(
        fontFamily: AppTheme.font,
        color: p.ink,
        fontSize: 15,
        fontWeight: FontWeight.w500,
      ),
      cursorColor: p.accent,
      decoration: InputDecoration(
        isDense: compact,
        labelText: hint,
        floatingLabelBehavior: FloatingLabelBehavior.auto,
        labelStyle: TextStyle(color: p.inkMuted, fontSize: 14.5, fontWeight: FontWeight.w500),
        floatingLabelStyle: TextStyle(color: p.accentText, fontSize: 13, fontWeight: FontWeight.w600),
        errorText: errorText,
        errorMaxLines: 3,
        errorStyle: TextStyle(color: p.accentText, fontSize: 12),
        filled: true,
        fillColor: p.field,
        prefixIcon: prefixIcon == null
            ? null
            : Icon(prefixIcon, color: p.brand.withValues(alpha: 0.8), size: 20),
        suffixIcon: suffix ??
            (onToggleObscure == null
                ? null
                : IconButton(
                    visualDensity: compact ? VisualDensity.compact : VisualDensity.standard,
                    onPressed: onToggleObscure,
                    icon: Icon(
                      obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                      color: p.inkMuted,
                      size: 20,
                    ),
                  )),
        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: compact ? 14 : 18),
        border: OutlineInputBorder(borderRadius: radius, borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: errorText == null ? p.fieldBorder : p.accent),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: p.accent, width: 1.4),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: p.accent),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: p.accent, width: 1.4),
        ),
      ),
    );
  }
}

/// Field shell kept for screens that wrap their own TextField.
class GlassField extends StatelessWidget {
  const GlassField({super.key, required this.child, this.radius = 16});

  final Widget child;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: AppDecor.shadowFor(p),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: child,
      ),
    );
  }
}

/// Frosted container for information placed directly on the backdrop.
class GlassBox extends StatelessWidget {
  const GlassBox({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = AppSpace.radiusLg,
    this.onTap,
    this.gradient,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final VoidCallback? onTap;
  final Gradient? gradient;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final shape = BorderRadius.circular(radius);
    return Material(
      color: Colors.transparent,
      child: Ink(
        decoration: BoxDecoration(
          color: gradient == null ? p.glass : null,
          gradient: gradient,
          borderRadius: shape,
          border: Border.all(color: gradient == null ? p.glassBorder : Colors.transparent),
          boxShadow: gradient == null && !p.isDark ? AppDecor.shadowFor(p) : null,
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: shape,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// Screen title with an optional line under it and an optional trailing widget.
class PageHeader extends StatelessWidget {
  const PageHeader({super.key, required this.title, this.subtitle, this.trailing});

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.headlineLarge,
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 6),
                Text(
                  subtitle!,
                  style: TextStyle(color: p.onBgSoft, fontSize: 13.5, height: 1.45),
                ),
              ],
            ],
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: 12),
          trailing!,
        ],
      ],
    );
  }
}

/// Rounded square icon on a tinted background.
class IconBadge extends StatelessWidget {
  const IconBadge({
    super.key,
    required this.icon,
    this.color,
    this.size = 44,
    this.filled = false,
  });

  final IconData icon;
  final Color? color;
  final double size;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final tint = color ?? context.palette.accent;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.32),
        gradient: filled ? AppDecor.urgentGradient : null,
        color: filled ? null : tint.withValues(alpha: 0.14),
      ),
      child: Icon(icon, color: filled ? Colors.white : tint, size: size * 0.5),
    );
  }
}

/// Compact status chip for the backdrop.
class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.icon,
    required this.label,
    this.color,
  });

  final IconData icon;
  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final tint = color ?? context.palette.onBgMuted;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: tint.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppSpace.pill),
        border: Border.all(color: tint.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: tint),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: tint, fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class SosHoldButton extends StatefulWidget {
  const SosHoldButton({
    super.key,
    required this.enabled,
    required this.label,
    required this.onArmed,
    this.diameter = 236,
    this.onPressStart,
  });

  final bool enabled;
  final String label;
  final VoidCallback onArmed;
  final double diameter;

  /// Called the moment a finger lands, so the caller can warm up GPS.
  final VoidCallback? onPressStart;

  @override
  State<SosHoldButton> createState() => _SosHoldButtonState();
}

class _SosHoldButtonState extends State<SosHoldButton> with TickerProviderStateMixin {
  late final AnimationController _hold;
  late final AnimationController _pulse;
  bool _pressed = false;
  bool _armed = false;

  @override
  void initState() {
    super.initState();
    _hold = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..addStatusListener((status) {
        if (status != AnimationStatus.completed || _armed) return;
        _armed = true;
        _pressed = false;
        widget.onArmed();
        Future.microtask(() {
          if (!mounted) return;
          _hold.value = 0;
          _armed = false;
        });
      });
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    )..repeat();
  }

  @override
  void dispose() {
    _hold.dispose();
    _pulse.dispose();
    super.dispose();
  }

  void _hintTap() {
    if (!widget.enabled) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    messenger?.clearSnackBars();
    messenger?.showSnackBar(SnackBar(content: Text(widget.label)));
  }

  void _pressDown() {
    if (!widget.enabled || _armed) return;
    _pressed = true;
    widget.onPressStart?.call();
    _hold.forward(from: 0);
  }

  void _pressUp() {
    if (!_pressed) return;
    _pressed = false;
    if (_hold.status == AnimationStatus.completed) return;
    final wasTap = _hold.value < 0.2;
    _hold.reverse();
    if (wasTap) _hintTap();
  }

  Widget _wave(double d, double disc, double t, Color c) {
    final size = disc + (d - disc) * t;
    final alpha = (1 - t) * 0.4;
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: c.withValues(alpha: alpha * 0.3),
          border: Border.all(color: c.withValues(alpha: alpha), width: 1.4),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      button: true,
      enabled: widget.enabled,
      label: widget.label,
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (_) => _pressDown(),
        onPointerUp: (_) => _pressUp(),
        onPointerCancel: (_) => _pressUp(),
        child: AnimatedBuilder(
          animation: Listenable.merge([_hold, _pulse]),
          builder: (context, _) {
            final d = widget.diameter;
            final disc = d * 0.58;
            final hold = widget.enabled ? _hold.value : 0.0;
            final t1 = _pulse.value;
            final t2 = (_pulse.value + 0.5) % 1;
            final breathe = 0.5 + 0.5 * math.sin(_pulse.value * 2 * math.pi);
            final ring = p.isDark ? Colors.white : AppColors.alert;
            return SizedBox(
              width: d,
              height: d,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  if (widget.enabled) ...[
                    _wave(d, disc, t1, p.isDark ? AppColors.alertBright : AppColors.alert),
                    _wave(d, disc, t2, p.isDark ? AppColors.alertBright : AppColors.alert),
                  ],
                  SizedBox(
                    width: disc + d * 0.12,
                    height: disc + d * 0.12,
                    child: CircularProgressIndicator(
                      value: hold,
                      strokeWidth: 5,
                      strokeCap: StrokeCap.round,
                      color: ring,
                      backgroundColor: ring.withValues(alpha: 0.1),
                    ),
                  ),
                  Transform.scale(
                    scale: 1 - hold * 0.05,
                    child: Container(
                      width: disc,
                      height: disc,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const RadialGradient(
                          center: Alignment(-0.3, -0.4),
                          radius: 0.95,
                          colors: [Color(0xFFF0526B), Color(0xFFCB1E3E), Color(0xFF85102C)],
                          stops: [0, 0.55, 1],
                        ),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.24), width: 3),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.alert.withValues(
                              alpha: (p.isDark ? 0.3 : 0.22) + 0.12 * breathe + hold * 0.3,
                            ),
                            blurRadius: 28 + 20 * hold,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: Center(
                        child: Image.asset(
                          'assets/brand/splash_logo.png',
                          width: disc * 0.6,
                          fit: BoxFit.contain,
                          color: Colors.white,
                          colorBlendMode: BlendMode.srcIn,
                          filterQuality: FilterQuality.high,
                          errorBuilder: (_, _, _) => Text(
                            'SOS',
                            style: TextStyle(
                              fontSize: disc * 0.24,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              letterSpacing: 1.4,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.status, required this.label});

  final AlertStatus status;
  final String label;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final color = switch (status) {
      AlertStatus.pending => p.warning,
      AlertStatus.sent => p.success,
      AlertStatus.failed => p.accentText,
      AlertStatus.acknowledged => p.success,
      AlertStatus.cancelled => p.inkMuted,
      AlertStatus.composed => p.brand,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class LocationIndicator extends StatelessWidget {
  const LocationIndicator({
    super.key,
    required this.status,
    required this.label,
  });

  final LocationStatus status;
  final String label;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final color = switch (status) {
      LocationStatus.available => p.success,
      LocationStatus.denied => p.accentText,
      LocationStatus.unavailable => p.inkMuted,
    };
    return Row(
      children: [
        Icon(Icons.my_location_rounded, color: color, size: 17),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            label,
            style: TextStyle(color: color, fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}

class ContactCard extends StatelessWidget {
  const ContactCard({
    super.key,
    required this.contact,
    this.onEdit,
    this.onRemove,
  });

  final TrustedContact contact;
  final VoidCallback? onEdit;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final initials = contact.name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part[0].toUpperCase())
        .join();
    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(AppSpace.radiusLg),
        border: Border.all(color: p.surfaceBorder),
        boxShadow: AppDecor.shadowFor(p),
      ),
      padding: const EdgeInsets.fromLTRB(14, 14, 6, 14),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: AppDecor.headerFor(context.palette),
            ),
            alignment: Alignment.center,
            child: Text(
              initials.isEmpty ? '?' : initials,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 17),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  contact.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontWeight: FontWeight.w700, color: p.ink, fontSize: 15.5),
                ),
                const SizedBox(height: 2),
                Text(contact.phone, style: TextStyle(color: p.inkMuted, fontSize: 13.5)),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                  decoration: BoxDecoration(
                    color: p.accent.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    contact.relation,
                    style: TextStyle(color: p.accentText, fontSize: 11.5, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
          if (onEdit != null)
            IconButton(
              onPressed: onEdit,
              icon: Icon(Icons.edit_outlined, color: p.brand, size: 21),
            ),
          if (onRemove != null)
            IconButton(
              onPressed: onRemove,
              icon: Icon(Icons.delete_outline_rounded, color: p.accentText, size: 22),
            ),
        ],
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.title, required this.body, this.icon});

  final String title;
  final String body;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: AppDecor.glassCard(p, radius: 22),
              child: Icon(icon ?? Icons.inbox_outlined, color: p.onBgMuted, size: 30),
            ),
            const SizedBox(height: AppSpace.md),
            Text(title, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: p.onBg)),
            const SizedBox(height: 6),
            Text(
              body,
              textAlign: TextAlign.center,
              style: TextStyle(color: p.onBgSoft, fontSize: 13.5),
            ),
          ],
        ),
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader({super.key, required this.label, this.trailing});

  final String label;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Row(
      children: [
        Container(
          width: 4,
          height: 14,
          decoration: BoxDecoration(color: p.accent, borderRadius: BorderRadius.circular(2)),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(label.toUpperCase(), style: Theme.of(context).textTheme.labelSmall),
        ),
        ?trailing,
      ],
    );
  }
}

class ErrorBanner extends StatelessWidget {
  const ErrorBanner({super.key, required this.message, this.icon = Icons.info_outline_rounded});

  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
      decoration: BoxDecoration(
        color: p.accent.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.accent.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: p.accentText, size: 19),
          const SizedBox(width: 10),
          Expanded(
            child: Text(message, style: TextStyle(color: p.accentText, fontSize: 13.5, height: 1.4)),
          ),
        ],
      ),
    );
  }
}

class LoadingState extends StatelessWidget {
  const LoadingState({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(color: p.accent),
          const SizedBox(height: AppSpace.md),
          Text(label, style: TextStyle(color: p.onBgSoft)),
        ],
      ),
    );
  }
}

class ConfirmSheet {
  static Future<bool> ask({
    required BuildContext context,
    required String title,
    required String body,
    required String confirm,
    required String cancel,
    IconData icon = Icons.warning_amber_rounded,
    bool danger = true,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: IconBadge(icon: icon, size: 52),
        title: Text(title, textAlign: TextAlign.center),
        content: Text(body, textAlign: TextAlign.center),
        actionsAlignment: MainAxisAlignment.center,
        actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        actions: [
          Row(
            children: [
              Expanded(
                child: SecondaryButton(
                  label: cancel,
                  onLight: true,
                  onPressed: () => Navigator.pop(context, false),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: PrimaryButton(
                  label: confirm,
                  urgent: danger,
                  onPressed: () => Navigator.pop(context, true),
                ),
              ),
            ],
          ),
        ],
      ),
    );
    return result == true;
  }
}

/// Light card that floats on the backdrop.
class SurfaceCard extends StatelessWidget {
  const SurfaceCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = AppSpace.radiusLg,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final shape = BorderRadius.circular(radius);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: shape,
        boxShadow: AppDecor.shadowFor(p),
      ),
      child: Material(
        color: p.surface,
        shape: RoundedRectangleBorder(borderRadius: shape, side: BorderSide(color: p.surfaceBorder)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}
