import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/models/outbox_operation.dart';
import 'remote_gateway.dart';

/// Gateway real contra Supabase mediante la función RPC idempotente
/// `apply_sync_operation` (ver supabase/migrations/0002_sync_rpc.sql).
///
/// Solo usa la URL y la clave pública (anon). El PIN nunca autentica aquí:
/// la autorización remota requiere la decisión pendiente documentada en
/// docs/supabase.md.
class SupabaseRpcGateway implements RemoteGateway {
  SupabaseRpcGateway({required String url, required String anonKey})
      : _client = SupabaseClient(url, anonKey);

  final SupabaseClient _client;

  @override
  Future<PushResult> push(OutboxOperation operation) async {
    try {
      final dynamic response = await _client.rpc(
        'apply_sync_operation',
        params: {
          'p_op_id': operation.id,
          'p_device_id': operation.deviceId,
          'p_entity': operation.entity,
          'p_entity_id': operation.entityId,
          'p_operation': operation.operation,
          'p_payload': operation.payload,
        },
      ).timeout(const Duration(seconds: 20));

      if (response is! Map) {
        return const PushResult.retryable(
          message: 'Respuesta inválida del servidor.',
        );
      }
      final map = Map<String, Object?>.from(response);
      final status = map['status'] as String?;
      final serverTime = map['server_time'] == null
          ? DateTime.now()
          : DateTime.parse(map['server_time']! as String);
      switch (status) {
        case 'applied':
        case 'duplicate':
          return PushResult.applied(serverTime: serverTime);
        case 'conflict':
          return PushResult.conflict(
            remote: map['remote'] is Map
                ? Map<String, Object?>.from(map['remote'] as Map)
                : null,
            message: (map['message'] as String?) ?? 'Conflicto de versión.',
            serverTime: serverTime,
          );
        default:
          return PushResult.retryable(
            message: (map['message'] as String?) ??
                'El servidor no confirmó la operación.',
          );
      }
    } on TimeoutException {
      return const PushResult.retryable(
        message: 'Tiempo de espera agotado.',
      );
    } catch (_) {
      // No registrar secretos ni detalles sensibles en logs.
      return const PushResult.retryable(
        message: 'Sin conexión o servidor no disponible.',
      );
    }
  }
}
