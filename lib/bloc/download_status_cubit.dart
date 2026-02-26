import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../services/background_download_service.dart';

class DownloadStatusState {
  const DownloadStatusState({
    this.isLoading = true,
    this.downloads = const <DownloadEntry>[],
    this.wifiOnly = true,
    this.smartDownloads = false,
    this.errorMessage,
  });

  final bool isLoading;
  final List<DownloadEntry> downloads;
  final bool wifiOnly;
  final bool smartDownloads;
  final String? errorMessage;

  DownloadStatusState copyWith({
    bool? isLoading,
    List<DownloadEntry>? downloads,
    bool? wifiOnly,
    bool? smartDownloads,
    String? errorMessage,
    bool clearError = false,
  }) {
    return DownloadStatusState(
      isLoading: isLoading ?? this.isLoading,
      downloads: downloads ?? this.downloads,
      wifiOnly: wifiOnly ?? this.wifiOnly,
      smartDownloads: smartDownloads ?? this.smartDownloads,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class DownloadStatusCubit extends Cubit<DownloadStatusState> {
  DownloadStatusCubit({BackgroundDownloadService? service})
    : _service = service ?? BackgroundDownloadService.instance,
      super(const DownloadStatusState());

  final BackgroundDownloadService _service;
  StreamSubscription<List<DownloadEntry>>? _sub;

  Future<void> initialize() async {
    try {
      await _service.initialize();
      emit(
        state.copyWith(
          isLoading: false,
          downloads: _service.currentDownloads,
          clearError: true,
        ),
      );
      _sub ??= _service.downloadsStream.listen(
        (items) => emit(
          state.copyWith(isLoading: false, downloads: items, clearError: true),
        ),
      );
    } catch (_) {
      emit(
        state.copyWith(
          isLoading: false,
          errorMessage: 'Failed to initialize downloads',
        ),
      );
    }
  }

  DownloadEntry? entryForUrl(String url) {
    for (final item in state.downloads) {
      if (item.url == url) return item;
    }
    return null;
  }

  Future<void> startDownload({
    required String url,
    required String title,
  }) async {
    try {
      await _service.enqueueVideoDownload(
        url: url,
        title: title,
        requiresWiFi: state.wifiOnly,
      );
    } catch (_) {
      emit(state.copyWith(errorMessage: 'Failed to start download'));
    }
  }

  Future<void> cancelDownload(String taskId) async {
    try {
      await _service.cancelDownload(taskId);
    } catch (_) {
      emit(state.copyWith(errorMessage: 'Failed to cancel download'));
    }
  }

  Future<void> removeDownload(String taskId) async {
    try {
      await _service.removeDownload(taskId, deleteFile: true);
    } catch (_) {
      emit(state.copyWith(errorMessage: 'Failed to remove download'));
    }
  }

  void setWifiOnly(bool value) {
    emit(state.copyWith(wifiOnly: value));
  }

  void setSmartDownloads(bool value) {
    emit(state.copyWith(smartDownloads: value));
  }

  @override
  Future<void> close() async {
    await _sub?.cancel();
    return super.close();
  }
}
