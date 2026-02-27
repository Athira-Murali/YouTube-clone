import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:background_downloader/background_downloader.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../bloc/download_status_cubit.dart';
import '../../shared/video_item.dart';
import 'widgets/custom_video_player.dart';
import 'widgets/expandable_text.dart';

class VideoDetailsScreen extends StatelessWidget {
  const VideoDetailsScreen({super.key, required this.video});

  final VideoItem video;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: true,
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          title: const Text('Video details'),
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(6),
            children: [
              CustomVideoPlayer(videoUrl: video.videoUrl),
              const SizedBox(height: 16),
              _VideoActionsSection(video: video),
              const SizedBox(height: 16),
              Text(video.title, style: Theme.of(context).textTheme.titleLarge),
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
            ],
          ),
        ),
      ),
    );
  }
}

enum _Reaction { none, like, dislike }

enum _VideoQuality {
  auto('Auto', 'Recommended'),
  p1080('1080p', 'Full HD'),
  p720('720p', 'HD'),
  p480('480p', 'SD'),
  p360('360p', 'Data saver');

  const _VideoQuality(this.label, this.subtitle);
  final String label;
  final String subtitle;
}

class _VideoActionsSection extends StatefulWidget {
  const _VideoActionsSection({required this.video});

  final VideoItem video;

  @override
  State<_VideoActionsSection> createState() => _VideoActionsSectionState();
}

class _VideoActionsSectionState extends State<_VideoActionsSection> {
  _Reaction _reaction = _Reaction.none;
  _VideoQuality _selectedQuality = _VideoQuality.auto;

  Future<void> _showQualitySheet() async {
    final selected = await showModalBottomSheet<_VideoQuality>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              const ListTile(
                title: Text(
                  'Quality',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              ..._VideoQuality.values.map((quality) {
                final isSelected = quality == _selectedQuality;
                return ListTile(
                  leading: Icon(
                    isSelected
                        ? Icons.radio_button_checked_rounded
                        : Icons.radio_button_off_rounded,
                  ),
                  title: Text(quality.label),
                  subtitle: Text(quality.subtitle),
                  trailing: isSelected
                      ? Icon(
                          Icons.check_rounded,
                          color: Theme.of(context).colorScheme.primary,
                        )
                      : null,
                  onTap: () => Navigator.of(context).pop(quality),
                );
              }),
            ],
          ),
        );
      },
    );

    if (!mounted || selected == null || selected == _selectedQuality) return;

    setState(() => _selectedQuality = selected);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Video quality set to ${selected.label}')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<DownloadStatusCubit, DownloadStatusState>(
      builder: (context, state) {
        final cubit = context.read<DownloadStatusCubit>();
        final entry = cubit.entryForUrl(widget.video.videoUrl);

        final isDownloading = entry?.isActive ?? false;
        final isPaused = entry?.status == TaskStatus.paused;
        final isDownloaded = entry?.status == TaskStatus.complete;
        final isFailure =
            entry?.status == TaskStatus.failed ||
            entry?.status == TaskStatus.notFound;
        final progress = entry?.progress ?? 0.0;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                _ActionButton(
                  icon: Icons.thumb_up_alt_rounded,
                  activeIcon: Icons.thumb_up_rounded,
                  label: 'Like',
                  selected: _reaction == _Reaction.like,
                  onTap: () => setState(() {
                    _reaction = _reaction == _Reaction.like
                        ? _Reaction.none
                        : _Reaction.like;
                  }),
                ),
                _ActionButton(
                  icon: Icons.thumb_down_alt_rounded,
                  activeIcon: Icons.thumb_down_rounded,
                  label: 'Dislike',
                  selected: _reaction == _Reaction.dislike,
                  onTap: () => setState(() {
                    _reaction = _reaction == _Reaction.dislike
                        ? _Reaction.none
                        : _Reaction.dislike;
                  }),
                ),
                _ActionButton(
                  icon: Icons.share_outlined,
                  activeIcon: Icons.share_rounded,
                  label: 'Share',
                  selected: false,
                  onTap: () {
                    Clipboard.setData(
                      ClipboardData(text: widget.video.videoUrl),
                    );
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Video link copied')),
                    );
                  },
                ),
                _ActionButton(
                  icon: Icons.hd_rounded,
                  activeIcon: Icons.hd_rounded,
                  label: 'Quality: ${_selectedQuality.label}',
                  selected: false,
                  onTap: _showQualitySheet,
                ),
                _ActionButton(
                  icon: isPaused
                      ? Icons.play_arrow_rounded
                      : Icons.download_rounded,
                  activeIcon: Icons.check_circle_rounded,
                  label: isDownloading
                      ? (isPaused ? 'Resume' : 'Pause')
                      : isDownloaded
                      ? 'Downloaded'
                      : 'Download',
                  selected: isDownloaded,
                  onTap: isDownloading
                      ? () => isPaused
                            ? cubit.resumeDownload(entry!.taskId)
                            : cubit.pauseDownload(entry!.taskId)
                      : isDownloaded
                      ? () => cubit.removeDownload(entry!.taskId)
                      : () async {
                          await cubit.startDownload(
                            url: widget.video.videoUrl,
                            title: widget.video.title,
                          );
                          if (!context.mounted) return;
                          final error = context
                              .read<DownloadStatusCubit>()
                              .state
                              .errorMessage;
                          if (error != null) {
                            ScaffoldMessenger.of(
                              context,
                            ).showSnackBar(SnackBar(content: Text(error)));
                          }
                        },
                  progress: isDownloading ? progress : null,
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (isDownloading) ...[
              LinearProgressIndicator(value: progress),
              const SizedBox(height: 8),
              Text(
                isPaused
                    ? 'Paused at ${(progress * 100).toInt()}%'
                    : 'Downloading ${(progress * 100).toInt()}%',
              ),
            ],
            if (isFailure) ...[
              const SizedBox(height: 8),
              Text(
                'Download failed. Please try again.',
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.progress,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final double? progress;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AnimatedScale(
      scale: selected ? 1.08 : 1,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutBack,
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            color: selected ? scheme.primaryContainer : scheme.surfaceContainer,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (progress == null)
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  child: Icon(
                    selected ? activeIcon : icon,
                    key: ValueKey<bool>(selected),
                    size: 20,
                  ),
                )
              else
                SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    value: progress,
                    strokeWidth: 2.2,
                  ),
                ),
              const SizedBox(width: 8),
              Text(label),
            ],
          ),
        ),
      ),
    );
  }
}
