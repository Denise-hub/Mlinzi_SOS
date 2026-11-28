import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../services/distance_track.dart';
import '../state/mock_session.dart';
import '../theme/app_theme.dart';
import '../widgets/backdrop.dart';
import '../widgets/components.dart';
import '../widgets/glass_panel.dart';
import '../widgets/live_map.dart';
import 'countdown_screen.dart';

/// Live journey: the map follows the traveller, the route and ETA update as
/// they move, and the safety check appears when it is due.
class JourneyScreen extends StatefulWidget {
  const JourneyScreen({super.key, required this.journeyId});

  final String journeyId;

  @override
  State<JourneyScreen> createState() => _JourneyScreenState();
}

class _JourneyScreenState extends State<JourneyScreen> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final session = context.read<MockSession>();
      unawaited(session.refreshRoute());
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  Future<void> _alert() async {
    final session = context.read<MockSession>();
    final t = session.t;
    final ok = await ConfirmSheet.ask(
      context: context,
      title: t.alertContacts,
      body: t.alertNotSent,
      confirm: t.alertContacts,
      cancel: t.cancel,
      icon: Icons.campaign_rounded,
    );
    if (!ok || !mounted) return;
    final alert = await context.read<MockSession>().escalateJourney(widget.journeyId);
    if (!mounted || alert == null) return;
    final message = switch (alert.status) {
      AlertStatus.sent => t.simulatedNote,
      AlertStatus.composed => t.composerNote,
      AlertStatus.failed => t.deliveryFailed,
      _ => t.deliveryUnknown,
    };
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  void _help() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => CountdownScreen(journeyId: widget.journeyId)),
    );
  }

  Future<void> _safe() async {
    final session = context.read<MockSession>();
    await session.confirmArrival(widget.journeyId);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(session.t.arrivedSaved)));
  }

  Future<void> _extend(int minutes) async {
    final session = context.read<MockSession>();
    await session.extendJourney(widget.journeyId, minutes);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(session.t.journeyExtended(minutes))),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final session = context.watch<MockSession>();
    final t = session.t;
    final journey = session.journeys.where((item) => item.id == widget.journeyId).firstOrNull;
    if (journey == null) {
      return MlinziPage(body: EmptyState(title: t.emptyStateTitle, body: t.emptySession));
    }
    final now = DateTime.now();
    final status = journey.statusAt(now);
    final clock = DateFormat('HH:mm', t.localeCode);
    final done = status == JourneyStatus.arrived;
    final asking = status == JourneyStatus.safetyCheck ||
        status == JourneyStatus.overdue ||
        status == JourneyStatus.dueSoon;
    final device = session.deviceLat != null && session.deviceLon != null
        ? LatLng(session.deviceLat!, session.deviceLon!)
        : null;
    final destination = journey.destinationLat != null && journey.destinationLon != null
        ? LatLng(journey.destinationLat!, journey.destinationLon!)
        : null;
    final route = !done && session.activeJourney?.id == journey.id ? session.route : null;
    final progress = route == null ? null : session.routeProgress;
    final straight = device != null && destination != null
        ? haversineMetres(device.latitude, device.longitude, destination.latitude, destination.longitude)
        : null;
    final remaining = progress?.remainingMetres ?? straight;
    final total = route?.metres ?? journey.expectedDistanceM;
    final fraction = remaining != null && total != null && total > 0
        ? (1 - remaining / total).clamp(0.0, 1.0)
        : (journey.expectedDistanceM != null && journey.expectedDistanceM! > 0
            ? (journey.travelledM / journey.expectedDistanceM!).clamp(0.0, 1.0)
            : null);
    final liveEta = done ? null : session.liveEta;
    final late = liveEta != null && liveEta.isAfter(journey.expectedArrival.add(const Duration(minutes: 2)));
    final left = journey.expectedArrival.difference(now);
    final graceEnd = journey.expectedArrival.add(Duration(minutes: session.graceMinutes));
    final banner = switch (status) {
      JourneyStatus.arrived => t.arrivedStatus,
      JourneyStatus.overdue => t.overdue,
      JourneyStatus.dueSoon => t.dueSoon,
      JourneyStatus.safetyCheck => t.arrivedQuestion,
      JourneyStatus.escalated => t.escalated,
      JourneyStatus.active => late ? t.runningLate : t.onTrack,
    };
    final bannerColor = switch (status) {
      JourneyStatus.arrived => p.success,
      JourneyStatus.active => late ? p.warning : p.success,
      _ => p.accentText,
    };
    final speed = session.speedMps;

    return MlinziPage(
      title: journey.destination,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpace.page, 4, AppSpace.page, 0),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppSpace.radiusLg),
              child: Container(
                height: (MediaQuery.sizeOf(context).height * 0.36).clamp(200.0, 360.0),
                decoration: BoxDecoration(
                  border: Border.all(color: p.glassBorder),
                  borderRadius: BorderRadius.circular(AppSpace.radiusLg),
                ),
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: LiveMap(
                        device: done ? null : device,
                        heading: session.heading,
                        destination: destination,
                        route: route?.points ?? const [],
                        trail: session.trailFor(journey.id),
                        fallbackCenter: journey.startLat != null && journey.startLon != null
                            ? LatLng(journey.startLat!, journey.startLon!)
                            : null,
                        offlineLabel: t.mapOffline,
                        recenterLabel: t.recenter,
                      ),
                    ),
                    Positioned(
                      left: 10,
                      top: 10,
                      child: _MapChip(
                        icon: session.online ? Icons.wifi_rounded : Icons.signal_cellular_alt_rounded,
                        label: done
                            ? t.arrivedStatus
                            : (session.routing ? t.updatingRoute : (session.online ? t.liveTracking : t.offlineTracking)),
                        color: done ? p.success : p.accentText,
                        live: !done,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: ListView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(AppSpace.page, 14, AppSpace.page, 28),
              children: [
                StatusPill(icon: Icons.shield_rounded, label: banner, color: bannerColor),
                const SizedBox(height: 12),
                GlassPanel(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _Big(
                              label: t.liveEtaLabel,
                              value: liveEta == null ? '—' : clock.format(liveEta),
                              color: late ? p.warning : p.ink,
                            ),
                          ),
                          Expanded(
                            child: _Big(
                              label: t.checkInAt,
                              value: clock.format(journey.expectedArrival),
                              color: p.accentText,
                            ),
                          ),
                        ],
                      ),
                      if (fraction != null) ...[
                        const SizedBox(height: 14),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: done ? 1 : fraction,
                            minHeight: 8,
                            backgroundColor: p.field,
                            color: done ? p.success : p.accent,
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: _Small(
                              icon: Icons.flag_rounded,
                              label: progress != null ? t.remainingRoute : t.straightLine,
                              value: remaining == null || done ? '—' : formatDistance(remaining, kmUnit: t.kmUnit),
                            ),
                          ),
                          Expanded(
                            child: _Small(
                              icon: Icons.directions_walk_rounded,
                              label: t.travelledLabel,
                              value: formatDistance(journey.travelledM, kmUnit: t.kmUnit),
                            ),
                          ),
                          Expanded(
                            child: _Small(
                              icon: Icons.speed_rounded,
                              label: t.speedLabel,
                              value: speed == null || done ? '—' : '${(speed * 3.6).round()} km/h',
                            ),
                          ),
                        ],
                      ),
                      if (!done && device == null) ...[
                        const SizedBox(height: 12),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(Icons.gps_off_rounded, color: p.inkMuted, size: 17),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                !session.gpsChecked
                                    ? t.gpsUnchecked
                                    : session.location == LocationStatus.denied
                                        ? t.gpsDeniedBody
                                        : t.waitingForGps,
                                style: TextStyle(color: p.inkMuted, fontSize: 12.5, height: 1.4),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                if (!done && asking)
                  _CheckInCard(
                    question: t.arrivedQuestion,
                    detail: status == JourneyStatus.overdue || status == JourneyStatus.safetyCheck
                        ? t.escalationIn(graceEnd.difference(now))
                        : t.checkInSoon(left),
                  ),
                if (!done && status == JourneyStatus.escalated)
                  ErrorBanner(message: t.escalatedBody, icon: Icons.campaign_rounded),
                if (done)
                  GlassBox(
                    child: Row(
                      children: [
                        Icon(Icons.verified_rounded, color: p.success),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            '${t.arrivedStatus} · ${clock.format(journey.arrivedAt ?? now)}',
                            style: TextStyle(fontWeight: FontWeight.w700, color: p.onBg),
                          ),
                        ),
                      ],
                    ),
                  ),
                if (!done) ...[
                  const SizedBox(height: 14),
                  PrimaryButton(
                    label: t.safeEnd,
                    icon: Icons.verified_user_rounded,
                    gradient: AppDecor.safeGradient,
                    onPressed: _safe,
                  ),
                  const SizedBox(height: 10),
                  PrimaryButton(
                    label: t.needHelp,
                    icon: Icons.sos_rounded,
                    urgent: true,
                    onPressed: _help,
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: SecondaryButton(
                          label: '+15 ${t.minutesShort}',
                          icon: Icons.more_time_rounded,
                          onPressed: () => _extend(15),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: SecondaryButton(
                          label: '+30 ${t.minutesShort}',
                          icon: Icons.more_time_rounded,
                          onPressed: () => _extend(30),
                        ),
                      ),
                    ],
                  ),
                  if (status == JourneyStatus.overdue || status == JourneyStatus.safetyCheck) ...[
                    const SizedBox(height: 10),
                    SecondaryButton(
                      label: t.alertContacts,
                      icon: Icons.campaign_rounded,
                      danger: true,
                      onPressed: journey.alertPreview ? null : _alert,
                    ),
                  ],
                  const SizedBox(height: 16),
                  Text(
                    t.journeyFooter,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: p.onBgMuted, fontSize: 11.5, height: 1.4),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MapChip extends StatelessWidget {
  const _MapChip({required this.icon, required this.label, required this.color, this.live = false});
  final IconData icon;
  final String label;
  final Color color;
  final bool live;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: p.surface.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(999),
        boxShadow: AppDecor.shadowFor(p),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (live) ...[
            Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
            const SizedBox(width: 6),
          ],
          Icon(icon, size: 14, color: p.inkMuted),
          const SizedBox(width: 6),
          Text(label, style: TextStyle(color: p.ink, fontSize: 12, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _Big extends StatelessWidget {
  const _Big({required this.label, required this.value, required this.color});
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(color: p.inkMuted, fontSize: 12)),
        const SizedBox(height: 2),
        Text(value, style: TextStyle(color: color, fontSize: 26, fontWeight: FontWeight.w800, height: 1.1)),
      ],
    );
  }
}

class _Small extends StatelessWidget {
  const _Small({required this.icon, required this.label, required this.value});
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 17, color: p.accentText),
        const SizedBox(height: 4),
        Text(value, style: TextStyle(color: p.ink, fontWeight: FontWeight.w700, fontSize: 14.5)),
        Text(label, maxLines: 2, style: TextStyle(color: p.inkMuted, fontSize: 11, height: 1.25)),
      ],
    );
  }
}

class _CheckInCard extends StatelessWidget {
  const _CheckInCard({required this.question, required this.detail});
  final String question;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return GlassBox(
      gradient: AppDecor.headerFor(context.palette),
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(15),
            ),
            child: const Icon(Icons.notifications_active_rounded, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  question,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16),
                ),
                const SizedBox(height: 2),
                Text(detail, style: const TextStyle(color: Colors.white70, fontSize: 12.5, height: 1.35)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
