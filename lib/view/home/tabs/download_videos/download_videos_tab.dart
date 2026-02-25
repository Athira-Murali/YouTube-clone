import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../shared/video_items.dart';

class DownloadVideosTab extends StatefulWidget {
  const DownloadVideosTab({super.key});

  @override
  State<DownloadVideosTab> createState() => _DownloadVideosTabState();
}

class _DownloadVideosTabState extends State<DownloadVideosTab>
    with AutomaticKeepAliveClientMixin<DownloadVideosTab> {
  final Set<int> _downloadedIndexes = <int>{0, 2};

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return ListView.builder(
      key: const PageStorageKey('download-videos-list'),
      itemCount: videoItems.length,
      itemBuilder: (context, index) {
        final video = videoItems[index];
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

