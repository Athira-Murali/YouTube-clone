import 'package:flutter/material.dart';

import '../shared/video_items.dart';
import 'video_details/video_details_screen.dart';
import 'widgets/video_card.dart';

class HomeFeedTab extends StatelessWidget {
  const HomeFeedTab({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      key: const PageStorageKey('home-feed-list'),
      itemCount: videoItems.length,
      itemBuilder: (context, index) {
        final video = videoItems[index];
        return VideoCard(
          video: video,
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => VideoDetailsScreen(video: video),
              ),
            );
          },
        );
      },
    );
  }
}
