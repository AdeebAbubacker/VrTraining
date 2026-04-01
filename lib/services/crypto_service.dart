import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'package:crypto/crypto.dart' as crypto;
import 'package:pointycastle/export.dart';

class CryptoService {
  static const int pbkdf2Iterations = 100000;
  static const int saltLength = 16;
  static const int ivLength = 16;
  static const int keyLength = 32;

  Future<String> sha256File(String path) async {
    final input = File(path).openRead();
    final digest = await crypto.sha256.bind(input).first;
    return digest.toString();
  }

  Uint8List _randomBytes(int length) {
    final rng = Random.secure();
    final bytes = Uint8List(length);
    for (var i = 0; i < length; i++) {
      bytes[i] = rng.nextInt(256);
    }
    return bytes;
  }

  Uint8List _deriveKey(String passphrase, Uint8List salt) {
    final derivator = PBKDF2KeyDerivator(HMac(SHA256Digest(), 64));
    derivator.init(Pbkdf2Parameters(salt, pbkdf2Iterations, keyLength));
    return derivator.process(Uint8List.fromList(utf8.encode(passphrase)));
  }

  Future<EncryptionResult> encryptFile({
    required String inputPath,
    required String outputPath,
    required String passphrase,
  }) async {
    final salt = _randomBytes(saltLength);
    final iv = _randomBytes(ivLength);
    final key = _deriveKey(passphrase, salt);
    final cipher = CBCBlockCipher(AESEngine());
    cipher.init(true, ParametersWithIV(KeyParameter(key), iv));
    final padding = PKCS7Padding();

    final input = File(inputPath).openRead();
    final outputFile = File(outputPath);
    if (await outputFile.exists()) {
      await outputFile.delete();
    }
    IOSink? sink;
    try {
      sink = outputFile.openWrite();
      var buffer = Uint8List(0);
      await for (final chunk in input) {
        final merged = Uint8List(buffer.length + chunk.length);
        merged.setAll(0, buffer);
        merged.setAll(buffer.length, chunk);
        var offset = 0;
        while (merged.length - offset >= cipher.blockSize) {
          final out = Uint8List(cipher.blockSize);
          cipher.processBlock(merged, offset, out, 0);
          sink.add(out);
          offset += cipher.blockSize;
        }
        buffer = merged.sublist(offset);
      }
      final finalBlock = Uint8List(cipher.blockSize);
      if (buffer.isNotEmpty) {
        finalBlock.setAll(0, buffer);
      }
      padding.addPadding(finalBlock, buffer.length);
      final out = Uint8List(cipher.blockSize);
      cipher.processBlock(finalBlock, 0, out, 0);
      sink.add(out);
      await sink.flush();
      await sink.close();
    } catch (_) {
      await sink?.close();
      if (await outputFile.exists()) {
        await outputFile.delete();
      }
      rethrow;
    }

    final meta = EncryptionMeta(
      saltBase64: base64Encode(salt),
      ivBase64: base64Encode(iv),
    );
    return EncryptionResult(meta: meta);
  }

  Future<void> decryptFile({
    required String inputPath,
    required String outputPath,
    required String passphrase,
    required EncryptionMeta meta,
  }) async {
    final salt = base64Decode(meta.saltBase64);
    final iv = base64Decode(meta.ivBase64);
    final key = _deriveKey(passphrase, salt);
    final cipher = CBCBlockCipher(AESEngine());
    cipher.init(false, ParametersWithIV(KeyParameter(key), iv));
    final padding = PKCS7Padding();

    final input = File(inputPath).openRead();
    final outputFile = File(outputPath);
    if (await outputFile.exists()) {
      await outputFile.delete();
    }
    IOSink? sink;
    try {
      sink = outputFile.openWrite();
      var buffer = Uint8List(0);
      Uint8List? lastBlock;
      await for (final chunk in input) {
        final merged = Uint8List(buffer.length + chunk.length);
        merged.setAll(0, buffer);
        merged.setAll(buffer.length, chunk);
        var offset = 0;
        while (merged.length - offset >= cipher.blockSize) {
          final block = Uint8List(cipher.blockSize);
          block.setAll(0, merged.sublist(offset, offset + cipher.blockSize));
          if (lastBlock != null) {
            final out = Uint8List(cipher.blockSize);
            cipher.processBlock(lastBlock, 0, out, 0);
            sink.add(out);
          }
          lastBlock = block;
          offset += cipher.blockSize;
        }
        buffer = merged.sublist(offset);
      }
      if (buffer.isNotEmpty) {
        throw ArgumentError('Invalid encrypted data length.');
      }
      if (lastBlock == null) {
        throw ArgumentError('Encrypted data is empty.');
      }
      final finalOut = Uint8List(cipher.blockSize);
      cipher.processBlock(lastBlock, 0, finalOut, 0);
      final padCount = padding.padCount(finalOut);
      final finalLen = cipher.blockSize - padCount;
      if (finalLen > 0) {
        sink.add(finalOut.sublist(0, finalLen));
      }
      await sink.flush();
      await sink.close();
    } catch (_) {
      await sink?.close();
      if (await outputFile.exists()) {
        await outputFile.delete();
      }
      rethrow;
    }
  }

  Future<EncryptionMeta> readMeta(String metaPath) async {
    final contents = await File(metaPath).readAsString();
    return EncryptionMeta.fromJson(
      jsonDecode(contents) as Map<String, Object?>,
    );
  }

  Future<void> writeMeta(String metaPath, EncryptionMeta meta) async {
    final file = File(metaPath);
    await file.writeAsString(jsonEncode(meta.toJson()));
  }
}

class EncryptionMeta {
  EncryptionMeta({required this.saltBase64, required this.ivBase64});

  final String saltBase64;
  final String ivBase64;

  Map<String, Object?> toJson() {
    return {'salt': saltBase64, 'iv': ivBase64};
  }

  static EncryptionMeta fromJson(Map<String, Object?> json) {
    return EncryptionMeta(
      saltBase64: (json['salt'] as String?) ?? '',
      ivBase64: (json['iv'] as String?) ?? '',
    );
  }
}

class EncryptionResult {
  EncryptionResult({required this.meta});

  final EncryptionMeta meta;
}
