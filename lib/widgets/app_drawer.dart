import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/mock_session.dart';
import '../theme/app_theme.dart';
import 'brand.dart';
import 'profile_avatar.dart';

enum ShellDest { home, profile, contacts, emergency, activity, settings, help }

class MlinziDrawer extends StatelessWidget {
  const MlinziDrawer({
    super.key,
    required this.current,
    required this.onSelect,
    required this.onLogOut,
  });

  final ShellDest current;
  final ValueChanged<ShellDest> onSelect;
  final VoidCallback onLogOut;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final session = context.watch<MockSession>();
    final t = session.t;
    return Drawer(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      shadowColor: Colors.transparent,
      elevation: 0,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(right: Radius.circular(32)),
      ),
      clipBehavior: Clip.antiAlias,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: p.isDark
                ? const [Color(0xFF013A63), Color(0xFF01325A), Color(0xFF14203D)]
                : const [Color(0xFFFFFFFF), Color(0xFFF5F6FB), Color(0xFFF8EFF2)],
          ),
          border: Border(right: BorderSide(color: p.glassBorder)),
        ),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 12, 22, 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const MlinziLogo(height: 36, alignment: Alignment.centerLeft),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: p.glass,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: p.glassBorder),
                      ),
                      child: Row(
                        children: [
                          ProfileAvatar(
                            name: session.fullName,
                            bytes: session.avatarBytes,
                            size: 46,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  session.fullName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: p.onBg,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
                                  ),
                                ),
                                Text(
                                  session.email,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(color: p.onBgMuted, fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(14, 6, 14, 4),
                  children: [
                    _item(p, Icons.home_rounded, t.home, ShellDest.home),
                    _item(p, Icons.person_rounded, t.profileTab, ShellDest.profile),
                    _item(p, Icons.emergency_rounded, t.emergencyTab, ShellDest.emergency, alert: true),
                    _item(p, Icons.group_rounded, t.trustedNav, ShellDest.contacts),
                    const _Divider(),
                    _item(p, Icons.timeline_rounded, t.activity, ShellDest.activity),
                    _item(p, Icons.settings_rounded, t.settings, ShellDest.settings),
                    _item(p, Icons.help_outline_rounded, t.help, ShellDest.help),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 4, 14, 12),
                child: Material(
                  color: AppColors.alert.withValues(alpha: 0.14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: BorderSide(color: AppColors.alert.withValues(alpha: 0.35)),
                  ),
                  child: ListTile(
                    minTileHeight: 48,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                    leading: Icon(Icons.logout_rounded, color: p.accentText),
                    title: Text(
                      t.signOut,
                      style: TextStyle(color: p.onBg, fontWeight: FontWeight.w700),
                    ),
                    onTap: onLogOut,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _item(MlinziPalette p, IconData icon, String label, ShellDest dest, {bool alert = false}) {
    final selected = current == dest;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: selected ? AppDecor.buttonFor(p) : null,
          boxShadow: selected ? AppDecor.glow(AppColors.alert, alpha: 0.3, blur: 16) : null,
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(18),
          child: ListTile(
            selected: selected,
            minTileHeight: 46,
            visualDensity: VisualDensity.compact,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
            leading: Icon(
              icon,
              color: selected ? Colors.white : (alert ? p.accentText : p.onBgMuted),
            ),
            title: Text(
              label,
              style: TextStyle(
                color: selected ? Colors.white : p.onBg,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                fontSize: 14.5,
              ),
            ),
            trailing: selected
                ? const Icon(Icons.chevron_right_rounded, color: Colors.white70)
                : null,
            onTap: () => onSelect(dest),
          ),
        ),
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
      child: Divider(color: Colors.white.withValues(alpha: 0.12), height: 1),
    );
  }
}
