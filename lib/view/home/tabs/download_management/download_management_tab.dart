import 'package:flutter/material.dart';
import 'package:background_downloader/background_downloader.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../bloc/download_status_cubit.dart';
import '../../../../services/file_management_service.dart';

class DownloadManagementTab extends StatefulWidget {
  const DownloadManagementTab({super.key});

  @override
  State<DownloadManagementTab> createState() => _DownloadManagementTabState();
}

class _DownloadManagementTabState extends State<DownloadManagementTab>
    with AutomaticKeepAliveClientMixin<DownloadManagementTab> {
  final FileManagementService _fileService = FileManagementService.instance;
  bool _isFilesLoading = true;
  int _totalDownloadedBytes = 0;
  int _encryptedDownloadedBytes = 0;
  int _encryptedFileCount = 0;
  int _totalFileCount = 0;
  List<ManagedFile> _files = const [];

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
      _totalDownloadedBytes = summary.totalBytes;
      _encryptedDownloadedBytes = summary.encryptedBytes;
      _encryptedFileCount = summary.encryptedFiles;
      _totalFileCount = summary.totalFiles;
      _isFilesLoading = false;
    });
  }

  Future<void> _deleteFile(String path) async {
    await _fileService.deleteFile(path);
    await _refreshFiles();
  }

  Future<void> _deleteAllFiles() async {
    await _fileService.deleteAllDownloads();
    await _refreshFiles();
  }

  Future<void> _deleteEncryptedFiles() async {
    await _fileService.deleteAllEncryptedDownloads();
    await _refreshFiles();
  }

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return BlocConsumer<DownloadStatusCubit, DownloadStatusState>(
      listener: (context, state) {
        _refreshFiles();
      },
      builder: (context, state) {
        final cubit = context.read<DownloadStatusCubit>();
        return ListView(
          key: const PageStorageKey('download-management-list'),
          padding: const EdgeInsets.all(16),
          children: [
            SwitchListTile(
              value: state.wifiOnly,
              onChanged: cubit.setWifiOnly,
              title: const Text('Wi-Fi only downloads'),
            ),
            SwitchListTile(
              value: state.smartDownloads,
              onChanged: cubit.setSmartDownloads,
              title: const Text('Smart downloads'),
            ),
            const SizedBox(height: 8),
            ListTile(
              leading: const Icon(Icons.storage_rounded),
              title: const Text('Storage used'),
              subtitle: Text(
                _isFilesLoading
                    ? 'Calculating...'
                    : '${_formatBytes(_totalDownloadedBytes)} in downloads',
              ),
            ),
            ListTile(
              leading: const Icon(Icons.lock_rounded),
              title: const Text('Encrypted local storage'),
              subtitle: Text(
                _isFilesLoading
                    ? 'Calculating...'
                    : '${_formatBytes(_encryptedDownloadedBytes)} across $_encryptedFileCount of $_totalFileCount files',
              ),
              trailing: TextButton(
                onPressed: _isFilesLoading || _encryptedFileCount == 0
                    ? null
                    : _deleteEncryptedFiles,
                child: const Text('Clear encrypted'),
              ),
            ),
            const ListTile(
              leading: Icon(Icons.speed_rounded),
              title: Text('Download quality'),
              subtitle: Text('720p'),
            ),
            const SizedBox(height: 12),
            // Row(
            //   children: [
            //     Expanded(
            //       child: Text(
            //         'Downloaded files',
            //         style: Theme.of(context).textTheme.titleMedium,
            //       ),
            //     ),
            //     TextButton.icon(
            //       onPressed: _isFilesLoading || _files.isEmpty
            //           ? null
            //           : _deleteAllFiles,
            //       icon: const Icon(Icons.delete_sweep_rounded),
            //       label: const Text('Clear all'),
            //     ),
            //   ],
            // ),
            // if (_isFilesLoading)
            //   const Padding(
            //     padding: EdgeInsets.symmetric(vertical: 8),
            //     child: LinearProgressIndicator(),
            //   )
            // else if (_files.isEmpty)
            //   const ListTile(
            //     leading: Icon(Icons.folder_off_rounded),
            //     title: Text('No local files'),
            //     subtitle: Text('Completed downloads will appear here'),
            //   )
            // else
            //   LayoutBuilder(
            //     builder: (context, constraints) {
            //       final width = constraints.maxWidth;
            //       final crossAxisCount = width >= 900
            //           ? 4
            //           : width >= 650
            //           ? 3
            //           : 2;
            //       return GridView.builder(
            //         shrinkWrap: true,
            //         physics: const NeverScrollableScrollPhysics(),
            //         itemCount: _files.length,
            //         gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            //           crossAxisCount: crossAxisCount,
            //           mainAxisSpacing: 8,
            //           crossAxisSpacing: 8,
            //           childAspectRatio: 1.2,
            //         ),
            //         itemBuilder: (context, index) {
            //           final file = _files[index];
            //           return Card(
            //             clipBehavior: Clip.antiAlias,
            //             child: Padding(
            //               padding: const EdgeInsets.all(10),
            //               child: Column(
            //                 crossAxisAlignment: CrossAxisAlignment.start,
            //                 children: [
            //                   Row(
            //                     children: [
            //                       Icon(
            //                         file.isEncrypted
            //                             ? Icons.lock_rounded
            //                             : Icons.movie_rounded,
            //                       ),
            //                       const Spacer(),
            //                       IconButton(
            //                         onPressed: () => _deleteFile(file.path),
            //                         icon: const Icon(
            //                           Icons.delete_outline_rounded,
            //                         ),
            //                         visualDensity: VisualDensity.compact,
            //                       ),
            //                     ],
            //                   ),
            //                   const SizedBox(height: 8),
            //                   Text(
            //                     file.name,
            //                     maxLines: 2,
            //                     overflow: TextOverflow.ellipsis,
            //                     style: Theme.of(context).textTheme.bodyMedium,
            //                   ),
            //                   const Spacer(),
            //                   Text(
            //                     _formatBytes(file.sizeBytes),
            //                     style: Theme.of(context).textTheme.bodySmall,
            //                   ),
            //                   const SizedBox(height: 2),
            //                   Text(
            //                     file.isEncrypted ? 'Encrypted' : 'Unencrypted',
            //                     style: Theme.of(context).textTheme.bodySmall,
            //                   ),
            //                 ],
            //               ),
            //             ),
            //           );
            //         },
            //       );
            //     },
            //   ),
            const SizedBox(height: 12),
            Text(
              'Background downloads',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            if (state.isLoading)
              const Padding(
                padding: EdgeInsets.all(12),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (state.downloads.isEmpty)
              const ListTile(
                leading: Icon(Icons.download_for_offline_outlined),
                title: Text('No downloads yet'),
                subtitle: Text('Start a video download to track it here'),
              )
            else
              Column(
                children: state.downloads
                    .map(
                      (entry) => Card(
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          leading: Icon(_iconForStatus(entry.status)),
                          title: Text(
                            entry.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const SizedBox(height: 4),
                              Text(
                                _labelForStatus(entry.status, entry.progress),
                              ),
                              if (entry.isActive) ...[
                                const SizedBox(height: 8),
                                LinearProgressIndicator(value: entry.progress),
                              ],
                            ],
                          ),
                          trailing: entry.isActive
                              ? Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: Icon(
                                        entry.status == TaskStatus.paused
                                            ? Icons.play_arrow_rounded
                                            : Icons.pause_rounded,
                                      ),
                                      onPressed: () =>
                                          entry.status == TaskStatus.paused
                                          ? cubit.resumeDownload(entry.taskId)
                                          : cubit.pauseDownload(entry.taskId),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.close_rounded),
                                      onPressed: () =>
                                          cubit.cancelDownload(entry.taskId),
                                    ),
                                  ],
                                )
                              : IconButton(
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                  ),
                                  onPressed: () =>
                                      cubit.removeDownload(entry.taskId),
                                ),
                        ),
                      ),
                    )
                    .toList(growable: false),
              ),
            if (state.errorMessage != null) ...[
              const SizedBox(height: 12),
              Text(
                state.errorMessage!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
          ],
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

  IconData _iconForStatus(TaskStatus status) {
    switch (status) {
      case TaskStatus.complete:
        return Icons.check_circle_rounded;
      case TaskStatus.failed:
      case TaskStatus.notFound:
        return Icons.error_rounded;
      case TaskStatus.canceled:
        return Icons.cancel_rounded;
      case TaskStatus.enqueued:
      case TaskStatus.running:
      case TaskStatus.waitingToRetry:
      case TaskStatus.paused:
        return Icons.downloading_rounded;
    }
  }

  String _labelForStatus(TaskStatus status, double progress) {
    switch (status) {
      case TaskStatus.complete:
        return 'Completed';
      case TaskStatus.failed:
        return 'Failed';
      case TaskStatus.notFound:
        return 'File not found';
      case TaskStatus.canceled:
        return 'Canceled';
      case TaskStatus.enqueued:
        return 'Queued';
      case TaskStatus.running:
        return 'Downloading ${(progress * 100).toInt()}%';
      case TaskStatus.waitingToRetry:
        return 'Waiting to retry';
      case TaskStatus.paused:
        return 'Paused - tap play to resume';
    }
  }
}
