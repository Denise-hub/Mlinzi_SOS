import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'data/app_database.dart';
import 'models/models.dart';
import 'screens/shell_screen.dart';
import 'services/app_prefs.dart';
import 'services/firebase_backend.dart';
import 'screens/splash_screen.dart';
import 'screens/welcome_screen.dart';
import 'state/mock_session.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  runApp(const BootApp());
}

class BootApp extends StatefulWidget {
  const BootApp({super.key});

  @override
  State<BootApp> createState() => _BootAppState();
}

class _BootAppState extends State<BootApp> with WidgetsBindingObserver {
  MockSession? _session;
  AppLang _lang = AppLang.fr;
  ThemeMode _themeMode = ThemeMode.system;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _open();
  }

  @override
  void dispose() {
    _session?.removeListener(_onSession);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _session?.onResume();
    }
  }

  void _onSession() {
    final session = _session;
    if (!mounted || session == null) return;
    if (session.lang == _lang && session.themeMode == _themeMode) return;
    setState(() {
      _lang = session.lang;
      _themeMode = session.themeMode;
    });
  }

  Future<void> _open() async {
    final started = DateTime.now();
    // Firebase takes a couple of seconds to start; overlap it with the local loads.
    unawaited(FirebaseBackend.initialize());
    // The theme is read first so the splash already uses the saved choice.
    final prefs = await AppPrefs.load();
    if (mounted) setState(() => _themeMode = MockSession.savedThemeMode(prefs));
    debugPrint('boot: prefs ${DateTime.now().difference(started).inMilliseconds} ms');
    AppDatabase database;
    try {
      database = await AppDatabase.open();
    } catch (error) {
      debugPrint('SQLite unavailable, using memory: $error');
      database = AppDatabase.memory();
    }
    debugPrint('boot: database ${DateTime.now().difference(started).inMilliseconds} ms');
    final session = MockSession(database: database);
    await session.bootstrap();
    final elapsed = DateTime.now().difference(started);
    const minimum = Duration(milliseconds: 1600);
    if (elapsed < minimum) await Future<void>.delayed(minimum - elapsed);
    if (!mounted) return;
    session.addListener(_onSession);
    debugPrint('Mlinzi SOS starting');
    setState(() {
      _session = session;
      _lang = session.lang;
      _themeMode = session.themeMode;
    });
  }

  @override
  Widget build(BuildContext context) {
    final session = _session;
    // One MaterialApp for the whole process. Replacing it when the splash
    // ends deactivates inherited widgets that still have dependents.
    return MaterialApp(
      title: 'Mlinzi SOS',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: _themeMode,
      themeAnimationDuration: const Duration(milliseconds: 350),
      navigatorObservers: [if (kDebugMode) _NavLog()],
      locale: Locale(_lang == AppLang.en ? 'en' : 'fr'),
      supportedLocales: const [Locale('fr'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) {
        final p = context.palette;
        final content = AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: p.isDark ? Brightness.light : Brightness.dark,
            statusBarBrightness: p.isDark ? Brightness.dark : Brightness.light,
            systemNavigationBarColor: Colors.transparent,
            systemNavigationBarIconBrightness: p.isDark ? Brightness.light : Brightness.dark,
          ),
          child: ColoredBox(
            color: p.bgTop,
            child: child ?? const SizedBox.expand(),
          ),
        );
        final current = _session;
        if (current == null) return content;
        // Above the navigator, so pushed pages such as registration can read the session.
        return ChangeNotifierProvider<MockSession>.value(
          value: current,
          child: content,
        );
      },
      home: AnimatedSwitcher(
        duration: const Duration(milliseconds: 420),
        child: session == null
            ? const SplashScreen(key: ValueKey('splash'), onDone: _stay)
            : const _SessionHome(key: ValueKey('session')),
      ),
    );
  }
}

void _stay() {}

class _SessionHome extends StatefulWidget {
  const _SessionHome({super.key});

  @override
  State<_SessionHome> createState() => _SessionHomeState();
}

class _SessionHomeState extends State<_SessionHome> {
  bool? _wasSignedIn;

  @override
  Widget build(BuildContext context) {
    final session = context.watch<MockSession>();
    final signedIn = session.signedIn;
    if (_wasSignedIn == true && !signedIn) {
      // Signing out from a pushed page (alert, journey, map) must not leave
      // that page, and the personal data on it, above the Welcome screen.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || context.read<MockSession>().signedIn) return;
        final nav = Navigator.of(context);
        if (nav.canPop()) nav.popUntil((route) => route.isFirst);
      });
    }
    _wasSignedIn = signedIn;
    return signedIn ? const ShellScreen() : const WelcomeScreen();
  }
}

/// Debug builds only: logs page changes so unexpected navigation can be traced.
class _NavLog extends NavigatorObserver {
  String _name(Route<dynamic>? route) =>
      route?.settings.name ?? route?.runtimeType.toString() ?? '-';

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      debugPrint('nav: push ${_name(route)} (${route.hashCode})');

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      debugPrint('nav: pop ${_name(route)} (${route.hashCode})\n${StackTrace.current.toString().split('\n').take(14).join('\n')}');

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      debugPrint('nav: remove ${_name(route)} (${route.hashCode})');

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) =>
      debugPrint('nav: replace ${_name(oldRoute)} -> ${_name(newRoute)}');
}
