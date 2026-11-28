import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../screens/alert_status_screen.dart';
import '../state/mock_session.dart';
import '../theme/app_theme.dart';
import 'components.dart';

/// Shown on Home and Emergency while an SOS is still live, so the user can
/// always see that their location is being shared and end it.
class EmergencyBanner extends StatelessWidget {
  const EmergencyBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final session = context.watch<MockSession>();
    final id = session.emergencyAlertId;
    if (id == null) return const SizedBox.shrink();
    // An overdue journey already has its own banner on Home; one is enough.
    final journeyId = session.alerts.where((item) => item.id == id).firstOrNull?.journeyId;
    final open = session.activeJourney;
    if (journeyId != null && open?.id == journeyId && open?.phase == 'escalated') {
      return const SizedBox.shrink();
    }
    final t = session.t;
    final since = session.emergencyStartedAt;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: GlassBox(
        gradient: AppDecor.urgentGradient,
        padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => AlertStatusScreen(alertId: id)),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(Icons.share_location_rounded, color: Colors.white),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t.emergencyLiveTitle,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14.5),
                  ),
                  Text(
                    since == null ? t.emergencyLiveBody : '${t.emergencyLiveBody} · ${DateFormat('HH:mm').format(since)}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: Colors.white),
          ],
        ),
      ),
    );
  }
}
