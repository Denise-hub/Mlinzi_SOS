import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../state/mock_session.dart';
import '../theme/app_theme.dart';
import '../widgets/components.dart';
import 'shell_screen.dart';

class AlertStatusScreen extends StatelessWidget {
  const AlertStatusScreen({super.key, required this.alertId});

  final String alertId;

  @override
  Widget build(BuildContext context) {
    final session = context.watch<MockSession>();
    final t = session.t;
    final alert = session.alerts.where((item) => item.id == alertId).firstOrNull;
    if (alert == null) {
      return Scaffold(
        appBar: AppBar(),
        body: EmptyState(title: t.emptyStateTitle, body: t.emptyHistory),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(t.alertStatus)),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          ErrorBanner(message: t.simulatedNote),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(DateFormat('dd/MM/yyyy · HH:mm').format(alert.createdAt)),
                  const SizedBox(height: 8),
                  StatusBadge(status: alert.status, label: t.statusLabel(alert.status)),
                  const SizedBox(height: 12),
                  Text(alert.message),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: LocationIndicator(
                status: alert.location,
                label: t.locationLabel(alert.location),
              ),
            ),
          ),
          const SizedBox(height: 16),
          SectionHeader(label: t.contacts),
          const SizedBox(height: 8),
          if (session.contacts.isEmpty)
            EmptyState(title: t.emptyStateTitle, body: t.emptyContacts)
          else
            ...session.contacts.map(
              (contact) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: ContactCard(contact: contact),
              ),
            ),
          const SizedBox(height: 8),
          SectionHeader(label: t.fallback),
          const SizedBox(height: 8),
          Text(t.fallbackHint, style: const TextStyle(color: AppColors.mutedBlue)),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: SecondaryButton(
                  label: t.call,
                  onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(t.simulatedNote)),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SecondaryButton(
                  label: t.message,
                  onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(t.simulatedNote)),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          SecondaryButton(
            label: t.viewHistory,
            onPressed: () => Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute<void>(builder: (_) => const ShellScreen(initialIndex: 2)),
              (route) => false,
            ),
          ),
          const SizedBox(height: 8),
          PrimaryButton(
            label: t.goHome,
            onPressed: () => Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute<void>(builder: (_) => const ShellScreen()),
              (route) => false,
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
}
