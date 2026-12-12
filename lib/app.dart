import 'package:flutter/material.dart';

import 'screens/auth_gate.dart';
import 'theme/app_theme.dart';

class MysaApp extends StatelessWidget {
  const MysaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'StyledKloset — Your Style, Your Closet',
      theme: AppTheme.light,
      home: const AuthGate(),
    );
  }
}
