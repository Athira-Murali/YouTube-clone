import 'dart:async';

import 'package:background_downloader/background_downloader.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../services/background_download_service.dart';
import '../services/local_notification_service.dart';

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
  DownloadStatusCubit({
    BackgroundDownloadService? service,
    LocalNotificationService? notificationService,
  }) : _service = service ?? BackgroundDownloadService.instance,
       _notificationService =
           notificationService ?? LocalNotificationService.instance,
       super(const DownloadStatusState());

  final BackgroundDownloadService _service;
  final LocalNotificationService _notificationService;
  StreamSubscription<List<DownloadEntry>>? _sub;
  final Map<String, TaskStatus> _lastStatusByTaskId = <String, TaskStatus>{};

  Future<void> initialize() async {
    try {
      await _service.initialize();
      await _notificationService.initialize();
      _lastStatusByTaskId
        ..clear()
        ..addEntries(
          _service.currentDownloads.map(
            (entry) => MapEntry(entry.taskId, entry.status),
          ),
        );
      emit(
        state.copyWith(
          isLoading: false,
          downloads: _service.currentDownloads,
          clearError: true,
        ),
      );
      _sub ??= _service.downloadsStream.listen((items) {
        _notifyCompletionTransitions(items);
        emit(
          state.copyWith(isLoading: false, downloads: items, clearError: true),
        );
      });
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

  Future<void> pauseDownload(String taskId) async {
    try {
      await _service.pauseDownload(taskId);
    } catch (_) {
      emit(state.copyWith(errorMessage: 'Failed to pause download'));
    }
  }

  Future<void> resumeDownload(String taskId) async {
    try {
      await _service.resumeDownload(taskId);
    } catch (_) {
      emit(state.copyWith(errorMessage: 'Failed to resume download'));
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

  void _notifyCompletionTransitions(List<DownloadEntry> items) {
    final nextMap = <String, TaskStatus>{
      for (final entry in items) entry.taskId: entry.status,
    };
    for (final entry in items) {
      final previousStatus = _lastStatusByTaskId[entry.taskId];
      final becameComplete =
          entry.status == TaskStatus.complete &&
          previousStatus != TaskStatus.complete;
      if (!becameComplete) continue;

      unawaited(
        _notificationService.showDownloadCompleted(
          title: 'Download completed',
          body: entry.title,
        ),
      );
    }
    _lastStatusByTaskId
      ..clear()
      ..addAll(nextMap);
  }

  @override
  Future<void> close() async {
    await _sub?.cancel();
    return super.close();
  }
}
