import 'package:flutter/material.dart';

import '../../../../services/auth_service.dart';

class ProfileTab extends StatefulWidget {
  const ProfileTab({super.key});

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab>
    with AutomaticKeepAliveClientMixin<ProfileTab> {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final user = AuthService.instance.currentUser;
    return ListView(
      key: const PageStorageKey('profile-tab-list'),
      padding: const EdgeInsets.all(16),
      children: [
        CircleAvatar(
          radius: 36,
          child: Text(
            (user?.email?.isNotEmpty == true
                    ? user!.email![0]
                    : user?.phoneNumber?.isNotEmpty == true
                    ? user!.phoneNumber![0]
                    : 'U')
                .toUpperCase(),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          user?.email ?? user?.phoneNumber ?? 'Anonymous user',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 6),
        Text('UID: ${user?.uid ?? '-'}'),
        const SizedBox(height: 20),
        FilledButton.icon(
          onPressed: () => AuthService.instance.signOut(),
          icon: const Icon(Icons.logout),
          label: const Text('Sign out'),
        ),
      ],
    );
  }
}

