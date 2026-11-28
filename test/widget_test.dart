import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mlinzi_sos/l10n/strings.dart';
import 'package:mlinzi_sos/models/models.dart';
import 'package:mlinzi_sos/theme/app_theme.dart';
import 'package:mlinzi_sos/widgets/brand.dart';
import 'package:mlinzi_sos/widgets/components.dart';
import 'package:mlinzi_sos/widgets/mlinzi_bottom_nav.dart';
import 'package:provider/provider.dart';
import 'package:mlinzi_sos/screens/shell_screen.dart';
import 'package:mlinzi_sos/screens/sign_in_screen.dart';
import 'package:mlinzi_sos/screens/welcome_screen.dart';
import 'package:mlinzi_sos/state/mock_session.dart';
import 'package:mlinzi_sos/widgets/auth_layout.dart';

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
    expect(find.text('Powered by DeniseM.'), findsOneWidget);
  });

  testWidgets('signed-in home shows SOS hold control', (tester) async {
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
    expect(find.byType(SosHoldButton), findsOneWidget);
    expect(find.text(session.t.holdSos), findsWidgets);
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
    expect(find.byType(HomeHeaderLogo), findsWidgets);
    expect(find.byType(AppBar), findsOneWidget);
    expect(find.byType(MlinziBottomNav), findsOneWidget);
    expect(find.text('Accueil'), findsWidgets);
    expect(find.text('Profil'), findsWidgets);
    expect(find.text('Contacts de confiance'), findsWidgets);
    expect(find.text('Urgence'), findsWidgets);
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

  test('palette uses deep navy and deep red', () {
    expect(AppColors.midnight, const Color(0xFF070E24));
    expect(AppColors.navy, const Color(0xFF13234F));
    expect(AppColors.navyDeep, const Color(0xFF0A1638));
    expect(AppColors.burgundy, const Color(0xFF7A1230));
    expect(AppColors.alert, const Color(0xFFC8193A));
    expect(AppColors.charcoal, const Color(0xFF161C33));
    expect(AppTheme.dark.textTheme.bodyMedium?.fontFamily, 'Poppins');
    final session = MockSession();
    expect(session.placeName, isEmpty);
    expect(session.savedKind, SavedPlaceKind.none);
    expect(session.savedLat, isNull);
  });

  test('light and dark themes carry their own palettes', () {
    final light = AppTheme.light;
    final dark = AppTheme.dark;
    expect(light.brightness, Brightness.light);
    expect(dark.brightness, Brightness.dark);
    final lp = light.extension<MlinziPalette>()!;
    final dp = dark.extension<MlinziPalette>()!;
    expect(lp.isDark, isFalse);
    expect(dp.isDark, isTrue);
    // Text on the backdrop must contrast with the backdrop in both themes.
    expect(lp.onBg.computeLuminance(), lessThan(0.1));
    expect(lp.bgTop.computeLuminance(), greaterThan(0.8));
    expect(dp.onBg.computeLuminance(), greaterThan(0.8));
    expect(dp.bgTop.computeLuminance(), lessThan(0.05));
  });

  testWidgets('theme choice changes the session and is remembered', (tester) async {
    final session = MockSession()..signedIn = true;
    session.setThemeMode(ThemeMode.light);
    expect(session.themeMode, ThemeMode.light);
    expect(MockSession.savedThemeMode({'themeMode': 'dark'}), ThemeMode.dark);
    expect(MockSession.savedThemeMode({}), ThemeMode.system);
  });

  testWidgets('language switch updates signed-in navigation labels', (tester) async {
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
    expect(find.text('Accueil'), findsWidgets);
    await tester.tap(find.byType(LanguageChip));
    await tester.pump();
    expect(find.text('Home'), findsWidgets);
    expect(find.text('Accueil'), findsNothing);
  });

  testWidgets('sign-in offers a real account and sign-out returns to login', (tester) async {
    final session = MockSession();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: session,
        child: MaterialApp(
          theme: AppTheme.dark,
          home: const _AuthGate(),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Connexion test · développement'), findsNothing);
    expect(find.text('denise@mlinzi.app'), findsNothing);
    expect(find.text('E-mail'), findsWidgets);
    expect(find.text('Mot de passe'), findsWidgets);
    expect(find.widgetWithText(AuthPillButton, 'CONNEXION'), findsOneWidget);
    session.signedIn = true;
    session.notifyListeners();
    await tester.pump();
    expect(find.byType(ShellScreen), findsOneWidget);
    // signOut awaits real platform I/O (prefs file, alarms), so it runs outside fake time.
    await tester.runAsync(() => session.signOut().timeout(const Duration(seconds: 5)));
    await tester.pump();
    expect(session.signedIn, isFalse);
    expect(find.byType(SignInScreen), findsOneWidget);
  });
}

class _AuthGate extends StatelessWidget {
  const _AuthGate();

  @override
  Widget build(BuildContext context) {
    final session = context.watch<MockSession>();
    return session.signedIn ? const ShellScreen() : const SignInScreen();
  }
}
