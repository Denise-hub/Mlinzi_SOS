import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../state/mock_session.dart';
import '../theme/app_theme.dart';
import '../widgets/brand.dart';
import '../widgets/components.dart';
import 'register_screen.dart';
import 'sign_in_screen.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.watch<MockSession>().t;
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(28, 8, 28, 20),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight - 28),
                child: Column(
                  children: [
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () {
                          final session = context.read<MockSession>();
                          session.setLang(
                            session.lang == AppLang.fr ? AppLang.en : AppLang.fr,
                          );
                        },
                        child: Text(
                          t.isFr ? 'EN' : 'FR',
                          style: const TextStyle(color: AppColors.mutedBlue),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    const MlinziLogo(width: 240),
                    const SizedBox(height: 28),
                    Text(
                      t.tagline,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.softWhite,
                        fontSize: 26,
                        height: 1.2,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      t.welcomeBody,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.mutedBlue,
                        fontSize: 15,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 36),
                    PrimaryButton(
                      label: t.getStarted,
                      urgent: true,
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => const RegisterScreen(),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SecondaryButton(
                      label: t.signIn,
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => const SignInScreen(),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      t.notRescue,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.mutedBlue,
                        fontSize: 11,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
