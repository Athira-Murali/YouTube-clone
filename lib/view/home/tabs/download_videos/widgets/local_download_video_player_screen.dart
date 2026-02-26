import 'dart:io';

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

class LocalDownloadVideoPlayerScreen extends StatefulWidget {
  const LocalDownloadVideoPlayerScreen({
    super.key,
    required this.videoFile,
    required this.title,
  });

  final File videoFile;
  final String title;

  @override
  State<LocalDownloadVideoPlayerScreen> createState() =>
      _LocalDownloadVideoPlayerScreenState();
}

class _LocalDownloadVideoPlayerScreenState
    extends State<LocalDownloadVideoPlayerScreen> {
  late final VideoPlayerController _controller;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.file(widget.videoFile)
      ..initialize()
          .then((_) async {
            if (!mounted) return;
            setState(() {});
            await _controller.play();
          })
          .catchError((_) {
            if (!mounted) return;
            setState(() => _errorMessage = 'Unable to play this video file.');
          });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.title, maxLines: 1)),
      body: Center(
        child: _errorMessage != null
            ? Text(_errorMessage!)
            : !_controller.value.isInitialized
            ? const CircularProgressIndicator()
            : AspectRatio(
                aspectRatio: _controller.value.aspectRatio,
                child: Stack(
                  alignment: Alignment.bottomCenter,
                  children: [
                    VideoPlayer(_controller),
                    VideoProgressIndicator(_controller, allowScrubbing: true),
                    Positioned(
                      bottom: 16,
                      child: IconButton.filled(
                        onPressed: () async {
                          if (_controller.value.isPlaying) {
                            await _controller.pause();
                          } else {
                            await _controller.play();
                          }
                          if (mounted) {
                            setState(() {});
                          }
                        },
                        icon: Icon(
                          _controller.value.isPlaying
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
