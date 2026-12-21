/// Estado de sincronización de un registro local.
enum SyncStatus {
  pending('pending', 'Pendiente de sincronizar'),
  synced('synced', 'Sincronizado'),
  error('error', 'Error al sincronizar'),
  conflict('conflict', 'Conflicto por resolver');

  const SyncStatus(this.code, this.label);

  final String code;
  final String label;

  static SyncStatus fromCode(String? code) {
    return SyncStatus.values.firstWhere(
      (s) => s.code == code,
      orElse: () => SyncStatus.pending,
    );
  }
}
