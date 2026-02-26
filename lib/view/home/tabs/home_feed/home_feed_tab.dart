import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../bloc/download_status_cubit.dart';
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
    );
  }
}
