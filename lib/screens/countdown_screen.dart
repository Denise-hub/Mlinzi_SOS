import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/mock_session.dart';
import '../theme/app_theme.dart';
import '../widgets/components.dart';
import 'alert_status_screen.dart';

class CountdownScreen extends StatefulWidget {
  const CountdownScreen({super.key});

  @override
  State<CountdownScreen> createState() => _CountdownScreenState();
}

class _CountdownScreenState extends State<CountdownScreen> {
  static const _seconds = 5;
  late int _left;
  Timer? _timer;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _left = _seconds;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_left <= 1) {
        timer.cancel();
        _confirm();
      } else {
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
    final alert = context.read<MockSession>().activateSos();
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
    final t = context.watch<MockSession>().t;
    return Scaffold(
      backgroundColor: AppColors.midnight,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Text(t.sosWarning, style: Theme.of(context).textTheme.headlineMedium),
              const SizedBox(height: 12),
              Text(
                t.sosIncludes,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.mutedBlue),
              ),
              const Spacer(),
              Container(
                width: 180,
                height: 180,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: AppColors.steel,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '$_left',
                  style: const TextStyle(
                    fontSize: 64,
                    fontWeight: FontWeight.w800,
                    color: AppColors.alert,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(t.simulatedNote, textAlign: TextAlign.center),
              const Spacer(),
              PrimaryButton(
                label: t.cancelSos,
                urgent: true,
                onPressed: _busy ? null : _cancel,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
