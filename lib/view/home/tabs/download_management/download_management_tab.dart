import 'package:flutter/material.dart';
import 'package:background_downloader/background_downloader.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../bloc/download_status_cubit.dart';

class DownloadManagementTab extends StatefulWidget {
  const DownloadManagementTab({super.key});

  @override
  State<DownloadManagementTab> createState() => _DownloadManagementTabState();
}

class _DownloadManagementTabState extends State<DownloadManagementTab>
    with AutomaticKeepAliveClientMixin<DownloadManagementTab> {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return BlocBuilder<DownloadStatusCubit, DownloadStatusState>(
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
            const ListTile(
              leading: Icon(Icons.storage_rounded),
              title: Text('Storage used'),
              subtitle: Text('1.2 GB of 8 GB'),
            ),
            const ListTile(
              leading: Icon(Icons.speed_rounded),
              title: Text('Download quality'),
              subtitle: Text('720p'),
            ),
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
                              ? IconButton(
                                  icon: const Icon(Icons.close_rounded),
                                  onPressed: () =>
                                      cubit.cancelDownload(entry.taskId),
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
        return 'Paused';
    }
  }
}
