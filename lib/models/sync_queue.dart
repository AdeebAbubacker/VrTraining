class SyncQueueEntry {
  SyncQueueEntry({
    required this.id,
    required this.sessionId,
    required this.payload,
    required this.syncStatus,
    required this.retryCount,
  });

  final String id;
  final String sessionId;
  final String payload;
  final String syncStatus;
  final int retryCount;

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'session_id': sessionId,
      'payload': payload,
      'sync_status': syncStatus,
      'retry_count': retryCount,
    };
  }

  static SyncQueueEntry fromMap(Map<String, Object?> map) {
    return SyncQueueEntry(
      id: map['id'] as String,
      sessionId: (map['session_id'] as String?) ?? '',
      payload: (map['payload'] as String?) ?? '{}',
      syncStatus: (map['sync_status'] as String?) ?? 'pending',
      retryCount: (map['retry_count'] as int?) ?? 0,
    );
  }
}
