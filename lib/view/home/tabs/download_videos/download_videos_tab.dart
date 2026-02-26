import 'dart:io';

import 'package:flutter/material.dart';

import '../../../../services/file_management_service.dart';
import '../../../../services/system_file_manager_service.dart';
import '../../../../services/video_encryption_service.dart';
import 'widgets/download_video_item_card.dart';
import 'widgets/local_download_video_player_screen.dart';

class DownloadVideosTab extends StatefulWidget {
  const DownloadVideosTab({super.key});

  @override
  State<DownloadVideosTab> createState() => _DownloadVideosTabState();
}

class _DownloadVideosTabState extends State<DownloadVideosTab>
    with AutomaticKeepAliveClientMixin<DownloadVideosTab> {
  final FileManagementService _fileService = FileManagementService.instance;
  final SystemFileManagerService _systemFileManagerService =
      SystemFileManagerService.instance;
  final VideoEncryptionService _encryptionService =
      VideoEncryptionService.instance;
  bool _isLoading = true;
  List<ManagedFile> _files = const [];
  DownloadStorageSummary _summary = const DownloadStorageSummary(
    totalBytes: 0,
    encryptedBytes: 0,
    totalFiles: 0,
    encryptedFiles: 0,
  );

  @override
  void initState() {
    super.initState();
    _refreshFiles();
  }

  Future<void> _refreshFiles() async {
    final files = await _fileService.listDownloadedFiles();
    final summary = await _fileService.storageSummary();
    if (!mounted) return;
    setState(() {
      _files = files;
      _summary = summary;
      _isLoading = false;
    });
  }

  Future<void> _deleteFile(String filePath) async {
    String? fileName;
    for (final file in _files) {
      if (file.path == filePath) {
        fileName = file.name;
        break;
      }
    }
    final confirmed = await _confirmClear(
      title: 'Delete downloaded video?',
      message: fileName == null
          ? 'This file will be removed from local storage.'
          : '"$fileName" will be removed from local storage.',
    );
    if (!confirmed) return;
    await _fileService.deleteFile(filePath);
    await _refreshFiles();
  }

  Future<void> _playVideo(ManagedFile file) async {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    PlayableVideoSource? source;
    try {
      source = await _encryptionService.preparePlayableSource(file.path);
      if (mounted) {
        Navigator.of(context, rootNavigator: true).pop();
      }
      if (!mounted) return;

      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => LocalDownloadVideoPlayerScreen(
            videoFile: source!.file,
            title: file.name,
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        Navigator.of(context, rootNavigator: true).pop();
        final message = e is FileSystemException
            ? e.message
            : 'Failed to open video';
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(message)));
      }
    } finally {
      if (source != null) {
        await _encryptionService.cleanupPlayableSource(source);
      }
    }
  }

  Future<void> _openFileExternally(String filePath) async {
    try {
      await _systemFileManagerService.openFile(filePath);
    } catch (e) {
      if (!mounted) return;
      final message = e is FileManagerOpenException
          ? e.message
          : 'Unable to open file';
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _openDownloadsFolder() async {
    try {
      await _systemFileManagerService.openDownloadsDirectory();
    } catch (e) {
      if (!mounted) return;
      final message = e is FileManagerOpenException
          ? e.message
          : 'Unable to open downloads folder';
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _clearAllFiles() async {
    final confirmed = await _confirmClear(
      title: 'Clear all downloads?',
      message: 'This will delete all downloaded files from local storage.',
    );
    if (!confirmed) return;
    await _fileService.deleteAllDownloads();
    await _refreshFiles();
  }

  Future<void> _clearEncryptedFiles() async {
    final confirmed = await _confirmClear(
      title: 'Clear encrypted files?',
      message: 'This will delete encrypted downloaded files only.',
    );
    if (!confirmed) return;
    await _fileService.deleteAllEncryptedDownloads();
    await _refreshFiles();
  }

  Future<bool> _confirmClear({
    required String title,
    required String message,
  }) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    return shouldDelete ?? false;
  }

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final crossAxisCount = width >= 1000
            ? 4
            : width >= 700
            ? 3
            : 2;

        return RefreshIndicator(
          onRefresh: _refreshFiles,
          child: CustomScrollView(
            key: const PageStorageKey('download-videos-grid'),
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Storage management',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '${_formatBytes(_summary.totalBytes)} used across ${_summary.totalFiles} files',
                          ),
                          const SizedBox(height: 6),
                          LinearProgressIndicator(
                            value: _totalStorageProgress(_summary.totalBytes),
                            color: _totalUsageColor(
                              context,
                              _summary.totalBytes,
                            ),
                            backgroundColor: Theme.of(
                              context,
                            ).colorScheme.surfaceContainerHighest,
                            minHeight: 8,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${_formatBytes(_summary.encryptedBytes)} encrypted across ${_summary.encryptedFiles} files',
                          ),
                          const SizedBox(height: 6),
                          LinearProgressIndicator(
                            value: _encryptedStorageProgress(
                              _summary.encryptedBytes,
                              _summary.totalBytes,
                            ),
                            color: _encryptedUsageColor(context),
                            backgroundColor: Theme.of(
                              context,
                            ).colorScheme.surfaceContainerHighest,
                            minHeight: 8,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: _summary.encryptedFiles == 0
                                      ? null
                                      : _clearEncryptedFiles,
                                  icon: const Icon(Icons.lock_open_rounded),
                                  label: const Text('Clear encrypted'),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: FilledButton.icon(
                                  onPressed: _summary.totalFiles == 0
                                      ? null
                                      : _clearAllFiles,
                                  icon: const Icon(Icons.delete_sweep_rounded),
                                  label: const Text('Clear all'),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: _openDownloadsFolder,
                              icon: const Icon(Icons.folder_open_rounded),
                              label: const Text('Open downloads folder'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (_files.isEmpty)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.all(20),
                      child: Text('No downloaded videos in local storage'),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                  sliver: SliverGrid(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: crossAxisCount,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 1.05,
                    ),
                    delegate: SliverChildBuilderDelegate((context, index) {
                      final file = _files[index];
                      return DownloadVideoItemCard(
                        file: file,
                        onOpenExternal: () => _openFileExternally(file.path),
                        onDelete: () => _deleteFile(file.path),
                        onTap: () => _playVideo(file),
                      );
                    }, childCount: _files.length),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    const units = ['KB', 'MB', 'GB', 'TB'];
    double value = bytes / 1024;
    var unitIndex = 0;
    while (value >= 1024 && unitIndex < units.length - 1) {
      value /= 1024;
      unitIndex++;
    }
    return '${value.toStringAsFixed(value >= 100 ? 0 : 1)} ${units[unitIndex]}';
  }

  double _totalStorageProgress(int totalBytes) {
    const referenceCap = 1024 * 1024 * 1024; // 1GB reference meter
    if (totalBytes <= 0) return 0;
    final progress = totalBytes / referenceCap;
    return progress.clamp(0, 1).toDouble();
  }

  double _encryptedStorageProgress(int encryptedBytes, int totalBytes) {
    if (encryptedBytes <= 0 || totalBytes <= 0) return 0;
    final progress = encryptedBytes / totalBytes;
    return progress.clamp(0, 1).toDouble();
  }

  Color _totalUsageColor(BuildContext context, int totalBytes) {
    const referenceCap = 1024 * 1024 * 1024;
    final ratio = totalBytes / referenceCap;
    final scheme = Theme.of(context).colorScheme;
    if (ratio >= 0.9) return scheme.error;
    if (ratio >= 0.7) return Colors.orange;
    return Colors.green;
  }

  Color _encryptedUsageColor(BuildContext context) {
    return Theme.of(context).colorScheme.primary;
  }
}
