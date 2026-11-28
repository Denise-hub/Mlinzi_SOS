import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../services/sos_queue.dart';
import '../state/mock_session.dart';
import '../theme/app_theme.dart';
import '../widgets/components.dart';
import '../widgets/glass_panel.dart';
import 'alert_status_screen.dart';
import 'journey_screen.dart';
import 'journey_setup_screen.dart';

class ActivityScreen extends StatefulWidget {
  const ActivityScreen({super.key});

  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final session = context.watch<MockSession>();
    final t = session.t;
    final clock = DateFormat('dd/MM/yyyy · HH:mm', t.localeCode);
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(AppSpace.page, 4, AppSpace.page, 24),
      children: [
        PageHeader(title: t.activity, subtitle: t.activityLead),
        const SizedBox(height: 18),
        PrimaryButton(
          label: t.startJourney,
          icon: Icons.route_rounded,
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const JourneySetupScreen()),
          ),
        ),
        const SizedBox(height: 24),
        SectionHeader(label: t.thisSession),
        const SizedBox(height: 10),
        if (session.alerts.isEmpty && session.journeys.isEmpty)
          GlassBox(
            child: Row(
              children: [
                Icon(Icons.inbox_outlined, color: p.onBgMuted),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    t.emptySession,
                    style: TextStyle(color: p.onBgSoft, fontSize: 13.5),
                  ),
                ),
              ],
            ),
          )
        else ...[
          for (final journey in session.journeys) ...[
            _Row(
              icon: Icons.route_rounded,
              title: journey.destination,
              status: t.journeyStatusLabel(journey.statusAt(DateTime.now())),
              when: clock.format(journey.startedAt),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => JourneyScreen(journeyId: journey.id)),
              ),
            ),
            const SizedBox(height: 10),
          ],
          for (final alert in session.alerts) ...[
            _Row(
              icon: Icons.emergency_rounded,
              alert: true,
              title: t.emergencyTab,
              status: t.alertLabel(alert, endedByUser: SosQueue.isEnded(alert.id)),
              when: clock.format(alert.createdAt),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => AlertStatusScreen(alertId: alert.id),
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
        ],
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.icon,
    required this.title,
    required this.status,
    required this.when,
    this.alert = false,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String status;
  final String when;
  final bool alert;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return GlassPanel(
        onTap: onTap,
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
        child: Row(
          children: [
            IconBadge(
              icon: icon,
              size: 42,
              color: alert ? AppColors.alert : p.brand,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: p.ink,
                      fontWeight: FontWeight.w700,
                      fontSize: 14.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    when,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: p.inkMuted, fontSize: 12.5),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                        decoration: BoxDecoration(
                          color: (alert ? AppColors.alert : p.brand).withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          status,
                          style: TextStyle(
                            color: alert ? p.accentText : p.brand,
                            fontWeight: FontWeight.w700,
                            fontSize: 11.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (onTap != null)
              Icon(Icons.chevron_right_rounded, color: p.inkMuted),
          ],
        ),
    );
  }
}
