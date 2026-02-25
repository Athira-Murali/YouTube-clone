enum AppTab { home, downloads, videos, profile }

extension AppTabX on AppTab {
  String get routeSegment => switch (this) {
    AppTab.home => 'home',
    AppTab.downloads => 'downloads',
    AppTab.videos => 'videos',
    AppTab.profile => 'profile',
  };

  static AppTab fromRouteName(String? routeName) {
    if (routeName == null || routeName.isEmpty || routeName == '/') {
      return AppTab.home;
    }

    final normalized = routeName.toLowerCase();
    final segment = normalized.replaceFirst(RegExp(r'^/'), '').split('/').first;

    return switch (segment) {
      'home' => AppTab.home,
      'downloads' || 'download-management' => AppTab.downloads,
      'videos' || 'video' || 'download-videos' => AppTab.videos,
      'profile' => AppTab.profile,
      _ => AppTab.home,
    };
  }
}
