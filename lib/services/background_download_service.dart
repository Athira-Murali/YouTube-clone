import 'dart:async';
import 'dart:io';

import 'package:background_downloader/background_downloader.dart';

import 'video_encryption_service.dart';

class DownloadEntry {
  const DownloadEntry({
    required this.taskId,
    required this.url,
    required this.title,
    required this.status,
    required this.progress,
    required this.createdAt,
  });

  final String taskId;
  final String url;
  final String title;
  final TaskStatus status;
  final double progress;
  final DateTime createdAt;

  bool get isActive =>
      status == TaskStatus.enqueued ||
      status == TaskStatus.running ||
      status == TaskStatus.waitingToRetry ||
      status == TaskStatus.paused;
}

class BackgroundDownloadService {
  BackgroundDownloadService._();

  static final BackgroundDownloadService instance =
      BackgroundDownloadService._();

  final FileDownloader _downloader = FileDownloader();
  final VideoEncryptionService _encryptionService =
      VideoEncryptionService.instance;
  final StreamController<List<DownloadEntry>> _entriesController =
      StreamController<List<DownloadEntry>>.broadcast();

  bool _initialized = false;
  List<DownloadEntry> _entries = const [];
  final Set<String> _encryptingTaskIds = <String>{};

  Stream<List<DownloadEntry>> get downloadsStream => _entriesController.stream;
  List<DownloadEntry> get currentDownloads => List.unmodifiable(_entries);

  Future<void> initialize() async {
    if (_initialized) return;

    _downloader.updates.listen((update) async {
      if (update is TaskStatusUpdate && update.status == TaskStatus.complete) {
        await _encryptCompletedDownload(update.task.taskId);
      }
      await _refreshEntries();
    });
    await _downloader.start(
      doTrackTasks: true,
      markDownloadedComplete: true,
      doRescheduleKilledTasks: true,
      autoCleanDatabase: true,
    );
    await _refreshEntries();
    _initialized = true;
  }

  Future<String> enqueueVideoDownload({
    required String url,
    required String title,
    bool requiresWiFi = true,
  }) async {
    await initialize();

    final existing = _latestEntryForUrl(url);
    if (existing != null &&
        (existing.isActive || existing.status == TaskStatus.complete)) {
      return existing.taskId;
    }

    final taskId = DateTime.now().microsecondsSinceEpoch.toString();
    final task = DownloadTask(
      taskId: taskId,
      url: url,
      filename:
          '${_safeFileName(title)}-$taskId${VideoEncryptionService.encryptedExtension}',
      directory: 'downloads',
      baseDirectory: BaseDirectory.applicationDocuments,
      updates: Updates.statusAndProgress,
      requiresWiFi: requiresWiFi,
      displayName: title,
      allowPause: true,
    );

    final queued = await _downloader.enqueue(task);
    if (!queued) {
      throw const FileSystemException('Failed to queue download');
    }
    await _refreshEntries();
    return taskId;
  }

  Future<void> cancelDownload(String taskId) async {
    await initialize();
    await _downloader.cancelTaskWithId(taskId);
    await _refreshEntries();
  }

  Future<void> pauseDownload(String taskId) async {
    await initialize();
    final task = await _downloadTaskForTaskId(taskId);
    if (task == null) {
      throw const FileSystemException('Download task not found');
    }

    final paused = await _downloader.pause(task);
    if (!paused) {
      throw const FileSystemException('Failed to pause download');
    }
    await _refreshEntries();
  }

  Future<void> resumeDownload(String taskId) async {
    await initialize();
    final task = await _downloadTaskForTaskId(taskId);
    if (task == null) {
      throw const FileSystemException('Download task not found');
    }

    final resumed = await _downloader.resume(task);
    if (!resumed) {
      throw const FileSystemException('Failed to resume download');
    }
    await _refreshEntries();
  }

  Future<void> removeDownload(String taskId, {bool deleteFile = false}) async {
    await initialize();
    final record = await _downloader.database.recordForId(taskId);
    if (record == null) return;

    if (!record.status.isFinalState) {
      await _downloader.cancelTaskWithId(taskId);
    }

    if (deleteFile) {
      try {
        final path = await record.task.filePath();
        final file = File(path);
        if (await file.exists()) {
          await file.delete();
        }
      } catch (_) {}
    }

    await _downloader.database.deleteRecordWithId(taskId);
    await _refreshEntries();
  }

  DownloadEntry? latestEntryForUrl(String url) => _latestEntryForUrl(url);

  Future<void> _refreshEntries() async {
    final records = await _downloader.database.allRecords();
    final downloadRecords =
        records.where((record) => record.task is DownloadTask).toList()..sort(
          (a, b) =>
              b.task.creationTime.millisecondsSinceEpoch -
              a.task.creationTime.millisecondsSinceEpoch,
        );

    for (final record in downloadRecords) {
      if (record.status != TaskStatus.complete) continue;
      unawaited(_encryptCompletedDownload(record.taskId));
    }

    _entries = downloadRecords
        .map(
          (record) => DownloadEntry(
            taskId: record.taskId,
            url: record.task.url,
            title: record.task.displayName.isEmpty
                ? record.task.filename
                : record.task.displayName,
            status: record.status,
            progress: record.status == TaskStatus.complete
                ? 1
                : record.progress.clamp(0, 1),
            createdAt: record.task.creationTime,
          ),
        )
        .toList(growable: false);

    if (_entriesController.hasListener) {
      _entriesController.add(currentDownloads);
    }
  }

  DownloadEntry? _latestEntryForUrl(String url) {
    for (final entry in _entries) {
      if (entry.url == url) return entry;
    }
    return null;
  }

  Future<DownloadTask?> _downloadTaskForTaskId(String taskId) async {
    final record = await _downloader.database.recordForId(taskId);
    if (record == null || record.task is! DownloadTask) return null;
    return record.task as DownloadTask;
  }

  Future<void> _encryptCompletedDownload(String taskId) async {
    if (_encryptingTaskIds.contains(taskId)) return;
    _encryptingTaskIds.add(taskId);
    try {
      final record = await _downloader.database.recordForId(taskId);
      if (record == null || record.status != TaskStatus.complete) {
        return;
      }

      final filePath = await record.task.filePath();
      if (!await File(filePath).exists()) return;
      if (await _encryptionService.isEncrypted(filePath)) return;
      await _encryptionService.encryptFileInPlace(filePath);
    } catch (_) {
      // Keep the download marked complete even if encryption fails.
    } finally {
      _encryptingTaskIds.remove(taskId);
    }
  }

  String _safeFileName(String input) {
    final cleaned = input
        .replaceAll(RegExp(r'[\\/:*?"<>|]'), '_')
        .replaceAll(RegExp(r'\s+'), '_')
        .trim();
    return cleaned.isEmpty ? 'video' : cleaned;
  }
}
