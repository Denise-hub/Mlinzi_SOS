import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'screens/shell_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/welcome_screen.dart';
import 'state/mock_session.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: AppColors.midnight,
    ),
  );
  runApp(const MlinziApp());
}

class MlinziApp extends StatefulWidget {
  const MlinziApp({super.key});

  @override
  State<MlinziApp> createState() => _MlinziAppState();
}

class _MlinziAppState extends State<MlinziApp> {
  bool _showSplash = true;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => MockSession(),
      child: MaterialApp(
        title: 'Mlinzi SOS',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        supportedLocales: const [Locale('fr'), Locale('en')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        builder: (context, child) {
          return ColoredBox(
            color: AppColors.midnight,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: child ?? const SizedBox.shrink(),
              ),
            ),
          );
        },
        home: _showSplash
            ? SplashScreen(
                onDone: () {
                  if (mounted) setState(() => _showSplash = false);
                },
              )
            : const _SessionHome(),
      ),
    );
  }
}

class _SessionHome extends StatelessWidget {
  const _SessionHome();

  @override
  Widget build(BuildContext context) {
    final session = context.watch<MockSession>();
    return session.signedIn ? const ShellScreen() : const WelcomeScreen();
  }
}
