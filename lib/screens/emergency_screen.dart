import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/mock_session.dart';
import '../theme/app_theme.dart';
import '../widgets/components.dart';
import '../widgets/emergency_banner.dart';
import '../widgets/sos_stage.dart';

/// Full-screen SOS control opened from the Emergency tab.
class EmergencyScreen extends StatelessWidget {
  const EmergencyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final session = context.watch<MockSession>();
    final t = session.t;
    return LayoutBuilder(
      builder: (context, constraints) {
        final room = math.min(constraints.maxWidth - 40, constraints.maxHeight - 260);
        final diameter = room.clamp(180.0, 300.0).toDouble();
        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(AppSpace.page, 4, AppSpace.page, 20),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight - 24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const EmergencyBanner(),
                Column(
                  children: [
                    Text(
                      t.emergencyTab,
                      style: Theme.of(context).textTheme.headlineLarge,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      t.sosIncludes,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: p.onBgSoft, fontSize: 13, height: 1.45),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SosStage(diameter: diameter, showHint: false),
                const SizedBox(height: 18),
                GlassBox(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SectionHeader(label: t.contactsSummary),
                      const SizedBox(height: 10),
                      if (session.contacts.isEmpty)
                        Text(
                          t.emptyContacts,
                          style: TextStyle(color: p.onBgSoft, fontSize: 13),
                        )
                      else
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final contact in session.contacts)
                              StatusPill(
                                icon: Icons.person_rounded,
                                label: contact.name,
                                color: p.onBg,
                              ),
                          ],
                        ),
                      const SizedBox(height: 12),
                      Text(
                        t.notRescue,
                        style: TextStyle(color: p.onBgMuted, fontSize: 11.5, height: 1.4),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
