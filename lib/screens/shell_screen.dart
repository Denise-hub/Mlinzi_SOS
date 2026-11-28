import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/safety_permissions.dart';
import '../state/mock_session.dart';
import '../widgets/backdrop.dart';
import '../widgets/app_drawer.dart';
import '../widgets/auth_layout.dart';
import '../widgets/brand.dart';
import '../widgets/components.dart';
import '../widgets/mlinzi_bottom_nav.dart';
import 'activity_screen.dart';
import 'contacts_screen.dart';
import 'emergency_screen.dart';
import 'help_screen.dart';
import 'home_screen.dart';
import 'profile_screen.dart';
import 'settings_screen.dart';

class ShellScreen extends StatefulWidget {
  const ShellScreen({super.key, this.initialIndex = 0, this.initialDest});

  final int initialIndex;
  final ShellDest? initialDest;

  /// A pushed page (alert status, journey) asks the root shell to show a tab.
  static final ValueNotifier<ShellDest?> request = ValueNotifier(null);

  /// Returns to the root shell, which is the only one that watches sign-in,
  /// and shows [dest]. Never replace the root route with a new shell.
  static void open(BuildContext context, ShellDest dest) {
    request.value = dest;
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  State<ShellScreen> createState() => _ShellScreenState();
}

class _ShellScreenState extends State<ShellScreen> {
  late ShellDest _dest = widget.initialDest ?? _fromIndex(widget.initialIndex);

  @override
  void initState() {
    super.initState();
    ShellScreen.request.addListener(_onRequest);
    // SOS must send by itself, so SMS permission is asked now, not mid-emergency.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted || context.read<MockSession>().contacts.isEmpty) return;
      if (!await SafetyPermissions.smsGranted()) await SafetyPermissions.ensureSms();
    });
  }

  @override
  void dispose() {
    ShellScreen.request.removeListener(_onRequest);
    super.dispose();
  }

  void _onRequest() {
    final dest = ShellScreen.request.value;
    if (dest == null || !mounted) return;
    ShellScreen.request.value = null;
    setState(() => _dest = dest);
  }

  ShellDest _fromIndex(int index) {
    return switch (index.clamp(0, 3)) {
      1 => ShellDest.profile,
      2 => ShellDest.contacts,
      3 => ShellDest.emergency,
      _ => ShellDest.home,
    };
  }

  int? get _navIndex => switch (_dest) {
        ShellDest.home => 0,
        ShellDest.profile => 1,
        ShellDest.contacts => 2,
        ShellDest.emergency => 3,
        _ => null,
      };

  Future<void> _logOut() async {
    Navigator.of(context).pop();
    final t = context.read<MockSession>().t;
    final ok = await ConfirmSheet.ask(
      context: context,
      title: t.signOut,
      body: t.logOutConfirm,
      confirm: t.signOut,
      cancel: t.cancel,
    );
    if (ok && mounted) context.read<MockSession>().signOut();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.watch<MockSession>().t;
    return MlinziBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        drawerScrimColor: Colors.black.withValues(alpha: 0.45),
        resizeToAvoidBottomInset: true,
        drawer: MlinziDrawer(
          current: _dest,
          onSelect: (dest) {
            Navigator.of(context).pop();
            setState(() => _dest = dest);
          },
          onLogOut: _logOut,
        ),
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          scrolledUnderElevation: 0,
          toolbarHeight: 68,
          leadingWidth: 68,
          titleSpacing: 4,
          centerTitle: false,
          leading: Builder(
            builder: (context) => Center(
              child: GlassIconButton(
                tooltip: t.menu,
                icon: Icons.menu_rounded,
                onPressed: () => Scaffold.of(context).openDrawer(),
              ),
            ),
          ),
          title: const HomeHeaderLogo(),
          actions: const [
            Padding(
              padding: EdgeInsets.only(right: 16),
              child: Center(child: LanguageChip()),
            ),
          ],
        ),
        body: switch (_dest) {
          ShellDest.home => HomeScreen(
              onEditProfile: () => setState(() => _dest = ShellDest.profile),
              onOpenContacts: () => setState(() => _dest = ShellDest.contacts),
              onOpenActivity: () => setState(() => _dest = ShellDest.activity),
            ),
          ShellDest.profile => const ProfileScreen(),
          ShellDest.contacts => const ContactsScreen(),
          ShellDest.emergency => const EmergencyScreen(),
          ShellDest.activity => const ActivityScreen(),
          ShellDest.settings => const SettingsScreen(),
          ShellDest.help => const HelpScreen(),
        },
        bottomNavigationBar: MlinziBottomNav(
          index: _navIndex,
          onSelected: (value) => setState(() => _dest = _fromIndex(value)),
          items: [
            MlinziNavItem(icon: Icons.home_rounded, label: t.home),
            MlinziNavItem(icon: Icons.person_rounded, label: t.profileTab),
            MlinziNavItem(icon: Icons.group_rounded, label: t.trustedNav),
            MlinziNavItem(icon: Icons.emergency_rounded, label: t.emergencyTab, alert: true),
          ],
        ),
      ),
    );
  }
}
