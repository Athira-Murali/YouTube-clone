class VideoItem {
  const VideoItem({
    required this.title,
    required this.channelName,
    required this.viewsLabel,
    required this.thumbnailUrl,
    required this.videoUrl,
    required this.description,
  });

  final String title;
  final String channelName;
  final String viewsLabel;
  final String thumbnailUrl;
  final String videoUrl;
  final String description;
}
