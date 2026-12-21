import 'dart:convert';

import '../../core/dates.dart';

/// Acción administrativa auditada (RF-08).
class AuditEvent {
  const AuditEvent({
    required this.id,
    required this.actor,
    required this.entity,
    required this.action,
    required this.createdAt,
    this.entityId,
    this.before,
    this.after,
  });

  final String id;
  final String actor;
  final String entity;
  final String? entityId;
  final String action;
  final Map<String, Object?>? before;
  final Map<String, Object?>? after;
  final DateTime createdAt;

  Map<String, Object?> toMap() => {
        'id': id,
        'actor': actor,
        'entity': entity,
        'entity_id': entityId,
        'action': action,
        'before_json': before == null ? null : jsonEncode(before),
        'after_json': after == null ? null : jsonEncode(after),
        'created_at': isoDateTime(createdAt),
      };

  factory AuditEvent.fromMap(Map<String, Object?> map) => AuditEvent(
        id: map['id']! as String,
        actor: map['actor']! as String,
        entity: map['entity']! as String,
        entityId: map['entity_id'] as String?,
        action: map['action']! as String,
        before: map['before_json'] == null
            ? null
            : (jsonDecode(map['before_json']! as String)
                as Map<String, Object?>),
        after: map['after_json'] == null
            ? null
            : (jsonDecode(map['after_json']! as String)
                as Map<String, Object?>),
        createdAt: parseIsoDateTime(map['created_at']! as String),
      );
}
