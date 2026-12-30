import 'package:clerk_flutter/clerk_flutter.dart';
import 'package:flutter/material.dart';

import 'config/app_config.dart';
import 'config/app_style.dart';
import 'core/services.dart';
import 'core/theme.dart';
import 'features/auth/auth_gate.dart';
import 'features/splash/splash_screen.dart';
import 'widgets/states.dart';

class App extends StatefulWidget {
  const App({super.key});

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  ClerkAuthState? _auth;
  String? _error;

  @override
  void initState() {
    super.initState();
    _start();
  }

  /// Start Clerk while the splash screen is showing.
  Future<void> _start() async {
    setState(() => _error = null);
    if (AppConfig.clerkPublishableKey.isEmpty ||
        AppConfig.clerkPublishableKey.contains('REPLACE_ME')) {
      setState(
        () => _error =
            'Add your Clerk publishable key to '
            'config/dev.json, then run with '
            '--dart-define-from-file=config/dev.json',
      );
      return;
    }
    try {
      final minimum = Future<void>.delayed(AppStyle.splashMinimum);
      final auth = await ClerkAuthState.create(
        config: ClerkAuthConfig(publishableKey: AppConfig.clerkPublishableKey),
      );
      await minimum;
      if (!mounted || auth.isNotAvailable) {
        auth.terminate();
        if (mounted) setState(() => _error = 'Check your internet connection.');
        return;
      }
      setUpServices(auth);
      setState(() => _auth = auth);
    } catch (e) {
      debugPrint('Startup failed: $e');
      if (mounted) setState(() => _error = 'Check your internet connection.');
    }
  }

  @override
  void dispose() {
    _auth?.terminate();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = _auth;
    final error = _error;
    return ValueListenableBuilder(
      valueListenable: themeMode,
      builder: (context, mode, _) => MaterialApp(
        key: ValueKey(auth != null),
        title: AppConfig.appName,
        debugShowCheckedModeBanner: false,
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        themeMode: mode,
        // ClerkAuth sits above the navigator so every screen can use it.
        builder: auth == null
            ? null
            : (context, child) => ClerkAuth(
                authState: auth,
                child: ClerkErrorListener(child: child!),
              ),
        home: auth != null
            ? const AuthGate()
            : error == null
            ? const SplashScreen()
            : Scaffold(
                body: MessageView(
                  icon: Icons.cloud_off,
                  title: 'Could not start',
                  message: error,
                  onAction: _start,
                ),
              ),
      ),
    );
  }
}
