import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'main_shell.dart';
import 'onboarding_screen.dart';

/// Reads the server once per authenticated session. An unavailable profile must
/// never be mistaken for either a completed or a new profile.
class OnboardingGate extends StatefulWidget {
  final User user;
  const OnboardingGate({super.key, required this.user});

  @override
  State<OnboardingGate> createState() => _OnboardingGateState();
}

class _OnboardingGateState extends State<OnboardingGate> {
  late Future<DocumentSnapshot<Map<String, dynamic>>> _profile;
  bool _completedThisSession = false;

  @override
  void initState() {
    super.initState();
    _profile = _load();
  }

  Future<DocumentSnapshot<Map<String, dynamic>>> _load() => FirebaseFirestore
      .instance.collection('users').doc(widget.user.uid)
      .get(const GetOptions(source: Source.server));

  @override
  Widget build(BuildContext context) {
    if (_completedThisSession) { return const MainShell(); }
    return FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      future: _profile,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        if (snapshot.hasError) {
          return Scaffold(body: Center(child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Text('Unable to load your profile. Check your connection and try again.'),
              const SizedBox(height: 16),
              FilledButton(onPressed: () => setState(() => _profile = _load()), child: const Text('Try again')),
              TextButton(onPressed: () => FirebaseAuth.instance.signOut(), child: const Text('Sign out')),
            ]),
          )));
        }
        final data = snapshot.data?.data() ?? <String, dynamic>{};
        if (data['onboardingCompleted'] == true) { return const MainShell(); }
        return OnboardingScreen(
          user: widget.user,
          initialData: data,
          onCompleted: () => setState(() => _completedThisSession = true),
        );
      },
    );
  }
}
