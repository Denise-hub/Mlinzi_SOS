import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/strings.dart';
import '../models/models.dart';
import '../services/sos_queue.dart';
import '../state/mock_session.dart';
import '../theme/app_theme.dart';
import '../widgets/app_drawer.dart';
import '../widgets/auth_layout.dart';
import '../widgets/backdrop.dart';
import '../widgets/components.dart';
import '../widgets/glass_panel.dart';
import '../widgets/live_map.dart';
import 'shell_screen.dart';

/// What happened to an alert, per contact, and — while the emergency is
/// active — the live location being shared.
class AlertStatusScreen extends StatefulWidget {
  const AlertStatusScreen({super.key, required this.alertId});

  final String alertId;

  @override
  State<AlertStatusScreen> createState() => _AlertStatusScreenState();
}

class _AlertStatusScreenState extends State<AlertStatusScreen> {
  Timer? _ticker;
  bool _retrying = false;

  @override
  void initState() {
    super.initState();
    // Sent and delivery receipts arrive from the radio a few seconds later.
    _ticker = Timer.periodic(const Duration(seconds: 3), (_) {
      if (!mounted) return;
      unawaited(context.read<MockSession>().refreshReceipts());
      setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  Future<void> _retry() async {
    setState(() => _retrying = true);
    await context.read<MockSession>().retryAlert(widget.alertId);
    if (mounted) setState(() => _retrying = false);
  }

  /// Closes a failed alert without any message (nothing was sent for it).
  Future<void> _closeSilently() async {
    final session = context.read<MockSession>();
    final t = session.t;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(t.closeAlertSilently),
        content: Text(t.closeAlertBody),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(t.cancel)),
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text(t.closeAlertConfirm)),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await session.endEmergency(notifySafe: false, alertId: widget.alertId);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t.alertClosed)));
  }

  Future<void> _endEmergency() async {
    final session = context.read<MockSession>();
    final t = session.t;
    final choice = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const IconBadge(icon: Icons.verified_user_rounded, size: 52),
        title: Text(t.endEmergencyTitle, textAlign: TextAlign.center),
        content: Text(t.endEmergencyBody, textAlign: TextAlign.center),
        actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        actions: [
          PrimaryButton(
            label: t.endAndNotify,
            icon: Icons.sms_rounded,
            gradient: AppDecor.safeGradient,
            onPressed: () => Navigator.pop(context, 'notify'),
          ),
          const SizedBox(height: 10),
          SecondaryButton(
            label: t.endSilently,
            onLight: true,
            onPressed: () => Navigator.pop(context, 'silent'),
          ),
          TextButton(onPressed: () => Navigator.pop(context), child: Text(t.cancel)),
        ],
      ),
    );
    if (choice == null || !mounted) return;
    await session.endEmergency(notifySafe: choice == 'notify', alertId: widget.alertId);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t.emergencyEnded)));
  }

  Future<void> _open(String scheme, String phone, {String? body}) async {
    final uri = scheme == 'sms'
        ? Uri.parse('sms:$phone?body=${Uri.encodeComponent(body ?? '')}')
        : Uri(scheme: scheme, path: phone);
    try {
      await launchUrl(uri);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final session = context.watch<MockSession>();
    final t = session.t;
    final alert = session.alerts.where((item) => item.id == widget.alertId).firstOrNull;
    if (alert == null) {
      return MlinziPage(body: EmptyState(title: t.emptyStateTitle, body: t.emptyHistory));
    }
    final deliveries = session.deliveriesFor(alert.id);
    final gateway = session.gatewayFor(alert.id);
    final rows = _contactRows(session, deliveries, gateway, demo: alert.simulated);
    final anyQueued = rows.any((r) => r.state == ContactAlertState.queued);
    final simFailed = deliveries.any((d) => d.sendStatus == DeliveryState.failed);
    final live = session.emergencyAlertId == alert.id;
    final clock = DateFormat('HH:mm', t.localeCode);
    final anyFailed = deliveries.any(
      (item) => item.sendStatus == DeliveryState.failed || item.sendStatus == DeliveryState.opened,
    );
    final progress = _progress(deliveries, gateway);
    final heroTitle = _heroTitle(t, alert, progress);
    final heroIcon = switch (alert.status) {
      AlertStatus.sent || AlertStatus.acknowledged => Icons.mark_chat_read_rounded,
      AlertStatus.failed => Icons.error_outline_rounded,
      AlertStatus.cancelled => Icons.block_rounded,
      AlertStatus.pending => progress == _Progress.localOnly ? Icons.save_alt_rounded : Icons.hourglass_top_rounded,
      AlertStatus.composed => Icons.sms_rounded,
    };
    final device = session.deviceLat != null && session.deviceLon != null
        ? LatLng(session.deviceLat!, session.deviceLon!)
        : (alert.latitude != null && alert.longitude != null ? LatLng(alert.latitude!, alert.longitude!) : null);

    return MlinziPage(
      title: t.alertStatus,
      actions: const [
        Padding(padding: EdgeInsets.only(right: 16), child: Center(child: LanguageChip())),
      ],
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(AppSpace.page, 8, AppSpace.page, 28),
        children: [
          GlassBox(
            gradient: AppDecor.headerFor(context.palette),
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Icon(heroIcon, color: Colors.white),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            heroTitle,
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 19),
                          ),
                          Text(
                            DateFormat('dd/MM/yyyy · HH:mm', t.localeCode).format(alert.createdAt),
                            style: const TextStyle(color: Colors.white70, fontSize: 12.5),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  _statusNote(session, alert, progress, gateway),
                  style: const TextStyle(color: Colors.white, fontSize: 13, height: 1.45),
                ),
                if (alert.status != AlertStatus.cancelled) ...[
                  const SizedBox(height: 8),
                  Text(
                    t.savedOnPhoneAt(clock.format(alert.createdAt)),
                    style: const TextStyle(color: Colors.white70, fontSize: 12, height: 1.4),
                  ),
                  if (anyQueued)
                    Text(t.autoRetryNote, style: const TextStyle(color: Colors.white70, fontSize: 12, height: 1.4)),
                ],
              ],
            ),
          ),
          if (live) ...[
            const SizedBox(height: 14),
            GlassPanel(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(color: p.accent, shape: BoxShape.circle),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          t.liveSharingTitle,
                          style: TextStyle(color: p.ink, fontWeight: FontWeight.w700, fontSize: 15),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    t.liveSharingBody(session.lastShare, clock.format),
                    style: TextStyle(color: p.inkMuted, fontSize: 12.5, height: 1.4),
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: SizedBox(
                      height: 190,
                      child: LiveMap(
                        device: device,
                        heading: session.heading,
                        trail: session.trailFor(alert.id),
                        offlineLabel: t.mapOffline,
                        recenterLabel: t.recenter,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  PrimaryButton(
                    label: t.imSafeEnd,
                    icon: Icons.verified_user_rounded,
                    gradient: AppDecor.safeGradient,
                    onPressed: _endEmergency,
                  ),
                ],
              ),
            ),
          ],
          if (!live && session.alertStillOpen(alert.id)) ...[
            // Live sharing may have stopped (2 h) while messages are still
            // queued: the user must always be able to stop a late SOS.
            const SizedBox(height: 14),
            PrimaryButton(
              label: t.imSafeEnd,
              icon: Icons.verified_user_rounded,
              gradient: AppDecor.safeGradient,
              onPressed: _endEmergency,
            ),
          ],
          if (!live && !session.alertStillOpen(alert.id) && session.alertClosable(alert.id)) ...[
            // A failed alert that was never closed (e.g. an overdue journey):
            // closing it sends nothing and also completes its journey.
            const SizedBox(height: 14),
            SecondaryButton(
              label: t.closeAlertSilently,
              onPressed: _closeSilently,
            ),
          ],
          const SizedBox(height: 14),
          GlassPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.sms_outlined, color: p.accentText, size: 19),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        t.alertMessageTitle,
                        style: TextStyle(color: p.inkMuted, fontWeight: FontWeight.w600, fontSize: 12.5),
                      ),
                    ),
                    StatusBadge(status: alert.status, label: heroTitle),
                  ],
                ),
                const SizedBox(height: 10),
                SelectableText(alert.message, style: TextStyle(color: p.ink, fontSize: 14, height: 1.45)),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Divider(height: 1, color: p.surfaceBorder),
                ),
                LocationIndicator(status: alert.location, label: t.locationLabel(alert.location)),
              ],
            ),
          ),
          const SizedBox(height: 22),
          SectionHeader(label: t.contacts),
          const SizedBox(height: 10),
          if (rows.isEmpty)
            Text(
              session.contacts.isEmpty ? t.emptyContacts : t.noContactsSms,
              style: TextStyle(color: p.onBgSoft, fontSize: 13),
            )
          else
            for (final row in rows)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _DeliveryRow(
                  row: row,
                  onCall: () => _open('tel', row.phone),
                  onSms: () => _open('sms', row.phone, body: alert.message),
                ),
              ),
          if (session.onEmulator) ...[
            Text(t.emulatorNote, style: TextStyle(color: p.onBgSoft, fontSize: 12.5, height: 1.4)),
            const SizedBox(height: 10),
          ],
          if (simFailed && !session.onEmulator && alert.status != AlertStatus.cancelled) ...[
            Text(t.simNeedsCreditHint, style: TextStyle(color: p.onBgSoft, fontSize: 12.5, height: 1.4)),
            const SizedBox(height: 10),
          ],
          if (anyFailed && alert.status != AlertStatus.cancelled) ...[
            const SizedBox(height: 4),
            PrimaryButton(
              label: t.retrySending,
              icon: Icons.refresh_rounded,
              urgent: true,
              busy: _retrying,
              onPressed: _retry,
            ),
          ],
          if ((anyFailed || anyQueued || live) && alert.status != AlertStatus.cancelled) ...[
            const SizedBox(height: 14),
            GlassPanel(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(Icons.local_phone_rounded, color: p.accentText, size: 19),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          t.freeCallsTitle,
                          style: TextStyle(color: p.ink, fontWeight: FontWeight.w700, fontSize: 15),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(session.channels.callBack.isEmpty ? t.freeCallsBodyGeneric : t.freeCallsBody, style: TextStyle(color: p.inkMuted, fontSize: 12.5, height: 1.4)),
                  const SizedBox(height: 4),
                  Text(t.dialerOpenedNote, style: TextStyle(color: p.inkMuted, fontSize: 11.5, height: 1.4)),
                  const SizedBox(height: 12),
                  for (final (index, entry) in session.channels.emergency.indexed) ...[
                    if (index > 0) const SizedBox(height: 8),
                    if (index == 0)
                      PrimaryButton(
                        label: entry.label(session.lang == AppLang.fr),
                        icon: Icons.local_police_rounded,
                        urgent: true,
                        onPressed: () => _open('tel', entry.number),
                      )
                    else
                      SecondaryButton(
                        label: entry.label(session.lang == AppLang.fr),
                        icon: Icons.phone_in_talk_rounded,
                        onLight: !p.isDark,
                        onPressed: () => _open('tel', entry.number),
                      ),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: 18),
          Text(t.fallbackHint, style: TextStyle(color: p.onBgSoft, fontSize: 12.5, height: 1.4)),
          const SizedBox(height: 18),
          PrimaryButton(
            label: t.goHome,
            icon: Icons.home_rounded,
            onPressed: () => ShellScreen.open(context, ShellDest.home),
          ),
          const SizedBox(height: 10),
          SecondaryButton(
            label: t.viewHistory,
            icon: Icons.timeline_rounded,
            onPressed: () => ShellScreen.open(context, ShellDest.activity),
          ),
          const SizedBox(height: 18),
          Text(
            t.notRescue,
            textAlign: TextAlign.center,
            style: TextStyle(color: p.onBgMuted, fontSize: 11.5, height: 1.4),
          ),
        ],
      ),
    );
  }
}

/// One contact, all channels: the overall honest state plus a line per channel.
class _ContactRow {
  const _ContactRow({
    required this.name,
    required this.phone,
    required this.state,
    this.simLine,
    this.gatewayLine,
    this.callBack,
  });
  final String name;
  final String phone;
  final ContactAlertState state;
  final String? simLine;
  final String? gatewayLine;
  final String? callBack;
}

List<_ContactRow> _contactRows(MockSession session, List<AlertDelivery> sims, List<GatewayDelivery> gateway, {bool demo = false}) {
  final t = session.t;
  final byContact = {for (final g in gateway) g.contactId: g};
  final out = <_ContactRow>[];
  String simLine(AlertDelivery d) {
    final delivered = d.deliveryStatus == DeliveryState.delivered;
    final undelivered = d.sendStatus == DeliveryState.submitted && d.deliveryStatus == DeliveryState.failed;
    final label = delivered
        ? t.deliveryLabel(DeliveryState.delivered)
        : (undelivered ? t.deliveryNotDelivered : t.deliveryLabel(d.sendStatus));
    final reason = _plainReason(session, d.error);
    final channel = demo ? t.demoChannel : t.channelSim;
    return '$channel: ${reason == null ? label : '$label · $reason'}';
  }
  String gatewayLine(GatewayDelivery g) {
    final reason = t.gatewayReason(g.reason);
    final stopped = g.state == GatewayState.failed && (g.reason == 'ended_by_user' || g.reason == 'cancelled');
    final label = t.gatewayStateLabel(g.state);
    if (stopped && reason != null) return '${t.channelGateway}: $reason';
    return '${t.channelGateway}: ${reason == null ? label : '$label · $reason'}';
  }
  for (final d in sims) {
    final g = byContact.remove(d.contactId);
    // On the emulator the SIM is simulated: its "sent/delivered" receipts are
    // fake, so they never count and are labelled as not sent.
    final realSim = session.onEmulator && !demo ? null : d;
    out.add(_ContactRow(
      name: d.contactName,
      phone: d.phone,
      state: contactAlertState(sim: realSim, gateway: g, simCanRetry: realSim != null && session.simCanRetry(d)),
      simLine: session.onEmulator && !demo ? t.emulatorSimLine : simLine(d),
      gatewayLine: g == null ? null : gatewayLine(g),
      callBack: _callBackLabel(session, session.callBackStatus[d.id]),
    ));
  }
  for (final g in byContact.values) {
    out.add(_ContactRow(
      name: g.contactName,
      phone: g.phone,
      state: contactAlertState(gateway: g, simCanRetry: false),
      gatewayLine: gatewayLine(g),
    ));
  }
  return out;
}

class _DeliveryRow extends StatelessWidget {
  const _DeliveryRow({
    required this.row,
    required this.onCall,
    required this.onSms,
  });

  final _ContactRow row;
  final VoidCallback onCall;
  final VoidCallback onSms;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.watch<MockSession>().t;
    final (icon, color) = switch (row.state) {
      ContactAlertState.delivered => (Icons.done_all_rounded, p.success),
      ContactAlertState.submitted => (Icons.check_rounded, p.success),
      ContactAlertState.queued => (Icons.schedule_rounded, p.warning),
      ContactAlertState.saved => (Icons.save_rounded, p.brand),
      ContactAlertState.failed => (Icons.error_outline_rounded, p.accentText),
      ContactAlertState.stopped => (Icons.block_rounded, p.inkMuted),
    };
    final detail = TextStyle(color: p.inkMuted, fontSize: 11.5, height: 1.35);
    return GlassPanel(
      padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: color.withValues(alpha: 0.14), shape: BoxShape.circle),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(row.name, style: TextStyle(color: p.ink, fontWeight: FontWeight.w700)),
                Text(row.phone, style: TextStyle(color: p.inkMuted, fontSize: 12.5)),
                Text(
                  t.contactStateLabel(row.state),
                  style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 0.3),
                ),
                if (row.simLine != null) Text(row.simLine!, style: detail),
                if (row.gatewayLine != null) Text(row.gatewayLine!, style: detail),
                if (row.callBack != null)
                  Text(row.callBack!, style: TextStyle(color: p.inkMuted, fontSize: 11.5, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
          IconButton(
            tooltip: t.call,
            onPressed: onCall,
            icon: Icon(Icons.call_rounded, color: p.brand),
          ),
          IconButton(
            tooltip: t.message,
            onPressed: onSms,
            icon: Icon(Icons.sms_rounded, color: p.brand),
          ),
        ],
      ),
    );
  }
}

/// What really happened so far for a pending alert.
enum _Progress { simHanded, gatewaySending, localOnly, other }

_Progress _progress(List<AlertDelivery> deliveries, List<GatewayDelivery> gateway) {
  final simHanded = deliveries.any((d) =>
      d.sendStatus == DeliveryState.pending ||
      d.sendStatus == DeliveryState.submitted ||
      d.deliveryStatus == DeliveryState.delivered);
  if (simHanded) return _Progress.simHanded;
  if (gateway.any((g) => g.state == GatewayState.submitted || g.state == GatewayState.delivered)) return _Progress.other;
  if (gateway.any((g) => g.state == GatewayState.sending)) return _Progress.gatewaySending;
  return _Progress.localOnly;
}

/// Never says "sent" or "handing over" unless that happened.
String _heroTitle(S t, SosAlert alert, _Progress progress) {
  if (alert.simulated) return t.alertLabel(alert, endedByUser: SosQueue.isEnded(alert.id));
  if (alert.status == AlertStatus.cancelled && SosQueue.isEnded(alert.id)) return t.endedTitle;
  if (alert.status != AlertStatus.pending) return t.statusLabel(alert.status);
  return switch (progress) {
    _Progress.localOnly => t.savedLocallyTitle,
    _Progress.gatewaySending => t.sendingToServerTitle,
    _ => t.statusLabel(alert.status),
  };
}

String _statusNote(MockSession session, SosAlert alert, _Progress progress, List<GatewayDelivery> gateway) {
  final t = session.t;
  if (alert.simulated && alert.status == AlertStatus.sent) return t.demoNote;
  return switch (alert.status) {
    AlertStatus.composed => t.composerNote,
    AlertStatus.sent => t.simulatedNote,
    AlertStatus.pending => switch (progress) {
        _Progress.simHanded || _Progress.other => t.pendingNote,
        _Progress.gatewaySending => t.gatewaySendingNote,
        _Progress.localOnly => t.waitingNote(
            reason: gateway.where((g) => g.open).map((g) => g.reason).whereType<String>().firstOrNull,
            gateway: gateway.isNotEmpty,
            emulator: session.onEmulator,
          ),
      },
    AlertStatus.cancelled => SosQueue.isEnded(alert.id) ? t.endedNothingSentNote : t.cancelledNote,
    AlertStatus.failed => _failureNote(session, alert.id, gateway),
    AlertStatus.acknowledged => t.simulatedNote,
  };
}

String _failureNote(MockSession session, String alertId, List<GatewayDelivery> gateway) {
  final t = session.t;
  final deliveries = session.deliveriesFor(alertId);
  // The gateway handled this alert: report its real reason, never "no contacts".
  if (gateway.isNotEmpty) {
    final code = gateway.map((g) => g.reason).whereType<String>().firstOrNull;
    return t.gatewayFailedNote(t.gatewayReason(code));
  }
  if (deliveries.isEmpty) return t.noContactsSms;
  return _plainReason(session, deliveries.map((item) => item.error).whereType<String>().firstOrNull) ??
      t.deliveryFailed;
}

String? _plainReason(MockSession session, String? error) {
  final t = session.t;
  return switch (error) {
    null || '' => null,
    'permission' => t.permissionSms,
    'no_sms_app' || 'sms_unavailable' => t.noSmsApp,
    'send_failed' => t.sendFailedReason,
    'no_sim' => t.noSimReason,
    'no_confirmation' => t.noAnswerReason,
    'timeout' => null,
    'result_1' => t.genericFailReason,
    'result_2' => t.radioOffReason,
    'result_4' => t.noServiceReason,
    _ when error.startsWith('result_') => t.radioFailedReason,
    _ when error.startsWith('delivery_') => t.notDeliveredReason,
    _ => null,
  };
}

String? _callBackLabel(MockSession session, String? status) {
  final t = session.t;
  if (status == null) return null;
  if (status == 'trying') return t.callBackTrying;
  if (status == 'sent') return t.callBackSent;
  if (status == 'unsupported') return t.callBackUnsupported;
  return t.callBackFailed;
}
