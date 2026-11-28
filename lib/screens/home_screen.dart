import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../state/mock_session.dart';
import '../theme/app_theme.dart';
import '../widgets/auth_layout.dart';
import '../widgets/components.dart';
import '../widgets/emergency_banner.dart';
import '../widgets/profile_avatar.dart';
import '../widgets/sos_stage.dart';
import 'journey_screen.dart';
import 'journey_setup_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    this.onEditProfile,
    this.onOpenContacts,
    this.onOpenActivity,
  });

  final VoidCallback? onEditProfile;
  final VoidCallback? onOpenContacts;
  final VoidCallback? onOpenActivity;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final session = context.watch<MockSession>();
    final t = session.t;
    final firstName = session.fullName.trim().split(RegExp(r'\s+')).first;
    final contactCount = session.contacts.length;
    final active = session.activeJourney;
    final gpsColor = switch (session.location) {
      LocationStatus.available => p.success,
      LocationStatus.denied => p.accentText,
      LocationStatus.unavailable => p.onBgMuted,
    };

    return LayoutBuilder(
      builder: (context, constraints) {
        final diameter = math
            .min(constraints.maxWidth * 0.64, constraints.maxHeight * 0.4)
            .clamp(170.0, 270.0)
            .toDouble();
        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(AppSpace.page, 4, AppSpace.page, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const EmergencyBanner(),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${t.greeting},',
                          style: TextStyle(color: p.onBgMuted, fontSize: 14),
                        ),
                        Text(
                          firstName.isEmpty ? t.guestName : firstName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: p.onBg,
                            fontWeight: FontWeight.w700,
                            fontSize: 26,
                            height: 1.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Tooltip(
                    message: t.editProfile,
                    child: ProfileAvatar(
                      name: session.fullName,
                      bytes: session.avatarBytes,
                      size: 54,
                      onTap: onEditProfile,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  StatusPill(
                    icon: Icons.my_location_rounded,
                    label: session.liveGpsLabel(t),
                    color: gpsColor,
                  ),
                  StatusPill(
                    icon: Icons.group_rounded,
                    label: '$contactCount/3 ${t.contacts.toLowerCase()}',
                    color: contactCount > 0 ? p.success : p.warning,
                  ),
                  StatusPill(
                    icon: session.online ? Icons.wifi_rounded : Icons.sms_outlined,
                    label: session.online ? t.onlineLabel : t.offlineLabel,
                    color: p.onBgMuted,
                  ),
                ],
              ),
              if (active != null) ...[
                const SizedBox(height: 16),
                Builder(builder: (context) {
                  final alerted = active.phase == 'escalated' || active.alertPreview;
                  return GlassBox(
                    gradient: alerted ? AppDecor.urgentGradient : AppDecor.headerFor(context.palette),
                    padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => JourneyScreen(journeyId: active.id)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            alerted ? Icons.warning_amber_rounded : Icons.navigation_rounded,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                alerted ? t.escalatedHome : t.journeyActive,
                                maxLines: 2,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                active.destination,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Semantics(
                          label: t.resumeJourney,
                          child: const Icon(Icons.chevron_right_rounded, color: Colors.white),
                        ),
                      ],
                    ),
                  );
                }),
              ],
              const SizedBox(height: 22),
              Center(child: SosStage(diameter: diameter)),
              const SizedBox(height: 26),
              SectionHeader(label: t.quickActions),
              const SizedBox(height: 12),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: ShortcutTile(
                        icon: Icons.route_rounded,
                        label: t.startJourney,
                        caption: t.journeyCaption,
                        accent: true,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(builder: (_) => const JourneySetupScreen()),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ShortcutTile(
                        icon: Icons.group_rounded,
                        label: t.trustedNav,
                        caption: '$contactCount/3 · ${t.contactsCaption}',
                        onTap: onOpenContacts,
                      ),
                    ),
                  ],
                ),
              ),
              if (onOpenActivity != null) ...[
                const SizedBox(height: 12),
                GlassBox(
                  padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
                  onTap: onOpenActivity,
                  child: Row(
                    children: [
                      IconBadge(icon: Icons.timeline_rounded, color: p.onBgMuted, size: 40),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              t.activity,
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                            ),
                            Text(
                              t.activityCaption,
                              style: TextStyle(color: p.onBgMuted, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      Icon(Icons.chevron_right_rounded, color: p.onBgMuted),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 20),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: EdgeInsets.only(top: 1),
                    child: Icon(Icons.info_outline_rounded, size: 15, color: p.onBgMuted),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      t.notRescue,
                      style: TextStyle(color: p.onBgMuted, fontSize: 11.5, height: 1.45),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
