import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../bloc/bottom_nav_cubit.dart';
import '../../bloc/download_status_cubit.dart';
import '../../services/auth_service.dart';
import '../widgets/theme_toggle_button.dart';
import 'app_tab.dart';
import 'tabs/download_management/download_management_tab.dart';
import 'tabs/download_videos/download_videos_tab.dart';
import 'tabs/home_feed/home_feed_tab.dart';
import 'tabs/profile/profile_tab.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key, this.initialTab = AppTab.home});

  final AppTab initialTab;

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => BottomNavCubit(initialTab: initialTab)),
        BlocProvider(create: (_) => DownloadStatusCubit()..initialize()),
      ],
      child: const _HomeShell(),
    );
  }
}

class _HomeShell extends StatefulWidget {
  const _HomeShell();

  @override
  State<_HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<_HomeShell> {
  final PageStorageBucket _bucket = PageStorageBucket();
  late final List<Widget> _pages = const [
    HomeFeedTab(),
    DownloadManagementTab(),
    DownloadVideosTab(),
    ProfileTab(),
  ];

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<BottomNavCubit, AppTab>(
      builder: (context, selectedTab) {
        return Scaffold(
          appBar: AppBar(
            title: Text(_titleForTab(selectedTab)),
            actions: [
              const ThemeToggleButton(),
              if (selectedTab == AppTab.profile)
                IconButton(
                  onPressed: () => AuthService.instance.signOut(),
                  icon: const Icon(Icons.logout),
                ),
            ],
          ),
          body: PageStorage(
            bucket: _bucket,
            child: IndexedStack(index: selectedTab.index, children: _pages),
          ),
          bottomNavigationBar: BottomNavigationBar(
            type: BottomNavigationBarType.fixed,
            currentIndex: selectedTab.index,
            onTap: (index) => _onTabSelected(context, AppTab.values[index]),
            items: [
              BottomNavigationBarItem(
                icon: _NavTabIcon(
                  active: selectedTab == AppTab.home,
                  inactiveIcon: Icons.home_outlined,
                  activeIcon: Icons.home_rounded,
                ),
                label: 'Home',
              ),
              BottomNavigationBarItem(
                icon: _NavTabIcon(
                  active: selectedTab == AppTab.downloads,
                  inactiveIcon: Icons.download_outlined,
                  activeIcon: Icons.download_done_rounded,
                ),
                label: 'Downloads',
              ),
              BottomNavigationBarItem(
                icon: _NavTabIcon(
                  active: selectedTab == AppTab.videos,
                  inactiveIcon: Icons.video_library_outlined,
                  activeIcon: Icons.video_library_rounded,
                ),
                label: 'Videos',
              ),
              BottomNavigationBarItem(
                icon: _NavTabIcon(
                  active: selectedTab == AppTab.profile,
                  inactiveIcon: Icons.person_outline_rounded,
                  activeIcon: Icons.person_rounded,
                ),
                label: 'Profile',
              ),
            ],
          ),
        );
      },
    );
  }

  void _onTabSelected(BuildContext context, AppTab tab) {
    context.read<BottomNavCubit>().select(tab);
    SystemNavigator.routeInformationUpdated(
      uri: Uri.parse('/${tab.routeSegment}'),
      replace: true,
    );
  }

  String _titleForTab(AppTab tab) {
    return switch (tab) {
      AppTab.home => 'Home',
      AppTab.downloads => 'Download Management',
      AppTab.videos => 'Download Videos',
      AppTab.profile => 'Profile',
    };
  }
}

class _NavTabIcon extends StatelessWidget {
  const _NavTabIcon({
    required this.active,
    required this.inactiveIcon,
    required this.activeIcon,
  });

  final bool active;
  final IconData inactiveIcon;
  final IconData activeIcon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: active ? scheme.primaryContainer : Colors.transparent,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Icon(active ? activeIcon : inactiveIcon),
    );
  }
}
