import 'package:flutter/material.dart';

class ProfileSignOutButton extends StatelessWidget {
  const ProfileSignOutButton({
    super.key,
    required this.isLoading,
    required this.onPressed,
  });

  final bool isLoading;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: isLoading ? null : onPressed,
      icon: const Icon(Icons.logout),
      label: Text(isLoading ? 'Signing out...' : 'Sign out'),
    );
  }
}
