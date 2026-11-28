import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mlinzi_sos/l10n/strings.dart';
import 'package:mlinzi_sos/models/models.dart';
import 'package:mlinzi_sos/theme/app_theme.dart';
import 'package:mlinzi_sos/widgets/brand.dart';
import 'package:mlinzi_sos/widgets/components.dart';
import 'package:provider/provider.dart';
import 'package:mlinzi_sos/screens/shell_screen.dart';
import 'package:mlinzi_sos/screens/welcome_screen.dart';
import 'package:mlinzi_sos/state/mock_session.dart';

void main() {
  testWidgets('welcome screen shows get started and sign in', (tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => MockSession(),
        child: MaterialApp(
          theme: AppTheme.dark,
          home: const WelcomeScreen(),
        ),
      ),
    );
    expect(find.byType(MlinziLogo), findsOneWidget);
    expect(find.bySemanticsLabel('Mlinzi SOS'), findsWidgets);
    expect(find.byType(PrimaryButton), findsOneWidget);
    expect(find.byType(SecondaryButton), findsOneWidget);
  });

  testWidgets('home header shows wordmark with bottom navigation', (tester) async {
    final session = MockSession()..signedIn = true;
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: session,
        child: MaterialApp(
          theme: AppTheme.dark,
          home: const ShellScreen(),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(HomeHeaderLogo), findsOneWidget);
    expect(find.byType(AppBar), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('logo widget is present', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: MlinziLogo())),
    );
    await tester.pump();
    expect(find.byType(MlinziLogo), findsOneWidget);
  });

  test('French is default copy and English exists', () {
    expect(const S(AppLang.fr).notRescue.toLowerCase(), contains('sauvetage'));
    expect(const S(AppLang.en).tagline, contains('Trusted Circle'));
  });

  test('palette uses midnight navy and alert red', () {
    expect(AppColors.midnight, const Color(0xFF101828));
    expect(AppColors.alert, const Color(0xFFE53935));
  });
}
