import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../bloc/download_status_cubit.dart';
import '../../../../services/search_history_service.dart';
import '../shared/video_item.dart';
import '../shared/video_items.dart';
import 'search/video_search_delegate.dart';
import 'video_details/video_details_screen.dart';
import 'widgets/video_card.dart';

class HomeFeedTab extends StatefulWidget {
  const HomeFeedTab({super.key});

  @override
  State<HomeFeedTab> createState() => _HomeFeedTabState();
}

class _HomeFeedTabState extends State<HomeFeedTab> {
  final SearchHistoryService _historyService = SearchHistoryService.instance;

  Future<void> _openSearch() async {
    final selected = await showSearch<VideoItem?>(
      context: context,
      delegate: VideoSearchDelegate(
        videos: videoItems,
        historyService: _historyService,
      ),
    );
    if (!mounted || selected == null) return;
    final downloadCubit = context.read<DownloadStatusCubit>();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: downloadCubit,
          child: VideoDetailsScreen(video: selected),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
          child: InkWell(
            borderRadius: BorderRadius.circular(28),
            onTap: _openSearch,
            child: InputDecorator(
              decoration: InputDecoration(
                hintText: 'Search videos',
                prefixIcon: const Icon(Icons.search_rounded),
                filled: true,
                fillColor: Theme.of(context).colorScheme.surfaceContainerHighest,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(28),
                  borderSide: BorderSide.none,
                ),
              ),
              child: const SizedBox.shrink(),
            ),
          ),
        ),
        Expanded(
          child: ListView.builder(
            key: const PageStorageKey('home-feed-list'),
            itemCount: videoItems.length,
            itemBuilder: (context, index) {
              final video = videoItems[index];
              return VideoCard(
                video: video,
                onTap: () {
                  final downloadCubit = context.read<DownloadStatusCubit>();
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => BlocProvider.value(
                        value: downloadCubit,
                        child: VideoDetailsScreen(video: video),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}
