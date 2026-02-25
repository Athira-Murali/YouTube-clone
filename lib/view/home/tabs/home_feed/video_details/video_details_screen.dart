import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../bloc/video_download_cubit.dart';
import '../../shared/video_item.dart';
import 'widgets/custom_video_player.dart';
import 'widgets/expandable_text.dart';

class VideoDetailsScreen extends StatelessWidget {
  const VideoDetailsScreen({super.key, required this.video});

  final VideoItem video;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => VideoDownloadCubit(),
      child: Scaffold(
        appBar: AppBar(title: const Text('Video Details')),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            CustomVideoPlayer(videoUrl: video.videoUrl),
            const SizedBox(height: 16),
            Text(
              video.title,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 6),
            Text(
              '${video.channelName}  ${video.viewsLabel}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            Text(
              'Description',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            ExpandableText(text: video.description),
            const SizedBox(height: 20),
            const _DownloadSection(),
          ],
        ),
      ),
    );
  }
}

class _DownloadSection extends StatelessWidget {
  const _DownloadSection();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<VideoDownloadCubit, VideoDownloadState>(
      builder: (context, state) {
        final cubit = context.read<VideoDownloadCubit>();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (state.status == VideoDownloadStatus.downloading) ...[
              LinearProgressIndicator(value: state.progress),
              const SizedBox(height: 8),
              Text('Downloading ${(state.progress * 100).toInt()}%'),
              const SizedBox(height: 12),
            ],
            if (state.status == VideoDownloadStatus.failure &&
                state.errorMessage != null) ...[
              Text(
                state.errorMessage!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
              const SizedBox(height: 12),
            ],
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: state.status == VideoDownloadStatus.downloading
                    ? null
                    : state.status == VideoDownloadStatus.downloaded
                    ? cubit.reset
                    : cubit.startDownload,
                icon: Icon(
                  state.status == VideoDownloadStatus.downloaded
                      ? Icons.check_circle_rounded
                      : Icons.download_rounded,
                ),
                label: Text(
                  state.status == VideoDownloadStatus.downloading
                      ? 'Downloading...'
                      : state.status == VideoDownloadStatus.downloaded
                      ? 'Downloaded (Tap to reset)'
                      : 'Download',
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

