import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'video_encryption_service.dart';

class ManagedFile {
  const ManagedFile({
    required this.name,
    required this.path,
    required this.sizeBytes,
    required this.modifiedAt,
    required this.isEncrypted,
  });

  final String name;
  final String path;
  final int sizeBytes;
  final DateTime modifiedAt;
  final bool isEncrypted;
}

class DownloadStorageSummary {
  const DownloadStorageSummary({
    required this.totalBytes,
    required this.encryptedBytes,
    required this.totalFiles,
    required this.encryptedFiles,
  });

  final int totalBytes;
  final int encryptedBytes;
  final int totalFiles;
  final int encryptedFiles;
}

class FileManagementService {
  FileManagementService._();

  static final FileManagementService instance = FileManagementService._();

  static const String _downloadsFolder = 'downloads';
  static const String encryptedExtension =
      VideoEncryptionService.encryptedExtension;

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
    final downloadsRootPath = await _canonicalPath(dir.path);

    for (final entity in entities) {
      if (entity is! File) continue;
      final entityPath = await _canonicalPath(entity.path);
      if (!_isWithinOrSame(downloadsRootPath, entityPath)) {
        continue;
      }
      final stat = await entity.stat();
      if (stat.type != FileSystemEntityType.file) continue;
      files.add(
        ManagedFile(
          name: p.basename(entity.path),
          path: entity.path,
          sizeBytes: stat.size,
          modifiedAt: stat.modified,
          isEncrypted: _isEncryptedFilePath(entity.path),
        ),
      );
    }

    files.sort((a, b) => b.modifiedAt.compareTo(a.modifiedAt));
    return files;
  }

  Future<List<ManagedFile>> listEncryptedDownloadedFiles() async {
    final files = await listDownloadedFiles();
    return files.where((file) => file.isEncrypted).toList(growable: false);
  }

  Future<int> totalDownloadedBytes() async {
    final files = await listDownloadedFiles();
    return files.fold<int>(0, (sum, file) => sum + file.sizeBytes);
  }

  Future<int> totalEncryptedDownloadedBytes() async {
    final files = await listEncryptedDownloadedFiles();
    return files.fold<int>(0, (sum, file) => sum + file.sizeBytes);
  }

  Future<DownloadStorageSummary> storageSummary() async {
    final files = await listDownloadedFiles();
    var totalBytes = 0;
    var encryptedBytes = 0;
    var encryptedFiles = 0;

    for (final file in files) {
      totalBytes += file.sizeBytes;
      if (file.isEncrypted) {
        encryptedFiles += 1;
        encryptedBytes += file.sizeBytes;
      }
    }

    return DownloadStorageSummary(
      totalBytes: totalBytes,
      encryptedBytes: encryptedBytes,
      totalFiles: files.length,
      encryptedFiles: encryptedFiles,
    );
  }

  Future<void> deleteFile(String filePath) async {
    final downloadsRootPath = await _canonicalDownloadsPath();
    final targetPath = await _canonicalPath(filePath);
    if (!_isWithinOrSame(downloadsRootPath, targetPath)) {
      throw const FileSystemException(
        'Refusing to delete file outside downloads directory',
      );
    }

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

  Future<void> deleteAllEncryptedDownloads() async {
    final files = await listEncryptedDownloadedFiles();
    for (final file in files) {
      await deleteFile(file.path);
    }
  }

  bool _isEncryptedFilePath(String filePath) {
    final fileName = p.basename(filePath).toLowerCase();
    return fileName.endsWith(encryptedExtension);
  }

  Future<String> _canonicalDownloadsPath() async {
    final dir = await downloadsDirectory();
    return _canonicalPath(dir.path);
  }

  Future<String> _canonicalPath(String path) async {
    final entity = FileSystemEntity.typeSync(path);
    if (entity == FileSystemEntityType.notFound) {
      return p.normalize(p.absolute(path));
    }
    try {
      return switch (entity) {
        FileSystemEntityType.file => await File(path).resolveSymbolicLinks(),
        FileSystemEntityType.directory => await Directory(
          path,
        ).resolveSymbolicLinks(),
        FileSystemEntityType.link => await Link(path).resolveSymbolicLinks(),
        _ => p.normalize(p.absolute(path)),
      };
    } catch (_) {
      return p.normalize(p.absolute(path));
    }
  }

  bool _isWithinOrSame(String basePath, String targetPath) {
    if (basePath == targetPath) return true;
    return p.isWithin(basePath, targetPath);
  }
}
