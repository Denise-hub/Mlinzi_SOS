import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../state/mock_session.dart';
import '../theme/app_theme.dart';
import '../widgets/components.dart';

/// Existing mock location controls, shown as their own tab.
class LocationScreen extends StatelessWidget {
  const LocationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final session = context.watch<MockSession>();
    final t = session.t;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: [
        Text(t.locationTab, style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 6),
        Text(t.settingsHint, style: TextStyle(color: p.onBgMuted)),
        const SizedBox(height: 16),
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
                  dropdownColor: p.ink,
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: p.surface,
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
        const SizedBox(height: 16),
        Text(t.privacyBody, style: TextStyle(color: p.onBgMuted, fontSize: 13)),
      ],
    );
  }
}
