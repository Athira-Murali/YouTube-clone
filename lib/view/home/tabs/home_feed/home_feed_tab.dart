import 'package:flutter/material.dart';

import '../shared/video_items.dart';
import 'widgets/video_card.dart';

class HomeFeedTab extends StatefulWidget {
  const HomeFeedTab({super.key});

  @override
  State<HomeFeedTab> createState() => _HomeFeedTabState();
}

class _HomeFeedTabState extends State<HomeFeedTab>
    with AutomaticKeepAliveClientMixin<HomeFeedTab> {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return ListView.builder(
      key: const PageStorageKey('home-feed-list'),
      itemCount: videoItems.length,
      itemBuilder: (context, index) => VideoCard(video: videoItems[index]),
    );
  }
}

