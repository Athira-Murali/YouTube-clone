import 'package:flutter_bloc/flutter_bloc.dart';
import 'dart:async';
import 'package:background_downloader/background_downloader.dart';

import '../services/background_download_service.dart';

enum VideoDownloadStatus { initial, downloading, downloaded, failure }

class VideoDownloadState {
  const VideoDownloadState({
    this.status = VideoDownloadStatus.initial,
    this.progress = 0,
    this.taskId,
    this.errorMessage,
  });

  final VideoDownloadStatus status;
  final double progress;
  final String? taskId;
  final String? errorMessage;

  VideoDownloadState copyWith({
    VideoDownloadStatus? status,
    double? progress,
    String? taskId,
    String? errorMessage,
    bool clearTaskId = false,
    bool clearError = false,
  }) {
    return VideoDownloadState(
      status: status ?? this.status,
      progress: progress ?? this.progress,
      taskId: clearTaskId ? null : (taskId ?? this.taskId),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class VideoDownloadCubit extends Cubit<VideoDownloadState> {
  VideoDownloadCubit({
    required this.videoUrl,
    required this.videoTitle,
    BackgroundDownloadService? downloadService,
  }) : _downloadService = downloadService ?? BackgroundDownloadService.instance,
       super(const VideoDownloadState()) {
    _init();
  }

  final String videoUrl;
  final String videoTitle;
  final BackgroundDownloadService _downloadService;
  StreamSubscription<List<DownloadEntry>>? _downloadsSub;

  Future<void> _init() async {
    await _downloadService.initialize();
    _syncFromEntries(_downloadService.currentDownloads);
    _downloadsSub = _downloadService.downloadsStream.listen(_syncFromEntries);
  }

  void _syncFromEntries(List<DownloadEntry> entries) {
    DownloadEntry? entry;
    for (final item in entries) {
      if (item.url == videoUrl) {
        entry = item;
        break;
      }
    }
    if (entry == null) {
      if (state.status != VideoDownloadStatus.initial ||
          state.progress != 0 ||
          state.taskId != null) {
        emit(
          state.copyWith(
            status: VideoDownloadStatus.initial,
            progress: 0,
            clearTaskId: true,
            clearError: true,
          ),
        );
      }
      return;
    }

    switch (entry.status) {
      case TaskStatus.complete:
        emit(
          state.copyWith(
            status: VideoDownloadStatus.downloaded,
            progress: 1,
            taskId: entry.taskId,
            clearError: true,
          ),
        );
      case TaskStatus.failed:
      case TaskStatus.notFound:
        emit(
          state.copyWith(
            status: VideoDownloadStatus.failure,
            progress: 0,
            taskId: entry.taskId,
            errorMessage: 'Download failed. Please try again.',
          ),
        );
      case TaskStatus.canceled:
        emit(
          state.copyWith(
            status: VideoDownloadStatus.initial,
            progress: 0,
            clearTaskId: true,
            clearError: true,
          ),
        );
      case TaskStatus.enqueued:
      case TaskStatus.running:
      case TaskStatus.waitingToRetry:
      case TaskStatus.paused:
        emit(
          state.copyWith(
            status: VideoDownloadStatus.downloading,
            progress: entry.progress,
            taskId: entry.taskId,
            clearError: true,
          ),
        );
    }
  }

  Future<void> startDownload({bool requiresWiFi = true}) async {
    if (state.status == VideoDownloadStatus.downloading) return;

    try {
      final taskId = await _downloadService.enqueueVideoDownload(
        url: videoUrl,
        title: videoTitle,
        requiresWiFi: requiresWiFi,
      );
      emit(
        state.copyWith(
          status: VideoDownloadStatus.downloading,
          progress: state.progress,
          taskId: taskId,
          clearError: true,
        ),
      );
    } catch (_) {
      if (isClosed) return;
      emit(
        state.copyWith(
          status: VideoDownloadStatus.failure,
          errorMessage: 'Download failed. Please try again.',
        ),
      );
    }
  }

  Future<void> reset() async {
    final taskId = state.taskId;
    if (taskId != null) {
      await _downloadService.removeDownload(taskId, deleteFile: true);
    } else {
      emit(const VideoDownloadState());
    }
  }

  @override
  Future<void> close() async {
    await _downloadsSub?.cancel();
    return super.close();
  }
}
