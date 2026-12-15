import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import 'login_screen.dart';
import 'main_shell.dart';

/// Chooses the root screen from the Firebase auth state.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final status = context.select<AuthProvider, AuthStatus>((a) => a.status);
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      child: switch (status) {
        AuthStatus.unknown => const Scaffold(
            key: ValueKey('splash'),
            body: Center(child: CircularProgressIndicator()),
          ),
        AuthStatus.authenticated => const MainShell(key: ValueKey('home')),
        AuthStatus.unauthenticated => const LoginScreen(key: ValueKey('login')),
      },
    );
  }
}

