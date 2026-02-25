import 'package:flutter/material.dart';

import '../../services/auth_service.dart';
import '../widgets/theme_toggle_button.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final user = AuthService.instance.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Home"),
        actions: [
          const ThemeToggleButton(),
          IconButton(
            onPressed: () => AuthService.instance.signOut(),
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: Center(
        child: Text(
          "UID: ${user?.uid}\nEmail: ${user?.email}\nPhone: ${user?.phoneNumber}",
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}
