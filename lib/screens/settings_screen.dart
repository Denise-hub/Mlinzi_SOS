import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../state/mock_session.dart';
import '../theme/app_theme.dart';
import '../widgets/components.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final session = context.watch<MockSession>();
    final t = session.t;
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        children: [
          Text(t.settings, style: Theme.of(context).textTheme.headlineLarge),
          const SizedBox(height: 6),
          Text(t.settingsHint, style: const TextStyle(color: AppColors.mutedBlue)),
          const SizedBox(height: 20),
          SectionHeader(label: t.profile),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: const Icon(Icons.person_outline, color: AppColors.mutedBlue),
              title: Text(session.fullName),
              subtitle: Text(session.email, style: const TextStyle(color: AppColors.mutedBlue)),
            ),
          ),
          const SizedBox(height: 18),
          SectionHeader(label: t.language),
          const SizedBox(height: 8),
          SegmentedButton<AppLang>(
            segments: const [
              ButtonSegment(value: AppLang.fr, label: Text('Français')),
              ButtonSegment(value: AppLang.en, label: Text('English')),
            ],
            selected: {session.lang},
            onSelectionChanged: (value) => session.setLang(value.first),
          ),
          const SizedBox(height: 18),
          SectionHeader(label: t.locationInfo),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  LocationIndicator(
                    status: session.location,
                    label: t.locationLabel(session.location),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<LocationStatus>(
                    initialValue: session.location,
                    dropdownColor: AppColors.steel,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: AppColors.panel,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    items: LocationStatus.values
                        .map(
                          (value) => DropdownMenuItem(
                            value: value,
                            child: Text(t.locationLabel(value)),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) session.setLocation(value);
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          SectionHeader(label: t.alertPrefs),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t.distressPreview, style: const TextStyle(color: AppColors.mutedBlue)),
                  const SizedBox(height: 8),
                  Text(session.distressMessage),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          SectionHeader(label: t.privacy),
          const SizedBox(height: 8),
          Text(t.privacyBody, style: const TextStyle(color: AppColors.mutedBlue)),
          const SizedBox(height: 12),
          Text(t.notRescue, style: const TextStyle(fontSize: 13)),
          const SizedBox(height: 24),
          SecondaryButton(label: t.signOut, onPressed: session.signOut),
        ],
      ),
    );
  }
}
