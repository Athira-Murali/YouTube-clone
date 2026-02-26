import 'package:flutter/material.dart';

import '../../../../services/file_management_service.dart';
import 'widgets/download_video_item_card.dart';

class DownloadVideosTab extends StatefulWidget {
  const DownloadVideosTab({super.key});

  @override
  State<DownloadVideosTab> createState() => _DownloadVideosTabState();
}

class _DownloadVideosTabState extends State<DownloadVideosTab>
    with AutomaticKeepAliveClientMixin<DownloadVideosTab> {
  final FileManagementService _fileService = FileManagementService.instance;
  bool _isLoading = true;
  List<ManagedFile> _files = const [];

  @override
  void initState() {
    super.initState();
    _refreshFiles();
  }

  Future<void> _refreshFiles() async {
    final files = await _fileService.listDownloadedFiles();
    if (!mounted) return;
    setState(() {
      _files = files;
      _isLoading = false;
    });
  }

  Future<void> _deleteFile(String filePath) async {
    await _fileService.deleteFile(filePath);
    await _refreshFiles();
  }

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_files.isEmpty) {
      return RefreshIndicator(
        onRefresh: _refreshFiles,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: const [
            SizedBox(height: 120),
            Center(child: Text('No downloaded videos in local storage')),
          ],
        ),
      );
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
          child: GridView.builder(
            key: const PageStorageKey('download-videos-grid'),
            padding: const EdgeInsets.all(12),
            itemCount: _files.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: crossAxisCount,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.05,
            ),
            itemBuilder: (context, index) {
              final file = _files[index];
              return DownloadVideoItemCard(
                file: file,
                onDelete: () => _deleteFile(file.path),
              );
            },
          ),
        );
      },
    );
  }
}
