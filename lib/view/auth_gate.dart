import 'package:flutter/material.dart';
import 'package:machine_test/view/login/login.dart';
import '../services/auth_service.dart';
import '../services/session_service.dart';
import 'home/app_tab.dart';
import 'home/home_page.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key, this.initialTab = AppTab.home});

  final AppTab initialTab;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder(
      stream: AuthService.instance.authStateChanges().asyncMap(
        (user) async => (
          user: user,
          hasValidSession: await SessionService.instance.isSessionValidFor(
            user,
          ),
        ),
      ),
      builder: (context, snapshot) {
        final data = snapshot.data;
        final user = data?.user;
        final hasValidSession = data?.hasValidSession ?? false;
        if (user == null || !hasValidSession) return const LoginChoicePage();
        return HomePage(initialTab: initialTab);
      },
    );
  }
}
