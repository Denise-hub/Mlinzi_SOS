import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/mock_session.dart';
import '../theme/app_theme.dart';
import '../widgets/brand.dart';
import 'contacts_screen.dart';
import 'history_screen.dart';
import 'home_screen.dart';
import 'settings_screen.dart';

class ShellScreen extends StatefulWidget {
  const ShellScreen({super.key, this.initialIndex = 0});

  final int initialIndex;

  @override
  State<ShellScreen> createState() => _ShellScreenState();
}

class _ShellScreenState extends State<ShellScreen> {
  late int _index = widget.initialIndex;

  @override
  Widget build(BuildContext context) {
    final t = context.watch<MockSession>().t;
    return Scaffold(
      backgroundColor: AppColors.midnight,
      appBar: _index == 0
          ? AppBar(
              backgroundColor: AppColors.midnight,
              surfaceTintColor: Colors.transparent,
              scrolledUnderElevation: 0,
              toolbarHeight: 64,
              titleSpacing: 20,
              centerTitle: false,
              title: const HomeHeaderLogo(),
              actions: [
                IconButton(
                  tooltip: t.settings,
                  onPressed: () => setState(() => _index = 3),
                  icon: const Icon(
                    Icons.account_circle_outlined,
                    color: AppColors.mutedBlue,
                  ),
                ),
                const SizedBox(width: 8),
              ],
            )
          : null,
      body: IndexedStack(
        index: _index,
        children: [
          HomeScreen(
            onOpenContacts: () => setState(() => _index = 1),
            onOpenHistory: () => setState(() => _index = 2),
          ),
          const ContactsScreen(),
          const HistoryScreen(),
          const SettingsScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (value) => setState(() => _index = value),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            selectedIcon: const Icon(Icons.home),
            label: t.home,
          ),
          NavigationDestination(
            icon: const Icon(Icons.people_outline),
            selectedIcon: const Icon(Icons.people),
            label: t.contacts,
          ),
          NavigationDestination(
            icon: const Icon(Icons.history),
            label: t.history,
          ),
          NavigationDestination(
            icon: const Icon(Icons.settings_outlined),
            selectedIcon: const Icon(Icons.settings),
            label: t.settings,
          ),
        ],
      ),
    );
  }
}
