class Module {
  Module({
    required this.id,
    required this.title,
    required this.version,
    required this.fileSizeBytes,
    required this.sha256Hash,
    required this.encryptedPath,
    required this.downloadedAt,
    required this.status,
  });

  final String id;
  final String title;
  final String version;
  final int fileSizeBytes;
  final String sha256Hash;
  final String encryptedPath;
  final DateTime downloadedAt;
  final String status;

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'title': title,
      'version': version,
      'file_size_bytes': fileSizeBytes,
      'sha256_hash': sha256Hash,
      'encrypted_path': encryptedPath,
      'downloaded_at': downloadedAt.toIso8601String(),
      'status': status,
    };
  }

  static Module fromMap(Map<String, Object?> map) {
    return Module(
      id: map['id'] as String,
      title: (map['title'] as String?) ?? '',
      version: (map['version'] as String?) ?? '',
      fileSizeBytes: (map['file_size_bytes'] as int?) ?? 0,
      sha256Hash: (map['sha256_hash'] as String?) ?? '',
      encryptedPath: (map['encrypted_path'] as String?) ?? '',
      downloadedAt: DateTime.tryParse(map['downloaded_at'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      status: (map['status'] as String?) ?? 'error',
    );
  }
}
