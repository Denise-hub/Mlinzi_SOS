import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/mock_session.dart';
import '../theme/app_theme.dart';
import '../widgets/auth_layout.dart';
import '../widgets/backdrop.dart';
import '../widgets/brand.dart';
import '../widgets/components.dart';
import 'register_screen.dart';
import 'sign_in_screen.dart';

/// First screen for a signed-out user: brand, promise, and two clear paths.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.watch<MockSession>().t;
    final height = MediaQuery.sizeOf(context).height;
    final emblem = (height * 0.15).clamp(92.0, 132.0);
    return Scaffold(
      backgroundColor: p.bgTop,
      body: MlinziBackdrop(
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: IntrinsicHeight(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(28, 10, 28, 18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Align(
                            alignment: Alignment.centerRight,
                            child: LanguageChip(onDark: true),
                          ),
                          const Spacer(flex: 3),
                          Center(child: _Emblem(size: emblem)),
                          const SizedBox(height: 22),
                          const MlinziLogo(height: 58),
                          const Spacer(flex: 3),
                          Text(
                            t.tagline,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: AppTheme.font,
                              color: p.onBg,
                              fontSize: 25,
                              height: 1.25,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            t.welcomeBody,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: p.onBgSoft,
                              fontSize: 14.5,
                              height: 1.45,
                            ),
                          ),
                          const Spacer(flex: 2),
                          const SizedBox(height: 24),
                          SecondaryButton(
                            label: t.signIn.toUpperCase(),
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute<void>(builder: (_) => const SignInScreen()),
                            ),
                          ),
                          const SizedBox(height: 14),
                          PrimaryButton(
                            label: t.register.toUpperCase(),
                            background: p.isDark ? Colors.white : null,
                            foreground: p.isDark ? AppColors.charcoal : null,
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute<void>(builder: (_) => const RegisterScreen()),
                            ),
                          ),
                          const SizedBox(height: 22),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(Icons.info_outline_rounded, size: 15, color: p.onBgMuted),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  t.notRescue,
                                  style: TextStyle(
                                    color: p.onBgMuted,
                                    fontSize: 11.5,
                                    height: 1.4,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Text(
                            t.poweredBy,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: p.onBgMuted,
                              fontSize: 11,
                              letterSpacing: 0.4,
                            ),
                          ),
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
    );
  }
}

/// Glowing shield-like disc holding the SOS mark.
class _Emblem extends StatelessWidget {
  const _Emblem({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const RadialGradient(
          center: Alignment(-0.3, -0.4),
          colors: [Color(0xFFF4566F), Color(0xFFC81D3D), Color(0xFF6E0F2A)],
          stops: [0, 0.6, 1],
        ),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2), width: 3),
        boxShadow: [
          BoxShadow(color: AppColors.alert.withValues(alpha: 0.45), blurRadius: 50, spreadRadius: 6),
        ],
      ),
      alignment: Alignment.center,
      child: Image.asset(
        'assets/brand/splash_logo.png',
        width: size * 0.58,
        color: Colors.white,
        colorBlendMode: BlendMode.srcIn,
        filterQuality: FilterQuality.high,
        errorBuilder: (_, _, _) => Icon(Icons.shield_rounded, color: Colors.white, size: size * 0.5),
      ),
    );
  }
}
