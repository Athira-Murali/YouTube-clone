import 'package:flutter_bloc/flutter_bloc.dart';

enum VideoDownloadStatus { initial, downloading, downloaded, failure }

class VideoDownloadState {
  const VideoDownloadState({
    this.status = VideoDownloadStatus.initial,
    this.progress = 0,
    this.errorMessage,
  });

  final VideoDownloadStatus status;
  final double progress;
  final String? errorMessage;

  VideoDownloadState copyWith({
    VideoDownloadStatus? status,
    double? progress,
    String? errorMessage,
    bool clearError = false,
  }) {
    return VideoDownloadState(
      status: status ?? this.status,
      progress: progress ?? this.progress,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class VideoDownloadCubit extends Cubit<VideoDownloadState> {
  VideoDownloadCubit() : super(const VideoDownloadState());

  Future<void> startDownload() async {
    if (state.status == VideoDownloadStatus.downloading ||
        state.status == VideoDownloadStatus.downloaded) {
      return;
    }

    emit(
      state.copyWith(
        status: VideoDownloadStatus.downloading,
        progress: 0,
        clearError: true,
      ),
    );

    try {
      for (var step = 1; step <= 10; step++) {
        await Future<void>.delayed(const Duration(milliseconds: 300));
        if (isClosed) return;
        emit(
          state.copyWith(
            status: VideoDownloadStatus.downloading,
            progress: step / 10,
          ),
        );
      }
      emit(
        state.copyWith(
          status: VideoDownloadStatus.downloaded,
          progress: 1,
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

  void reset() {
    emit(const VideoDownloadState());
  }
}

