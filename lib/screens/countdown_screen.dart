import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../services/safety_permissions.dart';
import '../services/sos_gateway.dart';
import '../state/mock_session.dart';
import '../theme/app_theme.dart';
import '../widgets/auth_layout.dart';
import '../widgets/backdrop.dart';
import '../widgets/components.dart';
import 'alert_status_screen.dart';

class CountdownScreen extends StatefulWidget {
  const CountdownScreen({super.key, this.journeyId});

  final String? journeyId;

  @override
  State<CountdownScreen> createState() => _CountdownScreenState();
}

class _CountdownScreenState extends State<CountdownScreen> {
  static const _seconds = 5;
  late int _left;
  Timer? _timer;
  bool _busy = false;

  /// Whether the SMS will leave by itself (permission granted) or through the
  /// SMS app. Null until checked, then the copy says exactly what will happen.
  bool? _direct;

  @override
  void initState() {
    super.initState();
    _left = _seconds;
    // GPS starts now so the alert carries a fresh fix when the countdown ends.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<MockSession>().warmUpLocation();
    });
    // Last chance to allow automatic sending before the countdown ends. The
    // dispatch waits on this same request, so the alert goes out right after.
    SafetyPermissions.smsGranted().then((granted) async {
      if (!granted) granted = await SafetyPermissions.ensureSms();
      if (mounted) setState(() => _direct = granted);
    });
    HapticFeedback.heavyImpact();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_left <= 1) {
        timer.cancel();
        _confirm();
      } else {
        HapticFeedback.selectionClick();
        setState(() => _left--);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _confirm() async {
    if (_busy) return;
    setState(() => _busy = true);
    final alert = await context.read<MockSession>().activateSos(journeyId: widget.journeyId);
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => AlertStatusScreen(alertId: alert.id)),
    );
  }

  void _cancel() {
    _timer?.cancel();
    context.read<MockSession>().cancelSos();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final session = context.watch<MockSession>();
    final t = session.t;
    final count = session.contacts.length;
    final lead = count == 0
        ? t.countdownNoContacts
        : session.demoActive
            ? t.countdownDemo(count)
            : SosGateway.enabledInBuild
            ? t.countdownGateway(count, emulator: session.onEmulator)
            : (_direct == false ? t.countdownLead : t.countdownDirect(count));
    return MlinziBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, box) {
              // The ring shrinks on short screens so nothing overflows.
              final ring = [box.maxWidth * 0.6, box.maxHeight * 0.3, 240.0]
                  .reduce((a, b) => a < b ? a : b)
                  .clamp(130.0, 240.0);
              return SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: box.maxHeight),
                  child: IntrinsicHeight(
                    child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
            child: Column(
              children: [
                const Align(
                  alignment: Alignment.centerRight,
                  child: LanguageChip(),
                ),
                const SizedBox(height: 4),
                const IconBadge(icon: Icons.warning_amber_rounded, size: 50, filled: true),
                const SizedBox(height: 12),
                Text(
                  t.sosWarning,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  t.sosIncludes,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: p.onBgSoft, fontSize: 13.5, height: 1.45),
                ),
                const Spacer(),
                const SizedBox(height: 12),
                SizedBox(
                  width: ring,
                  height: ring,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox.expand(
                        child: TweenAnimationBuilder<double>(
                          tween: Tween(end: _left / _seconds),
                          duration: const Duration(milliseconds: 600),
                          curve: Curves.easeOutCubic,
                          builder: (context, value, _) => CircularProgressIndicator(
                            value: value,
                            strokeWidth: 8,
                            strokeCap: StrokeCap.round,
                            color: p.isDark ? Colors.white : AppColors.alert,
                            backgroundColor: (p.isDark ? Colors.white : AppColors.alert).withValues(alpha: 0.12),
                          ),
                        ),
                      ),
                      Container(
                        width: ring * 0.74,
                        height: ring * 0.74,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const RadialGradient(
                            center: Alignment(-0.3, -0.4),
                            colors: [Color(0xFFF4566F), Color(0xFFD11F3F), Color(0xFF85102C)],
                            stops: [0, 0.55, 1],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.alert.withValues(alpha: 0.55),
                              blurRadius: 50,
                              spreadRadius: 4,
                            ),
                          ],
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '$_left',
                          style: TextStyle(
                            fontSize: ring * 0.3,
                            height: 1,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  lead,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: p.onBg, fontSize: 14.5, height: 1.45),
                ),
                if (_busy) ...[
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox.square(
                        dimension: 16,
                        child: CircularProgressIndicator(strokeWidth: 2, color: p.accentText),
                      ),
                      const SizedBox(width: 10),
                      Text(t.sendingAlert, style: TextStyle(color: p.onBg, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ],
                const Spacer(),
                const SizedBox(height: 16),
                PrimaryButton(
                  label: t.cancelSos,
                  icon: Icons.close_rounded,
                  background: p.isDark ? Colors.white : AppColors.navy,
                  foreground: p.isDark ? AppColors.alert : Colors.white,
                  onPressed: _busy ? null : _cancel,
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
