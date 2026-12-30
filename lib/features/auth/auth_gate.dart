import 'package:clerk_flutter/clerk_flutter.dart';
import 'package:flutter/material.dart';

import '../../widgets/animations.dart';
import '../home/home_shell.dart';
import 'sign_in_screen.dart';

/// Signed-out users only ever see sign-in. Everything else is behind this.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return ClerkAuthBuilder(
      signedInBuilder: (context, auth) => const FadeSlideIn(child: HomeShell()),
      signedOutBuilder: (context, auth) => const SignInScreen(),
    );
  }
}
