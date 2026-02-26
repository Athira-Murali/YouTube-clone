import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:screen_brightness/screen_brightness.dart';
import 'package:video_player/video_player.dart';
import 'package:volume_controller/volume_controller.dart';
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
  bool _seekBackwardOnDoubleTap = false;
  bool _showSeekIndicator = false;
  bool _lastSeekWasBackward = false;
  Timer? _seekIndicatorTimer;
  bool _isBrightnessGesture = true;
  bool _showLevelIndicator = false;
  Timer? _levelIndicatorTimer;
  double _brightnessLevel = 0.5;
  double _volumeLevel = 0.5;
  double _zoomScale = 1.0;
  double _baseZoomScale = 1.0;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.networkUrl(Uri.parse(widget.videoUrl))
      ..initialize()
          .then((_) {
            if (!mounted) return;
            setState(() {});
            _controller.addListener(_onControllerChanged);
            _loadMediaLevels();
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
    _seekIndicatorTimer?.cancel();
    _levelIndicatorTimer?.cancel();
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

  Future<void> _seekBy(Duration offset) async {
    if (!_controller.value.isInitialized) return;

    final position = _controller.value.position;
    final duration = _controller.value.duration;
    final nextMs = (position.inMilliseconds + offset.inMilliseconds).clamp(
      0,
      duration.inMilliseconds,
    );
    await _controller.seekTo(Duration(milliseconds: nextMs));
    _startAutoHideIfPlaying();
  }

  void _handleDoubleTapDown(TapDownDetails details, double width) {
    _seekBackwardOnDoubleTap = details.localPosition.dx < (width / 2);
  }

  Future<void> _handleDoubleTapSeek() async {
    _showSeekFeedback(_seekBackwardOnDoubleTap);
    await _seekBy(
      _seekBackwardOnDoubleTap
          ? const Duration(seconds: -10)
          : const Duration(seconds: 10),
    );
  }

  void _showSeekFeedback(bool isBackward) {
    _seekIndicatorTimer?.cancel();
    setState(() {
      _lastSeekWasBackward = isBackward;
      _showSeekIndicator = true;
    });
    _seekIndicatorTimer = Timer(const Duration(milliseconds: 700), () {
      if (!mounted) return;
      setState(() => _showSeekIndicator = false);
    });
  }

  void _handleScaleStart(ScaleStartDetails details) {
    _baseZoomScale = _zoomScale;
  }

  void _handleScaleUpdate(ScaleUpdateDetails details) {
    final nextScale = (_baseZoomScale * details.scale).clamp(1.0, 3.0);
    if ((nextScale - _zoomScale).abs() < 0.01) return;
    setState(() => _zoomScale = nextScale);
  }

  void _handleScaleEnd(ScaleEndDetails details) {
    if (_zoomScale < 1.02) {
      setState(() => _zoomScale = 1.0);
    }
  }

  Future<void> _loadMediaLevels() async {
    try {
      final brightness = await ScreenBrightness().application;
      if (mounted) {
        setState(() => _brightnessLevel = brightness.clamp(0.0, 1.0));
      }
    } catch (_) {}

    try {
      VolumeController.instance.showSystemUI = false;
      final volume = await VolumeController.instance.getVolume();
      if (mounted) {
        setState(() => _volumeLevel = volume.clamp(0.0, 1.0));
      }
    } catch (_) {}
  }

  void _showLevelFeedback() {
    _levelIndicatorTimer?.cancel();
    if (!_showLevelIndicator) {
      setState(() => _showLevelIndicator = true);
    }
    _levelIndicatorTimer = Timer(const Duration(milliseconds: 700), () {
      if (!mounted) return;
      setState(() => _showLevelIndicator = false);
    });
  }

  void _handleVerticalDragStart(DragStartDetails details, double width) {
    _isBrightnessGesture = details.localPosition.dx < (width / 2);
    _showLevelFeedback();
  }

  Future<void> _handleVerticalDragUpdate(
    DragUpdateDetails details,
    double height,
  ) async {
    final delta = -(details.primaryDelta ?? 0) / height * 1.8;
    if (_isBrightnessGesture) {
      final next = (_brightnessLevel + delta).clamp(0.0, 1.0);
      if ((next - _brightnessLevel).abs() < 0.001) return;
      setState(() => _brightnessLevel = next);
      try {
        await ScreenBrightness().setApplicationScreenBrightness(next);
      } catch (_) {}
    } else {
      final next = (_volumeLevel + delta).clamp(0.0, 1.0);
      if ((next - _volumeLevel).abs() < 0.001) return;
      setState(() => _volumeLevel = next);
      try {
        await VolumeController.instance.setVolume(next);
      } catch (_) {}
    }
    _showLevelFeedback();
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

  double _safeAspectRatio() {
    if (!_controller.value.isInitialized) return 16 / 9;
    final ratio = _controller.value.aspectRatio;
    if (!ratio.isFinite || ratio <= 0) return 16 / 9;
    return ratio;
  }

  @override
  Widget build(BuildContext context) {
    if (_errorMessage != null) {
      return _VideoError(message: _errorMessage!);
    }

    final isReady = _controller.value.isInitialized;

    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: ColoredBox(
        color: Colors.black,
        child: AspectRatio(
          aspectRatio: _safeAspectRatio(),
          child: LayoutBuilder(
            builder: (context, constraints) {
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  if (!isReady) return;
                  _toggleControls();
                },
                onDoubleTapDown: (details) {
                  if (!isReady) return;
                  _handleDoubleTapDown(details, constraints.maxWidth);
                },
                onDoubleTap: () {
                  if (!isReady) return;
                  _handleDoubleTapSeek();
                },
                onScaleStart: (details) {
                  if (!isReady) return;
                  _handleScaleStart(details);
                },
                onScaleUpdate: (details) {
                  if (!isReady) return;
                  _handleScaleUpdate(details);
                },
                onScaleEnd: (details) {
                  if (!isReady) return;
                  _handleScaleEnd(details);
                },
                onVerticalDragStart: (details) {
                  if (!isReady) return;
                  _handleVerticalDragStart(details, constraints.maxWidth);
                },
                onVerticalDragUpdate: (details) {
                  if (!isReady) return;
                  _handleVerticalDragUpdate(details, constraints.maxHeight);
                },
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    if (isReady)
                      Positioned.fill(
                        child: ClipRect(
                          child: Transform.scale(
                            scale: _zoomScale,
                            child: VideoPlayer(_controller),
                          ),
                        ),
                      )
                    else
                      const Center(child: CircularProgressIndicator()),

                    if (isReady && _showSeekIndicator)
                      _SeekIndicator(isBackward: _lastSeekWasBackward),

                    if (isReady && _showLevelIndicator)
                      _LevelIndicator(
                        isBrightness: _isBrightnessGesture,
                        value: _isBrightnessGesture
                            ? _brightnessLevel
                            : _volumeLevel,
                      ),

                    if (isReady &&
                        (_showControls || !_controller.value.isPlaying))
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
              );
            },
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
  bool _seekBackwardOnDoubleTap = false;
  bool _showSeekIndicator = false;
  bool _lastSeekWasBackward = false;
  Timer? _seekIndicatorTimer;
  bool _isBrightnessGesture = true;
  bool _showLevelIndicator = false;
  Timer? _levelIndicatorTimer;
  double _brightnessLevel = 0.5;
  double _volumeLevel = 0.5;
  double _zoomScale = 1.0;
  double _baseZoomScale = 1.0;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);

    widget.controller.addListener(_onControllerChanged);
    _loadMediaLevels();
    _startAutoHideIfPlaying();
  }

  void _onControllerChanged() {
    if (!mounted) return;
    setState(() {});
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    _seekIndicatorTimer?.cancel();
    _levelIndicatorTimer?.cancel();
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

  Future<void> _seekBy(Duration offset) async {
    if (!widget.controller.value.isInitialized) return;

    final position = widget.controller.value.position;
    final duration = widget.controller.value.duration;
    final nextMs = (position.inMilliseconds + offset.inMilliseconds).clamp(
      0,
      duration.inMilliseconds,
    );
    await widget.controller.seekTo(Duration(milliseconds: nextMs));
    _startAutoHideIfPlaying();
  }

  void _handleDoubleTapDown(TapDownDetails details, double width) {
    _seekBackwardOnDoubleTap = details.localPosition.dx < (width / 2);
  }

  Future<void> _handleDoubleTapSeek() async {
    _showSeekFeedback(_seekBackwardOnDoubleTap);
    await _seekBy(
      _seekBackwardOnDoubleTap
          ? const Duration(seconds: -10)
          : const Duration(seconds: 10),
    );
  }

  void _showSeekFeedback(bool isBackward) {
    _seekIndicatorTimer?.cancel();
    setState(() {
      _lastSeekWasBackward = isBackward;
      _showSeekIndicator = true;
    });
    _seekIndicatorTimer = Timer(const Duration(milliseconds: 700), () {
      if (!mounted) return;
      setState(() => _showSeekIndicator = false);
    });
  }

  void _handleScaleStart(ScaleStartDetails details) {
    _baseZoomScale = _zoomScale;
  }

  void _handleScaleUpdate(ScaleUpdateDetails details) {
    final nextScale = (_baseZoomScale * details.scale).clamp(1.0, 3.0);
    if ((nextScale - _zoomScale).abs() < 0.01) return;
    setState(() => _zoomScale = nextScale);
  }

  void _handleScaleEnd(ScaleEndDetails details) {
    if (_zoomScale < 1.02) {
      setState(() => _zoomScale = 1.0);
    }
  }

  Future<void> _loadMediaLevels() async {
    try {
      final brightness = await ScreenBrightness().application;
      if (mounted) {
        setState(() => _brightnessLevel = brightness.clamp(0.0, 1.0));
      }
    } catch (_) {}

    try {
      VolumeController.instance.showSystemUI = false;
      final volume = await VolumeController.instance.getVolume();
      if (mounted) {
        setState(() => _volumeLevel = volume.clamp(0.0, 1.0));
      }
    } catch (_) {}
  }

  void _showLevelFeedback() {
    _levelIndicatorTimer?.cancel();
    if (!_showLevelIndicator) {
      setState(() => _showLevelIndicator = true);
    }
    _levelIndicatorTimer = Timer(const Duration(milliseconds: 700), () {
      if (!mounted) return;
      setState(() => _showLevelIndicator = false);
    });
  }

  void _handleVerticalDragStart(DragStartDetails details, double width) {
    _isBrightnessGesture = details.localPosition.dx < (width / 2);
    _showLevelFeedback();
  }

  Future<void> _handleVerticalDragUpdate(
    DragUpdateDetails details,
    double height,
  ) async {
    final delta = -(details.primaryDelta ?? 0) / height * 1.8;
    if (_isBrightnessGesture) {
      final next = (_brightnessLevel + delta).clamp(0.0, 1.0);
      if ((next - _brightnessLevel).abs() < 0.001) return;
      setState(() => _brightnessLevel = next);
      try {
        await ScreenBrightness().setApplicationScreenBrightness(next);
      } catch (_) {}
    } else {
      final next = (_volumeLevel + delta).clamp(0.0, 1.0);
      if ((next - _volumeLevel).abs() < 0.001) return;
      setState(() => _volumeLevel = next);
      try {
        await VolumeController.instance.setVolume(next);
      } catch (_) {}
    }
    _showLevelFeedback();
  }

  double _safeAspectRatio() {
    if (!widget.controller.value.isInitialized) return 16 / 9;
    final ratio = widget.controller.value.aspectRatio;
    if (!ratio.isFinite || ratio <= 0) return 16 / 9;
    return ratio;
  }

  @override
  Widget build(BuildContext context) {
    final isReady = widget.controller.value.isInitialized;

    return Scaffold(
      backgroundColor: Colors.black,
      body: LayoutBuilder(
        builder: (context, constraints) {
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              if (!isReady) return;
              _toggleControls();
            },
            onDoubleTapDown: (details) {
              if (!isReady) return;
              _handleDoubleTapDown(details, constraints.maxWidth);
            },
            onDoubleTap: () {
              if (!isReady) return;
              _handleDoubleTapSeek();
            },
            onScaleStart: (details) {
              if (!isReady) return;
              _handleScaleStart(details);
            },
            onScaleUpdate: (details) {
              if (!isReady) return;
              _handleScaleUpdate(details);
            },
            onScaleEnd: (details) {
              if (!isReady) return;
              _handleScaleEnd(details);
            },
            onVerticalDragStart: (details) {
              if (!isReady) return;
              _handleVerticalDragStart(details, constraints.maxWidth);
            },
            onVerticalDragUpdate: (details) {
              if (!isReady) return;
              _handleVerticalDragUpdate(details, constraints.maxHeight);
            },
            child: SafeArea(
              child: Center(
                child: AspectRatio(
                  aspectRatio: _safeAspectRatio(),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      if (isReady)
                        Positioned.fill(
                          child: ClipRect(
                            child: Transform.scale(
                              scale: _zoomScale,
                              child: VideoPlayer(widget.controller),
                            ),
                          ),
                        )
                      else
                        const Center(child: CircularProgressIndicator()),

                      if (isReady && _showSeekIndicator)
                        _SeekIndicator(isBackward: _lastSeekWasBackward),

                      if (isReady && _showLevelIndicator)
                        _LevelIndicator(
                          isBrightness: _isBrightnessGesture,
                          value: _isBrightnessGesture
                              ? _brightnessLevel
                              : _volumeLevel,
                        ),

                      if (isReady &&
                          (_showControls || !widget.controller.value.isPlaying))
                        _PlayPauseButton(
                          isPlaying: widget.controller.value.isPlaying,
                          onPressed: _togglePlayPause,
                        ),

                      if (_showControls)
                        Positioned(
                          bottom: 8,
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
          );
        },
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

class _SeekIndicator extends StatelessWidget {
  const _SeekIndicator({required this.isBackward});

  final bool isBackward;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: isBackward ? Alignment.centerLeft : Alignment.centerRight,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 36),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Colors.black54,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Icon(
              isBackward ? Icons.replay_10_rounded : Icons.forward_10_rounded,
              color: Colors.white,
              size: 32,
            ),
          ),
        ),
      ),
    );
  }
}

class _LevelIndicator extends StatelessWidget {
  const _LevelIndicator({required this.isBrightness, required this.value});

  final bool isBrightness;
  final double value;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: isBrightness ? Alignment.centerLeft : Alignment.centerRight,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Colors.black54,
            borderRadius: BorderRadius.circular(14),
          ),
          child: SizedBox(
            width: 56,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isBrightness
                        ? Icons.brightness_6_rounded
                        : Icons.volume_up_rounded,
                    color: Colors.white,
                  ),
                  const SizedBox(height: 10),
                  RotatedBox(
                    quarterTurns: -1,
                    child: SizedBox(
                      width: 100,
                      child: LinearProgressIndicator(
                        value: value,
                        minHeight: 6,
                        borderRadius: BorderRadius.circular(99),
                        backgroundColor: Colors.white24,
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
