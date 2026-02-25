import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../bloc/bottom_nav_cubit.dart';
import '../../services/auth_service.dart';
import '../widgets/theme_toggle_button.dart';
import 'app_tab.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key, this.initialTab = AppTab.home});

  final AppTab initialTab;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => BottomNavCubit(initialTab: initialTab),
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
    _HomeFeedTab(),
    _DownloadManagementTab(),
    _DownloadVideosTab(),
    _ProfileTab(),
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

class _VideoCard extends StatelessWidget {
  const _VideoCard({required this.video});

  final VideoItem video;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {},
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 16 / 9,
              child: CachedNetworkImage(
                imageUrl: video.thumbnailUrl,
                fit: BoxFit.cover,
                placeholder: (context, url) => const Center(
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                errorWidget: (context, url, error) => const ColoredBox(
                  color: Colors.black12,
                  child: Center(
                    child: Icon(Icons.broken_image_outlined, size: 36),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    video.title,
                    style: Theme.of(context).textTheme.titleMedium,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "${video.channelName}  ${video.viewsLabel}",
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class VideoItem {
  const VideoItem({
    required this.title,
    required this.channelName,
    required this.viewsLabel,
    required this.thumbnailUrl,
  });

  final String title;
  final String channelName;
  final String viewsLabel;
  final String thumbnailUrl;
}

const List<VideoItem> _videoItems = [
  VideoItem(
    title: "Flutter State Management in 10 Minutes",
    channelName: "Dev Studio",
    viewsLabel: "184K views",
    thumbnailUrl: "https://picsum.photos/id/10/800/450",
  ),
  VideoItem(
    title: "Dart Collections Deep Dive",
    channelName: "Code Base",
    viewsLabel: "98K views",
    thumbnailUrl: "https://picsum.photos/id/20/800/450",
  ),
  VideoItem(
    title: "Build Responsive UI in Flutter",
    channelName: "Widget Works",
    viewsLabel: "256K views",
    thumbnailUrl: "https://picsum.photos/id/30/800/450",
  ),
  VideoItem(
    title: "Firebase Auth Full Integration",
    channelName: "App Labs",
    viewsLabel: "64K views",
    thumbnailUrl: "https://picsum.photos/id/40/800/450",
  ),
  VideoItem(
    title: "Animations You Can Reuse in Any App",
    channelName: "UX Flow",
    viewsLabel: "121K views",
    thumbnailUrl: "https://picsum.photos/id/50/800/450",
  ),
  VideoItem(
    title: "Clean Architecture for Flutter Projects",
    channelName: "Scale Apps",
    viewsLabel: "73K views",
    thumbnailUrl: "https://picsum.photos/id/60/800/450",
  ),
];

class _HomeFeedTab extends StatefulWidget {
  const _HomeFeedTab();

  @override
  State<_HomeFeedTab> createState() => _HomeFeedTabState();
}

class _HomeFeedTabState extends State<_HomeFeedTab>
    with AutomaticKeepAliveClientMixin<_HomeFeedTab> {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return ListView.builder(
      key: const PageStorageKey('home-feed-list'),
      itemCount: _videoItems.length,
      itemBuilder: (context, index) => _VideoCard(video: _videoItems[index]),
    );
  }
}

class _DownloadManagementTab extends StatefulWidget {
  const _DownloadManagementTab();

  @override
  State<_DownloadManagementTab> createState() => _DownloadManagementTabState();
}

class _DownloadManagementTabState extends State<_DownloadManagementTab>
    with AutomaticKeepAliveClientMixin<_DownloadManagementTab> {
  bool wifiOnly = true;
  bool smartDownloads = false;

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return ListView(
      key: const PageStorageKey('download-management-list'),
      padding: const EdgeInsets.all(16),
      children: [
        SwitchListTile(
          value: wifiOnly,
          onChanged: (v) => setState(() => wifiOnly = v),
          title: const Text('Wi-Fi only downloads'),
        ),
        SwitchListTile(
          value: smartDownloads,
          onChanged: (v) => setState(() => smartDownloads = v),
          title: const Text('Smart downloads'),
        ),
        const SizedBox(height: 8),
        const ListTile(
          leading: Icon(Icons.storage_rounded),
          title: Text('Storage used'),
          subtitle: Text('1.2 GB of 8 GB'),
        ),
        const ListTile(
          leading: Icon(Icons.speed_rounded),
          title: Text('Download quality'),
          subtitle: Text('720p'),
        ),
      ],
    );
  }
}

class _DownloadVideosTab extends StatefulWidget {
  const _DownloadVideosTab();

  @override
  State<_DownloadVideosTab> createState() => _DownloadVideosTabState();
}

class _DownloadVideosTabState extends State<_DownloadVideosTab>
    with AutomaticKeepAliveClientMixin<_DownloadVideosTab> {
  final Set<int> _downloadedIndexes = <int>{0, 2};

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return ListView.builder(
      key: const PageStorageKey('download-videos-list'),
      itemCount: _videoItems.length,
      itemBuilder: (context, index) {
        final video = _videoItems[index];
        final downloaded = _downloadedIndexes.contains(index);
        return ListTile(
          leading: ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: CachedNetworkImage(
              imageUrl: video.thumbnailUrl,
              width: 88,
              height: 50,
              fit: BoxFit.cover,
              placeholder: (context, url) =>
                  const ColoredBox(color: Colors.black12),
              errorWidget: (context, url, error) =>
                  const Icon(Icons.broken_image),
            ),
          ),
          title: Text(
            video.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Text(video.channelName),
          trailing: IconButton(
            onPressed: () => setState(() {
              if (downloaded) {
                _downloadedIndexes.remove(index);
              } else {
                _downloadedIndexes.add(index);
              }
            }),
            icon: Icon(
              downloaded ? Icons.check_circle_rounded : Icons.download_rounded,
            ),
          ),
        );
      },
    );
  }
}

class _ProfileTab extends StatefulWidget {
  const _ProfileTab();

  @override
  State<_ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<_ProfileTab>
    with AutomaticKeepAliveClientMixin<_ProfileTab> {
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
