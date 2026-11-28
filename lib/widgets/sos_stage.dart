import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../screens/countdown_screen.dart';
import '../state/mock_session.dart';
import '../theme/app_theme.dart';
import 'components.dart';

/// Hold-to-start SOS control. A short tap explains the gesture and does not send.
class SosStage extends StatelessWidget {
  const SosStage({super.key, this.diameter = 236, this.journeyId, this.showHint = true});

  final double diameter;
  final String? journeyId;
  final bool showHint;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.watch<MockSession>().t;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SosHoldButton(
          diameter: diameter,
          enabled: true,
          label: t.holdSos,
          onPressStart: () => context.read<MockSession>().warmUpLocation(),
          onArmed: () async {
            HapticFeedback.mediumImpact();
            if (!context.mounted) return;
            await Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => CountdownScreen(journeyId: journeyId)),
            );
          },
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.touch_app_rounded, size: 18, color: p.accentText),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                t.holdSos,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: p.onBg,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        if (showHint) ...[
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              t.sosTapHint,
              textAlign: TextAlign.center,
              style: TextStyle(color: p.onBgMuted, fontSize: 12, height: 1.4),
            ),
          ),
        ],
      ],
    );
  }
}
