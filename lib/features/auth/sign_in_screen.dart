import 'package:clerk_flutter/clerk_flutter.dart';
import 'package:flutter/material.dart';

import '../../config/app_style.dart';
import '../../widgets/animations.dart';

/// Clerk's widget handles sign up, sign in and whatever methods you turn on
/// in the Clerk dashboard.
class SignInScreen extends StatelessWidget {
  const SignInScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppStyle.spacing),
            child: FadeSlideIn(
              child: Column(
                children: [
                  Image.asset('assets/logo.png', width: 80),
                  const SizedBox(height: AppStyle.spacing),
                  const ClerkAuthentication(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
