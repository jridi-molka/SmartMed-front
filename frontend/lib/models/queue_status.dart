class QueueStatus {
  final int queueEntryId;
  final String status;
  final int position;
  final int patientsBefore;
  final int? estimatedWaitMinutes;
  final String? method;
  final DateTime updatedAt;

  const QueueStatus({
    required this.queueEntryId,
    required this.status,
    required this.position,
    required this.patientsBefore,
    required this.estimatedWaitMinutes,
    required this.method,
    required this.updatedAt,
  });

  factory QueueStatus.fromJson(Map<String, dynamic> json) => QueueStatus(
        queueEntryId: json['queue_entry_id'] as int,
        status: json['status'] as String,
        position: json['position'] as int,
        patientsBefore: json['patients_before'] as int,
        estimatedWaitMinutes: json['estimated_wait_minutes'] as int?,
        method: json['method'] as String?,
        updatedAt: DateTime.parse(json['updated_at'] as String),
      );
}

/// Texte de l'attente estimée, ou null s'il ne faut rien afficher.
String? waitText(QueueStatus s) {
  final m = s.estimatedWaitMinutes;
  if (s.status != 'waiting' || m == null) return null;
  return 'Attente estimée : environ $m min';
}