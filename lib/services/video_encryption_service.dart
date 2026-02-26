import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class VideoEncryptionService {
  VideoEncryptionService._();

  static final VideoEncryptionService instance = VideoEncryptionService._();

  static const String encryptedExtension = '.venc';
  static const String _keyStorageName = 'video_encryption_key_b64';
  static const String _magic = 'VIDENC1';
  static const int _maxPlaybackDecryptBytes = 512 * 1024 * 1024;
  static const FlutterSecureStorage _secureStorage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
    iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
  );

  final AesGcm _algorithm = AesGcm.with256bits();
  final Random _random = Random.secure();
  SecretKey? _cachedKey;

  Future<PlayableVideoSource> preparePlayableSource(String filePath) async {
    final inputFile = File(filePath);
    if (!await inputFile.exists()) {
      throw const FileSystemException('Video file not found');
    }

    final encrypted = await isEncrypted(filePath);
    if (!encrypted) {
      return PlayableVideoSource(file: inputFile, isTemporary: false);
    }

    final encryptedSize = await inputFile.length();
    if (encryptedSize > _maxPlaybackDecryptBytes) {
      throw const FileSystemException(
        'Encrypted video is too large to decrypt safely for playback',
      );
    }

    final bytes = await decryptFileBytes(filePath);
    if (bytes.isEmpty || !_looksLikeMp4(bytes)) {
      throw const FileSystemException('Unable to decrypt a valid MP4 video');
    }
    final tempDir = await getTemporaryDirectory();
    final tempName =
        'play_${DateTime.now().microsecondsSinceEpoch}_${_random.nextInt(1 << 32)}.mp4';
    final tempFile = File(p.join(tempDir.path, tempName));
    await tempFile.writeAsBytes(bytes, flush: true);
    return PlayableVideoSource(file: tempFile, isTemporary: true);
  }

  Future<void> cleanupPlayableSource(PlayableVideoSource source) async {
    if (!source.isTemporary) return;
    final file = source.file;
    if (await file.exists()) {
      await file.delete();
    }
  }

  Future<void> encryptFileInPlace(String filePath) async {
    final file = File(filePath);
    if (!await file.exists()) return;
    if (await isEncrypted(filePath)) return;

    final plainBytes = await file.readAsBytes();
    if (plainBytes.isEmpty) return;

    final nonce = _randomBytes(12);
    final key = await _loadOrCreateKey();
    final secretBox = await _algorithm.encrypt(
      plainBytes,
      secretKey: key,
      nonce: nonce,
    );

    final encryptedPayload = _buildPayload(
      nonce: secretBox.nonce,
      cipherText: secretBox.cipherText,
      macBytes: secretBox.mac.bytes,
    );
    await file.writeAsBytes(encryptedPayload, flush: true);
  }

  Future<bool> isEncrypted(String filePath) async {
    final file = File(filePath);
    if (!await file.exists()) return false;

    final raf = await file.open(mode: FileMode.read);
    try {
      if (await raf.length() < _magic.length) return false;
      final header = await raf.read(_magic.length);
      return ascii.decode(header, allowInvalid: true) == _magic;
    } finally {
      await raf.close();
    }
  }

  Future<Uint8List> decryptFileBytes(String filePath) async {
    final file = File(filePath);
    final bytes = await file.readAsBytes();
    if (bytes.isEmpty) return Uint8List(0);

    if (!_hasMagicPrefix(bytes)) {
      return Uint8List.fromList(bytes);
    }

    var index = _magic.length;
    final nonceLength = bytes[index];
    index += 1;
    final macLength = bytes[index];
    index += 1;

    final nonce = bytes.sublist(index, index + nonceLength);
    index += nonceLength;
    final macBytes = bytes.sublist(index, index + macLength);
    index += macLength;
    final cipherText = bytes.sublist(index);

    final key = await _loadOrCreateKey();
    final secretBox = SecretBox(cipherText, nonce: nonce, mac: Mac(macBytes));
    final plain = await _algorithm.decrypt(secretBox, secretKey: key);
    return Uint8List.fromList(plain);
  }

  Future<SecretKey> _loadOrCreateKey() async {
    if (_cachedKey != null) return _cachedKey!;

    final existing = await _secureStorage.read(key: _keyStorageName);
    if (existing != null && existing.isNotEmpty) {
      final keyBytes = base64Decode(existing);
      _cachedKey = SecretKey(keyBytes);
      return _cachedKey!;
    }

    final migrated = await _migrateLegacyKeyFromSharedPreferences();
    if (migrated != null) {
      _cachedKey = SecretKey(migrated);
      return _cachedKey!;
    }

    final keyBytes = _randomBytes(32);
    await _secureStorage.write(
      key: _keyStorageName,
      value: base64Encode(keyBytes),
    );
    _cachedKey = SecretKey(keyBytes);
    return _cachedKey!;
  }

  Future<Uint8List?> _migrateLegacyKeyFromSharedPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    final legacyValue = prefs.getString(_keyStorageName);
    if (legacyValue == null || legacyValue.isEmpty) return null;

    final keyBytes = base64Decode(legacyValue);
    await _secureStorage.write(key: _keyStorageName, value: legacyValue);
    await prefs.remove(_keyStorageName);
    return Uint8List.fromList(keyBytes);
  }

  Uint8List _randomBytes(int length) {
    final bytes = Uint8List(length);
    for (var i = 0; i < length; i++) {
      bytes[i] = _random.nextInt(256);
    }
    return bytes;
  }

  Uint8List _buildPayload({
    required List<int> nonce,
    required List<int> cipherText,
    required List<int> macBytes,
  }) {
    return Uint8List.fromList([
      ...ascii.encode(_magic),
      nonce.length,
      macBytes.length,
      ...nonce,
      ...macBytes,
      ...cipherText,
    ]);
  }

  bool _hasMagicPrefix(List<int> bytes) {
    if (bytes.length < _magic.length + 2) return false;
    for (var i = 0; i < _magic.length; i++) {
      if (bytes[i] != _magic.codeUnitAt(i)) return false;
    }
    return true;
  }

  bool _looksLikeMp4(Uint8List bytes) {
    if (bytes.length < 12) return false;
    return bytes[4] == 0x66 &&
        bytes[5] == 0x74 &&
        bytes[6] == 0x79 &&
        bytes[7] == 0x70;
  }
}

class PlayableVideoSource {
  const PlayableVideoSource({required this.file, required this.isTemporary});

  final File file;
  final bool isTemporary;
}
