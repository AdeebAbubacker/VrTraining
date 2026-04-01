class Session {
  Session({
    required this.id,
    required this.moduleId,
    required this.launchedAt,
    required this.endedAt,
    required this.resultStatus,
    required this.synced,
  });

  final String id;
  final String moduleId;
  final DateTime launchedAt;
  final DateTime? endedAt;
  final String resultStatus;
  final int synced;

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'module_id': moduleId,
      'launched_at': launchedAt.toIso8601String(),
      'ended_at': endedAt?.toIso8601String(),
      'result_status': resultStatus,
      'synced': synced,
    };
  }

  static Session fromMap(Map<String, Object?> map) {
    return Session(
      id: map['id'] as String,
      moduleId: (map['module_id'] as String?) ?? '',
      launchedAt: DateTime.tryParse(map['launched_at'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      endedAt: map['ended_at'] == null
          ? null
          : DateTime.tryParse(map['ended_at'] as String? ?? ''),
      resultStatus: (map['result_status'] as String?) ?? 'pending',
      synced: (map['synced'] as int?) ?? 0,
    );
  }
}
