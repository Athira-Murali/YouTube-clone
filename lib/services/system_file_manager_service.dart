import 'package:open_filex/open_filex.dart';

import 'file_management_service.dart';

class SystemFileManagerService {
  SystemFileManagerService._();

  static final SystemFileManagerService instance = SystemFileManagerService._();

  final FileManagementService _fileService = FileManagementService.instance;

  Future<void> openDownloadsDirectory() async {
    final downloadsDir = await _fileService.downloadsDirectory();
    await _openPath(downloadsDir.path);
  }

  Future<void> openFile(String filePath) async {
    await _openPath(filePath);
  }

  Future<void> _openPath(String path) async {
    final result = await OpenFilex.open(path);
    if (result.type != ResultType.done) {
      throw FileManagerOpenException(
        result.message.isEmpty
            ? 'Unable to open system file manager'
            : result.message,
      );
    }
  }
}

class FileManagerOpenException implements Exception {
  const FileManagerOpenException(this.message);

  final String message;

  @override
  String toString() => message;
}
