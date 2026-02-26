import 'package:flutter/material.dart';

import '../../../../../services/file_management_service.dart';

class DownloadVideoItemCard extends StatelessWidget {
  const DownloadVideoItemCard({
    super.key,
    required this.file,
    required this.onDelete,
    this.onOpenExternal,
    this.onTap,
  });

  final ManagedFile file;
  final VoidCallback onDelete;
  final VoidCallback? onOpenExternal;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    file.isEncrypted ? Icons.lock_rounded : Icons.movie_rounded,
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: onOpenExternal,
                    icon: const Icon(Icons.open_in_new_rounded),
                    visualDensity: VisualDensity.compact,
                  ),
                  IconButton(
                    onPressed: onDelete,
                    icon: const Icon(Icons.delete_outline_rounded),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                file.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const Spacer(),
              Text(
                _formatBytes(file.sizeBytes),
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 2),
              _DownloadFileTypeChip(isEncrypted: file.isEncrypted),
            ],
          ),
        ),
      ),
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
}

class _DownloadFileTypeChip extends StatelessWidget {
  const _DownloadFileTypeChip({required this.isEncrypted});

  final bool isEncrypted;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        color: isEncrypted
            ? scheme.primaryContainer
            : scheme.secondaryContainer,
      ),
      child: Text(
        isEncrypted ? 'Encrypted local video' : 'Local video',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.labelSmall,
      ),
    );
  }
}
