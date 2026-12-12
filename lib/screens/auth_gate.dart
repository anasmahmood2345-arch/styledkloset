
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'login_screen.dart';
import 'onboarding_gate.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      // userChanges also observes user updates, including email verification.
      stream: FirebaseAuth.instance.userChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        if (snapshot.hasError) {
          return const Scaffold(
            body: Center(
              child: Text('Unable to check your login status.'),
            ),
          );
        }

        final user = snapshot.data;

        // Never display the homepage for an unverified account.
        if (user != null && user.emailVerified) {
          return OnboardingGate(key: ValueKey(user.uid), user: user);
        }

        return const LoginScreen();
      },
    );
  }
}
