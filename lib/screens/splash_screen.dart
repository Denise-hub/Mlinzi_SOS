import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../widgets/backdrop.dart';
import '../widgets/brand.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.onDone});

  final VoidCallback onDone;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with TickerProviderStateMixin {
  late final AnimationController _enter;
  late final AnimationController _line;
  late final AnimationController _pulse;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _enter = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
    _line = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500));
    _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 2200))..repeat();
    _enter.forward();
    _line.forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _run();
  }

  Future<void> _run() async {
    try {
      await precacheImage(const AssetImage('assets/brand/mlinzi_header_logo.png'), context);
    } catch (_) {
      // The splash continues if the asset is slow.
    }
    await Future<void>.delayed(const Duration(milliseconds: 1100));
    if (mounted) widget.onDone();
  }

  @override
  void dispose() {
    _enter.dispose();
    _line.dispose();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final fade = CurvedAnimation(parent: _enter, curve: Curves.easeOut);
    final scale = Tween<double>(begin: 0.86, end: 1).animate(
      CurvedAnimation(parent: _enter, curve: Curves.easeOutBack),
    );
    final rise = Tween<Offset>(begin: const Offset(0, 0.25), end: Offset.zero).animate(
      CurvedAnimation(parent: _enter, curve: const Interval(0.3, 1, curve: Curves.easeOutCubic)),
    );
    return Scaffold(
      backgroundColor: p.bgTop,
      body: MlinziBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              const Spacer(flex: 5),
              FadeTransition(
                opacity: fade,
                child: ScaleTransition(
                  scale: scale,
                  child: AnimatedBuilder(
                    animation: _pulse,
                    builder: (context, child) {
                      final t = _pulse.value;
                      return SizedBox(
                        width: 220,
                        height: 220,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            for (final phase in [t, (t + 0.5) % 1])
                              Container(
                                width: 120 + 100 * phase,
                                height: 120 + 100 * phase,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: p.accentText.withValues(alpha: (1 - phase) * 0.45),
                                    width: 1.4,
                                  ),
                                ),
                              ),
                            child!,
                          ],
                        ),
                      );
                    },
                    child: Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const RadialGradient(
                          center: Alignment(-0.3, -0.4),
                          colors: [Color(0xFFF4566F), Color(0xFFC81D3D), Color(0xFF6E0F2A)],
                          stops: [0, 0.6, 1],
                        ),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.2), width: 3),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.alert.withValues(alpha: 0.5),
                            blurRadius: 50,
                            spreadRadius: 4,
                          ),
                        ],
                      ),
                      alignment: Alignment.center,
                      child: Image.asset(
                        'assets/brand/splash_logo.png',
                        width: 70,
                        color: Colors.white,
                        colorBlendMode: BlendMode.srcIn,
                        filterQuality: FilterQuality.high,
                        errorBuilder: (_, _, _) =>
                            const Icon(Icons.shield_rounded, color: Colors.white, size: 56),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              FadeTransition(
                opacity: fade,
                child: SlideTransition(
                  position: rise,
                  child: const MlinziLogo(height: 64),
                ),
              ),
              const SizedBox(height: 26),
              FadeTransition(
                opacity: fade,
                child: SizedBox(
                  width: 120,
                  height: 3,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(2),
                    child: ColoredBox(
                      color: p.onBg.withValues(alpha: 0.12),
                      child: AnimatedBuilder(
                        animation: _line,
                        builder: (context, _) {
                          return FractionallySizedBox(
                            alignment: Alignment.centerLeft,
                            widthFactor: _line.value.clamp(0.04, 1),
                            child: const DecoratedBox(
                              decoration: BoxDecoration(gradient: AppDecor.urgentGradient),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
              const Spacer(flex: 6),
            ],
          ),
        ),
      ),
    );
  }
}
