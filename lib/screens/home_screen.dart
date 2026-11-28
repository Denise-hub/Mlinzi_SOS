import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../state/mock_session.dart';
import '../theme/app_theme.dart';
import '../widgets/components.dart';
import 'countdown_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    this.onOpenContacts,
    this.onOpenHistory,
  });

  final VoidCallback? onOpenContacts;
  final VoidCallback? onOpenHistory;

  @override
  Widget build(BuildContext context) {
    final session = context.watch<MockSession>();
    final t = session.t;
    final recent = session.alerts.where((a) => !a.cancelled).take(2).toList();

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        children: [
          Text(
            '${t.greeting}, ${session.fullName.split(' ').first}',
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 18,
            ),
          ),
          Text(
            t.tagline,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: AppColors.mutedBlue, fontSize: 12),
          ),
          const SizedBox(height: 20),
          Center(
            child: SosHoldButton(
              enabled: true,
              label: t.holdSos,
              onArmed: () async {
                HapticFeedback.mediumImpact();
                if (!context.mounted) return;
                await Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const CountdownScreen()),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Text(
            t.holdSos,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.mutedBlue, fontSize: 13),
          ),
          const SizedBox(height: 22),
          Card(
            child: ListTile(
              leading: const Icon(Icons.people_outline, color: AppColors.mutedBlue),
              title: Text(t.contactsSummary),
              subtitle: Text(
                '${session.contacts.length} ${t.ofThree}',
                style: const TextStyle(color: AppColors.mutedBlue),
              ),
              trailing: const Icon(Icons.chevron_right, color: AppColors.mutedBlue),
              onTap: onOpenContacts,
            ),
          ),
          const SizedBox(height: 10),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: LocationIndicator(
                status: session.location,
                label: '${t.locationInfo}: ${t.locationLabel(session.location)}',
              ),
            ),
          ),
          const SizedBox(height: 18),
          SectionHeader(
            label: t.recentAlerts,
            trailing: TextButton(onPressed: onOpenHistory, child: Text(t.history)),
          ),
          const SizedBox(height: 8),
          if (recent.isEmpty)
            EmptyState(title: t.emptyStateTitle, body: t.emptyHistory)
          else
            ...recent.map(
              (alert) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  child: ListTile(
                    title: Text(
                      MaterialLocalizations.of(context).formatMediumDate(alert.createdAt),
                    ),
                    subtitle: Text(
                      t.simulatedNote,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: StatusBadge(
                      status: alert.status,
                      label: t.statusLabel(alert.status),
                    ),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 12),
          SectionHeader(label: t.fallback),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t.fallbackHint, style: const TextStyle(color: AppColors.mutedBlue)),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: SecondaryButton(
                          label: t.call,
                          onPressed: () => _mockFallback(context, t.call),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: SecondaryButton(
                          label: t.message,
                          onPressed: () => _mockFallback(context, t.message),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            t.notRescue,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.mutedBlue, fontSize: 12),
          ),
        ],
      ),
    );
  }

  void _mockFallback(BuildContext context, String kind) {
    final t = context.read<MockSession>().t;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$kind — ${t.simulatedNote}')),
    );
  }
}
