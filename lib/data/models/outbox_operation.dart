import 'dart:convert';

import '../../core/dates.dart';

enum OutboxStatus {
  pending('pending'),
  sent('sent'),
  failed('failed'),
  conflict('conflict');

  const OutboxStatus(this.code);
  final String code;

  static OutboxStatus fromCode(String? code) => OutboxStatus.values.firstWhere(
        (s) => s.code == code,
        orElse: () => OutboxStatus.pending,
      );
}

/// Operación local pendiente de enviar a Supabase (RF-09).
class OutboxOperation {
  const OutboxOperation({
    required this.id,
    required this.deviceId,
    required this.entity,
    required this.entityId,
    required this.operation,
    required this.payload,
    required this.status,
    required this.attempts,
    required this.createdAt,
    this.lastError,
  });

  final String id;
  final String deviceId;
  final String entity;
  final String entityId;
  final String operation;
  final Map<String, Object?> payload;
  final OutboxStatus status;
  final int attempts;
  final String? lastError;
  final DateTime createdAt;

  OutboxOperation copyWith({
    OutboxStatus? status,
    int? attempts,
    String? lastError,
  }) {
    return OutboxOperation(
      id: id,
      deviceId: deviceId,
      entity: entity,
      entityId: entityId,
      operation: operation,
      payload: payload,
      status: status ?? this.status,
      attempts: attempts ?? this.attempts,
      lastError: lastError ?? this.lastError,
      createdAt: createdAt,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'device_id': deviceId,
        'entity': entity,
        'entity_id': entityId,
        'operation': operation,
        'payload_json': jsonEncode(payload),
        'status': status.code,
        'attempts': attempts,
        'last_error': lastError,
        'created_at': isoDateTime(createdAt),
      };

  factory OutboxOperation.fromMap(Map<String, Object?> map) => OutboxOperation(
        id: map['id']! as String,
        deviceId: map['device_id']! as String,
        entity: map['entity']! as String,
        entityId: map['entity_id']! as String,
        operation: map['operation']! as String,
        payload:
            jsonDecode(map['payload_json']! as String) as Map<String, Object?>,
        status: OutboxStatus.fromCode(map['status'] as String?),
        attempts: map['attempts'] as int? ?? 0,
        lastError: map['last_error'] as String?,
        createdAt: parseIsoDateTime(map['created_at']! as String),
      );
}
