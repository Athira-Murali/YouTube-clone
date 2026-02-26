import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class ManagedFile {
  const ManagedFile({
    required this.name,
    required this.path,
    required this.sizeBytes,
    required this.modifiedAt,
  });

  final String name;
  final String path;
  final int sizeBytes;
  final DateTime modifiedAt;
}

class FileManagementService {
  FileManagementService._();

  static final FileManagementService instance = FileManagementService._();

  static const String _downloadsFolder = 'downloads';

  Future<Directory> downloadsDirectory() async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docs.path, _downloadsFolder));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<List<ManagedFile>> listDownloadedFiles() async {
    final dir = await downloadsDirectory();
    final entities = await dir.list().toList();
    final files = <ManagedFile>[];

    for (final entity in entities) {
      if (entity is! File) continue;
      final stat = await entity.stat();
      files.add(
        ManagedFile(
          name: p.basename(entity.path),
          path: entity.path,
          sizeBytes: stat.size,
          modifiedAt: stat.modified,
        ),
      );
    }

    files.sort((a, b) => b.modifiedAt.compareTo(a.modifiedAt));
    return files;
  }

  Future<int> totalDownloadedBytes() async {
    final files = await listDownloadedFiles();
    return files.fold<int>(0, (sum, file) => sum + file.sizeBytes);
  }

  Future<void> deleteFile(String filePath) async {
    final file = File(filePath);
    if (await file.exists()) {
      await file.delete();
    }
  }

  Future<void> deleteAllDownloads() async {
    final dir = await downloadsDirectory();
    if (await dir.exists()) {
      await dir.delete(recursive: true);
    }
    await dir.create(recursive: true);
  }
}
