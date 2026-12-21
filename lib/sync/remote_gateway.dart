import '../data/models/outbox_operation.dart';

/// Resultado del intento de aplicar una operación en el servidor.
class PushResult {
  const PushResult.applied({required this.serverTime})
      : status = PushStatus.applied,
        remote = null,
        message = null;

  const PushResult.duplicate({required this.serverTime})
      : status = PushStatus.applied,
        remote = null,
        message = null;

  const PushResult.conflict({
    required this.remote,
    this.message,
    this.serverTime,
  }) : status = PushStatus.conflict;

  const PushResult.retryable({required this.message})
      : status = PushStatus.retryable,
        remote = null,
        serverTime = null;

  final PushStatus status;

  /// Marca de tiempo del servidor al confirmar (RF-08).
  final DateTime? serverTime;
  final Map<String, Object?>? remote;
  final String? message;
}

enum PushStatus { applied, conflict, retryable }

/// Contrato del destino remoto (Supabase o un doble de pruebas).
abstract class RemoteGateway {
  Future<PushResult> push(OutboxOperation operation);
}

/// Gateway pendiente de configuración/autorización remota.
class UnconfiguredGateway implements RemoteGateway {
  @override
  Future<PushResult> push(OutboxOperation operation) async {
    return const PushResult.retryable(
      message: 'Sincronización no configurada',
    );
  }
}
