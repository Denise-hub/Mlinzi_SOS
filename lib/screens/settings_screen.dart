import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../services/safety_permissions.dart';
import '../state/mock_session.dart';
import '../theme/app_theme.dart';
import '../widgets/components.dart';
import '../widgets/glass_panel.dart';
import '../widgets/profile_avatar.dart';
import 'location_map_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> with WidgetsBindingObserver {
  static const _graceChoices = [2, 5, 10, 15, 30];
  List<SafetyCheck> _checks = const [];
  bool _loadingChecks = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _readChecks();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Coming back from Android settings: show the new state.
    if (state == AppLifecycleState.resumed) _readChecks();
  }

  Future<void> _readChecks() async {
    final checks = await SafetyPermissions.readAll();
    if (!mounted) return;
    setState(() {
      _checks = checks;
      _loadingChecks = false;
    });
  }

  Future<void> _grant(SafetyNeed need) async {
    await SafetyPermissions.request(need);
    await _readChecks();
  }

  Future<void> _clearHistory() async {
    final session = context.read<MockSession>();
    final t = session.t;
    final ok = await ConfirmSheet.ask(
      context: context,
      title: t.clearHistoryTitle,
      body: t.clearHistoryBody,
      confirm: t.delete,
      cancel: t.cancel,
      icon: Icons.delete_sweep_rounded,
    );
    if (!ok || !mounted) return;
    final count = await session.clearLocationHistory();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t.historyCleared(count))));
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final session = context.watch<MockSession>();
    final t = session.t;
    final grace = _graceChoices.contains(session.graceMinutes) ? session.graceMinutes : 10;
    final ready = _checks.where((check) => check.granted).length;
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(AppSpace.page, 4, AppSpace.page, 28),
      children: [
        PageHeader(title: t.settings, subtitle: t.settingsHint),
        const SizedBox(height: 22),
        SectionHeader(label: t.profile),
        const SizedBox(height: 10),
        GlassPanel(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              ProfileAvatar(name: session.fullName, bytes: session.avatarBytes, size: 48),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      session.fullName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: p.ink, fontWeight: FontWeight.w700, fontSize: 15),
                    ),
                    Text(
                      session.email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: p.inkMuted, fontSize: 13),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        if (session.onEmulator) ...[
          SectionHeader(label: t.demoModeTitle),
          const SizedBox(height: 10),
          GlassPanel(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            child: SwitchListTile(
              value: session.demoMode,
              onChanged: session.setDemoMode,
              title: Text(t.demoModeTitle, style: TextStyle(color: p.ink, fontWeight: FontWeight.w600)),
              subtitle: Text(t.demoModeSubtitle, style: TextStyle(color: p.inkMuted, fontSize: 12, height: 1.4)),
            ),
          ),
          const SizedBox(height: 22),
        ],
        SectionHeader(label: t.appearance),
        const SizedBox(height: 10),
        GlassPanel(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  for (final option in [
                    (ThemeMode.light, Icons.light_mode_rounded, t.themeLight),
                    (ThemeMode.dark, Icons.dark_mode_rounded, t.themeDark),
                    (ThemeMode.system, Icons.brightness_auto_rounded, t.themeSystem),
                  ]) ...[
                    if (option.$1 != ThemeMode.light) const SizedBox(width: 8),
                    Expanded(
                      child: _ThemeChoice(
                        icon: option.$2,
                        label: option.$3,
                        selected: session.themeMode == option.$1,
                        onTap: () => session.setThemeMode(option.$1),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 10),
              Text(t.themeHint, style: TextStyle(color: p.inkMuted, fontSize: 12, height: 1.4)),
            ],
          ),
        ),
        const SizedBox(height: 22),
        SectionHeader(label: t.language),
        const SizedBox(height: 10),
        GlassPanel(
          padding: const EdgeInsets.all(12),
          child: SizedBox(
            width: double.infinity,
            child: SegmentedButton<AppLang>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: AppLang.fr, label: Text('🇫🇷  Français')),
                ButtonSegment(value: AppLang.en, label: Text('🇬🇧  English')),
              ],
              selected: {session.lang},
              onSelectionChanged: (value) => session.setLang(value.first),
            ),
          ),
        ),
        const SizedBox(height: 22),
        SectionHeader(
          label: t.safetyReadiness,
          trailing: _loadingChecks
              ? null
              : Text(
                  '$ready/${_checks.length}',
                  style: TextStyle(
                    color: ready == _checks.length ? p.success : p.warning,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
        ),
        const SizedBox(height: 10),
        GlassPanel(
          padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
          child: _loadingChecks
              ? const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator()))
              : Column(
                  children: [
                    for (final check in _checks)
                      _ReadinessRow(
                        check: check,
                        title: t.needTitle(check.need),
                        body: t.needBody(check.need),
                        grantLabel: check.permanentlyDenied ? t.openSettings : t.allow,
                        onGrant: () => _grant(check.need),
                      ),
                  ],
                ),
        ),
        const SizedBox(height: 22),
        SectionHeader(label: t.locationInfo),
        const SizedBox(height: 10),
        GlassPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const IconBadge(icon: Icons.place_rounded, size: 42),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(session.savedHeadline(t), style: TextStyle(color: p.ink, fontWeight: FontWeight.w700)),
                        Text(session.savedKindLabel(t), style: TextStyle(color: p.inkMuted, fontSize: 12.5)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              LocationIndicator(status: session.location, label: session.liveGpsLabel(t)),
              const SizedBox(height: 12),
              SecondaryButton(
                onLight: true,
                icon: Icons.map_outlined,
                label: t.chooseOnMap,
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const LocationMapScreen()),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        SectionHeader(label: t.alertPrefs),
        const SizedBox(height: 10),
        const _DistressEditor(),
        const SizedBox(height: 12),
        GlassPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.timer_outlined, color: p.accentText, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      t.graceLabel,
                      style: TextStyle(color: p.ink, fontWeight: FontWeight.w600, fontSize: 14),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final minutes in _graceChoices)
                    ChoiceChip(
                      label: Text('$minutes ${t.minutesShort}'),
                      selected: grace == minutes,
                      showCheckmark: false,
                      selectedColor: p.accent,
                      backgroundColor: p.field,
                      labelStyle: TextStyle(
                        color: grace == minutes ? Colors.white : p.ink,
                        fontWeight: FontWeight.w600,
                      ),
                      side: BorderSide(color: grace == minutes ? p.accent : p.fieldBorder),
                      shape: const StadiumBorder(),
                      onSelected: (_) => session.setSafetyPrefs(grace: minutes, radius: session.destinationRadiusM),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Text(t.graceExplained(grace), style: TextStyle(color: p.inkMuted, fontSize: 12, height: 1.4)),
            ],
          ),
        ),
        const SizedBox(height: 22),
        SectionHeader(label: t.privacy),
        const SizedBox(height: 10),
        GlassPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.lock_outline_rounded, color: p.brand, size: 18),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(t.privacyBody, style: TextStyle(color: p.inkMuted, fontSize: 13, height: 1.45)),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SecondaryButton(
                onLight: true,
                danger: true,
                icon: Icons.delete_sweep_rounded,
                label: t.clearHistoryTitle,
                onPressed: _clearHistory,
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline_rounded, color: p.brand, size: 18),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(t.notRescue, style: TextStyle(color: p.inkMuted, fontSize: 12.5, height: 1.45)),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 26),
        SecondaryButton(label: t.signOut, icon: Icons.logout_rounded, onPressed: () => session.signOut()),
      ],
    );
  }
}

class _ThemeChoice extends StatelessWidget {
  const _ThemeChoice({required this.icon, required this.label, required this.selected, required this.onTap});

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        decoration: BoxDecoration(
          gradient: selected ? AppDecor.buttonFor(context.palette) : null,
          color: selected ? null : p.field,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: selected ? Colors.transparent : p.fieldBorder),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Column(
                children: [
                  Icon(icon, color: selected ? Colors.white : p.brand, size: 22),
                  const SizedBox(height: 4),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: selected ? Colors.white : p.ink,
                      fontWeight: FontWeight.w600,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ReadinessRow extends StatelessWidget {
  const _ReadinessRow({
    required this.check,
    required this.title,
    required this.body,
    required this.grantLabel,
    required this.onGrant,
  });

  final SafetyCheck check;
  final String title;
  final String body;
  final String grantLabel;
  final VoidCallback onGrant;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(
              check.granted ? Icons.check_circle_rounded : Icons.error_outline_rounded,
              color: check.granted ? p.success : p.warning,
              size: 20,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(color: p.ink, fontWeight: FontWeight.w600, fontSize: 13.5)),
                Text(body, style: TextStyle(color: p.inkMuted, fontSize: 12, height: 1.35)),
              ],
            ),
          ),
          if (!check.granted)
            TextButton(onPressed: onGrant, child: Text(grantLabel)),
        ],
      ),
    );
  }
}

class _DistressEditor extends StatefulWidget {
  const _DistressEditor();

  @override
  State<_DistressEditor> createState() => _DistressEditorState();
}

class _DistressEditorState extends State<_DistressEditor> {
  late final TextEditingController _text;

  @override
  void initState() {
    super.initState();
    _text = TextEditingController(text: context.read<MockSession>().distressMessage);
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final session = context.watch<MockSession>();
    final t = session.t;
    return GlassPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.sms_outlined, color: p.accentText, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  t.distressEdit,
                  style: TextStyle(color: p.ink, fontWeight: FontWeight.w600, fontSize: 14),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          AppField(controller: _text, hint: t.distressPreview, maxLines: 3),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: SizedBox(
              width: 170,
              child: PrimaryButton(
                label: t.save,
                icon: Icons.check_rounded,
                onPressed: () {
                  session.setDistress(_text.text);
                  FocusScope.of(context).unfocus();
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t.messageSaved)));
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
