import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';
import 'dart:async';

class CustomVideoPlayer extends StatefulWidget {
  const CustomVideoPlayer({super.key, required this.videoUrl});

  final String videoUrl;

  @override
  State<CustomVideoPlayer> createState() => _CustomVideoPlayerState();
}

class _CustomVideoPlayerState extends State<CustomVideoPlayer> {
  late final VideoPlayerController _controller;
  String? _errorMessage;

  bool _showControls = true;
  Timer? _hideTimer;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.networkUrl(Uri.parse(widget.videoUrl))
      ..initialize()
          .then((_) {
            if (!mounted) return;
            setState(() {});
            _controller.addListener(_onControllerChanged);
            _startAutoHideIfPlaying();
          })
          .catchError((error) {
            if (!mounted) return;
            final message = switch (error) {
              PlatformException _ =>
                'Video engine is not ready on this device.',
              _ => 'Unable to load this video.',
            };
            setState(() => _errorMessage = message);
          });
  }

  void _onControllerChanged() {
  
    if (!mounted) return;
    setState(() {});
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    _controller.removeListener(_onControllerChanged);
    _controller.dispose();
    super.dispose();
  }

  void _toggleControls() {
    setState(() => _showControls = !_showControls);
    if (_showControls) {
      _startAutoHideIfPlaying();
    } else {
      _hideTimer?.cancel();
    }
  }

  void _startAutoHideIfPlaying() {
    _hideTimer?.cancel();
    if (!_controller.value.isInitialized) return;

    
    if (!_controller.value.isPlaying) {
      setState(() => _showControls = true);
      return;
    }

    // If playing, auto-hide after a short delay.
    _hideTimer = Timer(const Duration(seconds: 3), () {
      if (!mounted) return;
      setState(() => _showControls = false);
    });
  }

  Future<void> _togglePlayPause() async {
    if (!_controller.value.isInitialized) return;

    if (_controller.value.isPlaying) {
      await _controller.pause();
      setState(() => _showControls = true); // show controls when paused
      _hideTimer?.cancel();
    } else {
      await _controller.play();
      setState(() => _showControls = true);
      _startAutoHideIfPlaying();
    }
  }

  Future<void> _openFullscreen() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _FullscreenVideoPlayerScreen(controller: _controller),
      ),
    );

    if (!mounted) return;
    setState(() {});
    _startAutoHideIfPlaying();
  }

  @override
  Widget build(BuildContext context) {
    if (_errorMessage != null) {
      return _VideoError(message: _errorMessage!);
    }

    final isReady = _controller.value.isInitialized;

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: ColoredBox(
        color: Colors.black,
        child: AspectRatio(
          aspectRatio: isReady ? _controller.value.aspectRatio : 16 / 9,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              if (!isReady) return;
              _toggleControls();
            },
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (isReady)
                  VideoPlayer(_controller)
                else
                  const Center(child: CircularProgressIndicator()),

                if (isReady && (_showControls || !_controller.value.isPlaying))
                  _PlayPauseButton(
                    isPlaying: _controller.value.isPlaying,
                    onPressed: _togglePlayPause,
                  ),

                if (isReady && _showControls)
                  Positioned(
                    bottom: 8,
                    right: 8,
                    child: IconButton.filledTonal(
                      onPressed: _openFullscreen,
                      icon: const Icon(Icons.fullscreen_rounded),
                    ),
                  ),

                if (isReady && _showControls)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: VideoProgressIndicator(
                      _controller,
                      allowScrubbing: true,
                      colors: const VideoProgressColors(
                        playedColor: Colors.redAccent,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FullscreenVideoPlayerScreen extends StatefulWidget {
  const _FullscreenVideoPlayerScreen({required this.controller});

  final VideoPlayerController controller;

  @override
  State<_FullscreenVideoPlayerScreen> createState() =>
      _FullscreenVideoPlayerScreenState();
}

class _FullscreenVideoPlayerScreenState
    extends State<_FullscreenVideoPlayerScreen> {
  bool _showControls = true;
  Timer? _hideTimer;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);

    widget.controller.addListener(_onControllerChanged);
    _startAutoHideIfPlaying();
  }

  void _onControllerChanged() {
    if (!mounted) return;
    setState(() {});
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    widget.controller.removeListener(_onControllerChanged);

    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    super.dispose();
  }

  void _toggleControls() {
    setState(() => _showControls = !_showControls);
    if (_showControls) {
      _startAutoHideIfPlaying();
    } else {
      _hideTimer?.cancel();
    }
  }

  void _startAutoHideIfPlaying() {
    _hideTimer?.cancel();
    if (!widget.controller.value.isInitialized) return;

    if (!widget.controller.value.isPlaying) {
      setState(() => _showControls = true);
      return;
    }

    _hideTimer = Timer(const Duration(seconds: 3), () {
      if (!mounted) return;
      setState(() => _showControls = false);
    });
  }

  Future<void> _togglePlayPause() async {
    if (!widget.controller.value.isInitialized) return;

    if (widget.controller.value.isPlaying) {
      await widget.controller.pause();
      setState(() => _showControls = true);
      _hideTimer?.cancel();
    } else {
      await widget.controller.play();
      setState(() => _showControls = true);
      _startAutoHideIfPlaying();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isReady = widget.controller.value.isInitialized;

    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          if (!isReady) return;
          _toggleControls();
        },
        child: SafeArea(
          child: Center(
            child: AspectRatio(
              aspectRatio: isReady
                  ? widget.controller.value.aspectRatio
                  : 16 / 9,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  if (isReady)
                    VideoPlayer(widget.controller)
                  else
                    const Center(child: CircularProgressIndicator()),

                  if (isReady &&
                      (_showControls || !widget.controller.value.isPlaying))
                    _PlayPauseButton(
                      isPlaying: widget.controller.value.isPlaying,
                      onPressed: _togglePlayPause,
                    ),

                  if (_showControls)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: IconButton.filledTonal(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.fullscreen_exit_rounded),
                      ),
                    ),

                  if (isReady && _showControls)
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: VideoProgressIndicator(
                        widget.controller,
                        allowScrubbing: true,
                        colors: const VideoProgressColors(
                          playedColor: Colors.redAccent,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PlayPauseButton extends StatelessWidget {
  const _PlayPauseButton({required this.isPlaying, required this.onPressed});

  final bool isPlaying;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton.filledTonal(
      onPressed: onPressed,
      iconSize: 36,
      icon: Icon(isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded),
    );
  }
}

class _VideoError extends StatelessWidget {
  const _VideoError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: AspectRatio(
        aspectRatio: 16 / 9,
        child: ColoredBox(
          color: Colors.black12,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(message, textAlign: TextAlign.center),
            ),
          ),
        ),
      ),
    );
  }
}
