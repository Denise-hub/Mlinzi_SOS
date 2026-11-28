import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../state/mock_session.dart';
import '../theme/app_theme.dart';
import '../widgets/components.dart';
import 'alert_status_screen.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final session = context.watch<MockSession>();
    final t = session.t;
    final events = session.audit;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(t.history, style: Theme.of(context).textTheme.headlineLarge),
            const SizedBox(height: 6),
            Text(t.simulatedNote, style: const TextStyle(color: AppColors.mutedBlue, fontSize: 12)),
            const SizedBox(height: 16),
            Expanded(
              child: events.isEmpty
                  ? EmptyState(title: t.emptyStateTitle, body: t.emptyHistory)
                  : ListView.separated(
                      itemCount: events.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final event = events[index];
                        final alert = session.alerts
                            .where((item) => item.id == event.alertId)
                            .firstOrNull;
                        return Card(
                          child: ListTile(
                            title: Text(event.label),
                            subtitle: Text(
                              DateFormat('dd/MM/yyyy · HH:mm').format(event.at),
                              style: const TextStyle(color: AppColors.mutedBlue),
                            ),
                            trailing: alert == null
                                ? null
                                : StatusBadge(
                                    status: alert.status,
                                    label: t.statusLabel(alert.status),
                                  ),
                            onTap: alert == null
                                ? null
                                : () => Navigator.push(
                                      context,
                                      MaterialPageRoute<void>(
                                        builder: (_) =>
                                            AlertStatusScreen(alertId: alert.id),
                                      ),
                                    ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
