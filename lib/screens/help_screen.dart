import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/mock_session.dart';
import '../theme/app_theme.dart';
import '../widgets/components.dart';

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.watch<MockSession>().t;
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(AppSpace.page, 4, AppSpace.page, 28),
      children: [
        PageHeader(title: t.help),
        const SizedBox(height: 18),
        GlassBox(
          padding: const EdgeInsets.all(18),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconBadge(icon: Icons.menu_book_rounded, size: 42, color: p.onBgMuted),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  t.helpBody,
                  style: TextStyle(color: p.onBg, fontSize: 14, height: 1.55),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        GlassBox(
          padding: const EdgeInsets.all(18),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppColors.alert.withValues(alpha: 0.28),
              AppColors.burgundy.withValues(alpha: 0.1),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const IconBadge(icon: Icons.health_and_safety_rounded, size: 42, filled: true),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  t.notRescue,
                  style: TextStyle(color: p.onBg, fontSize: 13.5, height: 1.5),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
