import 'package:flutter/material.dart';

import '../../../../../services/search_history_service.dart';
import '../../shared/video_item.dart';

class VideoSearchDelegate extends SearchDelegate<VideoItem?> {
  VideoSearchDelegate({
    required this.videos,
    required this.historyService,
  });

  final List<VideoItem> videos;
  final SearchHistoryService historyService;

  List<VideoItem> _filterVideos(String searchText) {
    final query = searchText.trim().toLowerCase();
    if (query.isEmpty) return videos;
    return videos.where((video) {
      return video.title.toLowerCase().contains(query) ||
          video.channelName.toLowerCase().contains(query) ||
          video.description.toLowerCase().contains(query);
    }).toList();
  }

  @override
  String get searchFieldLabel => 'Search videos';

  @override
  List<Widget>? buildActions(BuildContext context) {
    return [
      if (query.isNotEmpty)
        IconButton(
          onPressed: () => query = '',
          icon: const Icon(Icons.clear_rounded),
        ),
    ];
  }

  @override
  Widget? buildLeading(BuildContext context) {
    return IconButton(
      onPressed: () => close(context, null),
      icon: const Icon(Icons.arrow_back_rounded),
    );
  }

  @override
  Widget buildSuggestions(BuildContext context) {
    if (query.trim().isNotEmpty) {
      final matches = _filterVideos(query);
      return _buildSearchList(context, matches, emptyText: 'No matching videos');
    }

    return FutureBuilder<List<String>>(
      future: historyService.loadHistory(),
      builder: (context, snapshot) {
        final history = snapshot.data ?? const <String>[];
        if (history.isEmpty) {
          return const _SearchEmptyState(
            icon: Icons.youtube_searched_for_rounded,
            text: 'Search videos by title, channel, or description',
          );
        }

        return ListView(
          children: [
            ListTile(
              title: const Text(
                'Recent searches',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            ...history.map((item) {
              return ListTile(
                leading: const Icon(Icons.history_rounded),
                title: Text(item),
                onTap: () {
                  query = item;
                  showResults(context);
                },
              );
            }),
          ],
        );
      },
    );
  }

  @override
  Widget buildResults(BuildContext context) {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      return const _SearchEmptyState(
        icon: Icons.search_rounded,
        text: 'Type something to search videos',
      );
    }

    historyService.addQuery(trimmed);
    final results = _filterVideos(trimmed);
    return _buildSearchList(
      context,
      results,
      emptyText: 'No videos found for "$trimmed"',
    );
  }

  Widget _buildSearchList(
    BuildContext context,
    List<VideoItem> videos, {
    required String emptyText,
  }) {
    if (videos.isEmpty) {
      return _SearchEmptyState(
        icon: Icons.search_off_rounded,
        text: emptyText,
      );
    }

    return ListView.builder(
      itemCount: videos.length,
      itemBuilder: (context, index) {
        final video = videos[index];
        return ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          leading: const Icon(Icons.ondemand_video_rounded),
          title: Text(
            video.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Text(
            video.channelName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          onTap: () => close(context, video),
        );
      },
    );
  }
}

class _SearchEmptyState extends StatelessWidget {
  const _SearchEmptyState({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 32, color: Theme.of(context).colorScheme.outline),
            const SizedBox(height: 10),
            Text(text, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
