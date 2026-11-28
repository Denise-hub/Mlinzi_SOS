import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../state/mock_session.dart';
import '../theme/app_theme.dart';
import 'backdrop.dart';
import 'brand.dart';

/// Kept for older call sites; the backdrop is now [MlinziBackdrop].
class SoftBlueBackdrop extends StatelessWidget {
  const SoftBlueBackdrop({super.key, required this.child});

  static const navy = AppColors.navyDeep;

  final Widget child;

  @override
  Widget build(BuildContext context) => MlinziBackdrop(child: child);
}

/// Auth pages: a large greeting on the gradient, then a white sheet that
/// rises from the bottom and holds the form (after the design reference).
class AuthLayout extends StatelessWidget {
  const AuthLayout({
    super.key,
    required this.child,
    this.footer,
    this.eyebrow,
    this.title,
    this.subtitle,
  });

  final Widget child;
  final Widget? footer;
  final String? eyebrow;
  final String? title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final keyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
    final canPop = Navigator.of(context).canPop();
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final short = MediaQuery.sizeOf(context).height < 640;

    return Scaffold(
      resizeToAvoidBottomInset: true,
      backgroundColor: p.bgTop,
      body: MlinziBackdrop(
        child: SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                child: Row(
                  children: [
                    if (canPop)
                      const MlinziBackButton()
                    else
                      const MlinziLogo(height: 38, alignment: Alignment.centerLeft),
                    const Spacer(),
                    const LanguageChip(onDark: true),
                  ],
                ),
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(28, keyboard ? 12 : (short ? 18 : 34), 28, keyboard ? 18 : 30),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (eyebrow != null && !keyboard) Text(eyebrow!, style: _heading.copyWith(color: p.onBg)),
                      if (title != null)
                        Text(
                          title!,
                          style: (keyboard ? _headingSmall : _heading).copyWith(color: p.onBg),
                        ),
                      if (subtitle != null && !keyboard) ...[
                        const SizedBox(height: 10),
                        Text(
                          subtitle!,
                          style: TextStyle(
                            fontFamily: AppTheme.font,
                            color: p.onBgSoft,
                            fontSize: 14,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              Expanded(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: p.surface,
                    borderRadius: BorderRadius.vertical(top: Radius.circular(36)),
                    boxShadow: [
                      BoxShadow(color: Color(0x55050A1E), blurRadius: 30, offset: Offset(0, -6)),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(36)),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        return SingleChildScrollView(
                          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                          padding: EdgeInsets.fromLTRB(28, 34, 28, 20 + bottomInset),
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              minHeight: (constraints.maxHeight - 54 - bottomInset).clamp(0.0, double.infinity),
                            ),
                            child: Center(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(maxWidth: 440),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    child,
                                    if (footer != null) ...[
                                      const SizedBox(height: 24),
                                      footer!,
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static const _heading = TextStyle(
    fontFamily: AppTheme.font,
    color: Colors.white,
    fontSize: 32,
    height: 1.18,
    fontWeight: FontWeight.w700,
  );

  static const _headingSmall = TextStyle(
    fontFamily: AppTheme.font,
    color: Colors.white,
    fontSize: 24,
    height: 1.2,
    fontWeight: FontWeight.w700,
  );
}

class AuthFooterLink extends StatelessWidget {
  const AuthFooterLink({
    super.key,
    required this.lead,
    required this.action,
    required this.onPressed,
  });

  final String lead;
  final String action;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Align(
      alignment: Alignment.centerRight,
      child: TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          foregroundColor: p.ink,
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              lead.trim(),
              style: TextStyle(
                fontFamily: AppTheme.font,
                color: p.inkMuted,
                fontSize: 13.5,
                fontWeight: FontWeight.w500,
              ),
            ),
            Text(
              action,
              style: TextStyle(
                fontFamily: AppTheme.font,
                color: p.ink,
                fontSize: 15.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Label-above, underlined field in the style of the design reference.
class AuthLineField extends StatefulWidget {
  const AuthLineField({
    super.key,
    required this.controller,
    required this.label,
    this.icon = Icons.edit_outlined,
    this.obscure = false,
    this.onToggleObscure,
    this.errorText,
    this.keyboardType,
  });

  final TextEditingController controller;
  final String label;
  final IconData icon;
  final bool obscure;
  final VoidCallback? onToggleObscure;
  final String? errorText;
  final TextInputType? keyboardType;

  @override
  State<AuthLineField> createState() => _AuthLineFieldState();
}

class _AuthLineFieldState extends State<AuthLineField> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_changed);
  }

  @override
  void didUpdateWidget(covariant AuthLineField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_changed);
      widget.controller.addListener(_changed);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  bool get _looksValid {
    final text = widget.controller.text.trim();
    if (text.isEmpty || widget.errorText != null) return false;
    if (widget.keyboardType == TextInputType.emailAddress) {
      return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(text);
    }
    return text.length >= 2;
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    Widget? suffix;
    if (widget.onToggleObscure != null) {
      suffix = IconButton(
        onPressed: widget.onToggleObscure,
        visualDensity: VisualDensity.compact,
        icon: Icon(
          widget.obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
          color: p.inkMuted,
          size: 20,
        ),
      );
    } else if (_looksValid) {
      suffix = Icon(Icons.check_rounded, color: p.success, size: 20);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.label,
          style: TextStyle(
            fontFamily: AppTheme.font,
            color: p.accentText,
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
          ),
        ),
        TextField(
          controller: widget.controller,
          obscureText: widget.obscure,
          keyboardType: widget.keyboardType,
          style: TextStyle(
            fontFamily: AppTheme.font,
            color: p.ink,
            fontSize: 16,
            fontWeight: FontWeight.w500,
          ),
          cursorColor: AppColors.alert,
          decoration: InputDecoration(
            isDense: true,
            filled: false,
            prefixIcon: Padding(
              padding: const EdgeInsets.only(right: 10),
              child: Icon(widget.icon, color: p.inkMuted, size: 19),
            ),
            prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
            suffixIcon: suffix,
            suffixIconConstraints: const BoxConstraints(minWidth: 36, minHeight: 36),
            errorText: widget.errorText,
            errorStyle: TextStyle(
              fontFamily: AppTheme.font,
              color: p.accentText,
              fontSize: 12,
            ),
            contentPadding: const EdgeInsets.fromLTRB(0, 12, 0, 10),
            border: UnderlineInputBorder(
              borderSide: BorderSide(color: p.fieldBorder),
            ),
            enabledBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: p.fieldBorder),
            ),
            focusedBorder: const UnderlineInputBorder(
              borderSide: BorderSide(color: AppColors.alert, width: 1.8),
            ),
            errorBorder: const UnderlineInputBorder(
              borderSide: BorderSide(color: AppColors.alert),
            ),
            focusedErrorBorder: const UnderlineInputBorder(
              borderSide: BorderSide(color: AppColors.alert, width: 1.8),
            ),
          ),
        ),
      ],
    );
  }
}

class AuthPillButton extends StatelessWidget {
  const AuthPillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.outlined = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final enabled = onPressed != null;
    final radius = BorderRadius.circular(AppSpace.pill);
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 180),
      opacity: enabled ? 1 : 0.55,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          gradient: outlined ? null : AppDecor.buttonFor(context.palette),
          border: outlined ? Border.all(color: p.brand.withValues(alpha: 0.35), width: 1.4) : null,
          boxShadow: outlined || !enabled ? null : AppDecor.glow(AppColors.burgundy, alpha: 0.35),
        ),
        child: Material(
          color: Colors.transparent,
          shape: RoundedRectangleBorder(borderRadius: radius),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            child: SizedBox(
              height: 54,
              width: double.infinity,
              child: Center(
                child: Text(
                  label.toUpperCase(),
                  style: TextStyle(
                    fontFamily: AppTheme.font,
                    color: outlined ? p.brand : Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    letterSpacing: 1.1,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class LanguageChip extends StatelessWidget {
  const LanguageChip({super.key, this.onDark = true});

  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final session = context.watch<MockSession>();
    final isFrench = session.lang == AppLang.fr;
    final flag = isFrench ? '🇬🇧' : '🇫🇷';
    final code = isFrench ? 'EN' : 'FR';
    final label = isFrench ? 'English' : 'Français';

    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: onDark ? p.glass : p.field,
        shape: StadiumBorder(
          side: BorderSide(color: onDark ? p.glassBorder : const Color(0x1F161C33)),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: () => session.setLang(isFrench ? AppLang.en : AppLang.fr),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 7, 12, 7),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(flag, style: const TextStyle(fontSize: 15, height: 1.15)),
                const SizedBox(width: 6),
                Text(
                  code,
                  style: TextStyle(
                    color: onDark ? p.onBg : p.ink,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.6,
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

class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding,
    this.minHeight,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double? minHeight;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      constraints: minHeight == null ? null : BoxConstraints(minHeight: minHeight!),
      padding: padding ?? const EdgeInsets.fromLTRB(20, 22, 20, 20),
      decoration: AppDecor.glassCard(context.palette),
      child: child,
    );
  }
}

class ShortcutTile extends StatelessWidget {
  const ShortcutTile({
    super.key,
    required this.icon,
    required this.label,
    required this.caption,
    required this.onTap,
    this.accent = false,
  });

  final IconData icon;
  final String label;
  final String caption;
  final VoidCallback? onTap;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final shape = BorderRadius.circular(22);
    return Material(
      color: Colors.transparent,
      child: Ink(
        decoration: BoxDecoration(
          color: p.glass,
          gradient: accent
              ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppColors.alert.withValues(alpha: 0.32),
                    AppColors.burgundy.withValues(alpha: 0.12),
                  ],
                )
              : null,
          borderRadius: shape,
          border: Border.all(color: p.glassBorder),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: shape,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 16, 14, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    gradient: accent ? AppDecor.urgentGradient : null,
                    color: accent ? null : p.brand.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(icon, size: 21, color: accent ? Colors.white : p.brand),
                ),
                const SizedBox(height: 14),
                Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    height: 1.25,
                    color: p.onBg,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  caption,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: p.onBgMuted, fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
