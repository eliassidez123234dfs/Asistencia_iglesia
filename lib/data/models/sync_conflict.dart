import 'dart:convert';

import '../../core/dates.dart';

/// Conflicto de sincronización: conserva la versión local y la remota (RF-09).
class SyncConflict {
  const SyncConflict({
    required this.id,
    required this.entity,
    required this.entityId,
    required this.local,
    required this.remote,
    required this.createdAt,
    this.message,
    this.resolved = false,
  });

  final String id;
  final String entity;
  final String entityId;
  final Map<String, Object?> local;
  final Map<String, Object?> remote;
  final String? message;
  final DateTime createdAt;
  final bool resolved;

  Map<String, Object?> toMap() => {
        'id': id,
        'entity': entity,
        'entity_id': entityId,
        'local_json': jsonEncode(local),
        'remote_json': jsonEncode(remote),
        'message': message,
        'created_at': isoDateTime(createdAt),
        'resolved': resolved ? 1 : 0,
      };

  factory SyncConflict.fromMap(Map<String, Object?> map) => SyncConflict(
        id: map['id']! as String,
        entity: map['entity']! as String,
        entityId: map['entity_id']! as String,
        local:
            jsonDecode(map['local_json']! as String) as Map<String, Object?>,
        remote:
            jsonDecode(map['remote_json']! as String) as Map<String, Object?>,
        message: map['message'] as String?,
        createdAt: parseIsoDateTime(map['created_at']! as String),
        resolved: (map['resolved'] as int? ?? 0) == 1,
      );
}
