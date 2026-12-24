import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/dates.dart';
import '../../core/numbers.dart';
import '../../core/strings.dart';
import '../../data/models/outbox_operation.dart';
import '../../data/models/sync_conflict.dart';
import '../../data/repositories/settings_repository.dart';
import '../../domain/sync_status.dart';
import '../../state/app_state.dart';
import '../theme.dart';
import '../widgets/bottom_padding.dart';

/// Estado de sincronización y configuración de Supabase (RF-09, RF-10).
class AdminSyncScreen extends StatefulWidget {
  const AdminSyncScreen({super.key});

  @override
  State<AdminSyncScreen> createState() => _AdminSyncScreenState();
}

class _AdminSyncScreenState extends State<AdminSyncScreen> {
  final _url = TextEditingController();
  final _anonKey = TextEditingController();
  List<OutboxOperation> _operations = const [];
  List<SyncConflict> _conflicts = const [];
  Map<SyncStatus, int> _recordCounts = const {};
  int _pendingOps = 0;
  String? _lastSyncAt;
  bool _loading = true;
  bool _syncing = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _url.dispose();
    _anonKey.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final state = context.read<AppState>();
    final url = await state.settings.get(SettingsRepository.supabaseUrlKey);
    final key = await state.settings.get(SettingsRepository.supabaseAnonKeyKey);
    final lastSync = await state.settings.get(SettingsRepository.lastSyncAtKey);
    final operations = await state.outbox.all(limit: 100);
    final pending = await state.outbox.pendingCount();
    final recordCounts = await state.attendance.countsBySyncStatus();
    final conflicts = await state.conflicts.listOpen();
    if (!mounted) return;
    setState(() {
      _url.text = url ?? '';
      _anonKey.text = key ?? '';
      _lastSyncAt = lastSync;
      _operations = operations;
      _conflicts = conflicts;
      _pendingOps = pending;
      _recordCounts = recordCounts;
      _loading = false;
    });
  }

  Future<void> _saveConfig() async {
    final state = context.read<AppState>();
    final url = _url.text.trim();
    final key = _anonKey.text.trim();
    if (key.contains('service_role')) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'No use una clave service_role en la aplicación. Use solo la clave pública (anon).',
          ),
        ),
      );
      return;
    }
    if (url.isNotEmpty && !url.startsWith('https://')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('La URL debe empezar por https://')),
      );
      return;
    }
    await state.settings.set(SettingsRepository.supabaseUrlKey, url);
    await state.settings.set(SettingsRepository.supabaseAnonKeyKey, key);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Configuración guardada en el dispositivo.')),
    );
  }

  Future<void> _syncNow() async {
    setState(() => _syncing = true);
    final summary = await context.read<AppState>().syncNow();
    if (!mounted) return;
    await _load();
    if (!mounted) return;
    setState(() => _syncing = false);
    final text = summary.skipped
        ? (summary.message ?? 'Sincronización no ejecutada.')
        : 'Enviadas: ${summary.sent.humanizedCount()} · Conflictos: ${summary.conflicts.humanizedCount()} · Fallidas: ${summary.failed.humanizedCount()}';
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  String _conflictLocalValue(SyncConflict conflict) {
    switch (conflict.entity) {
      case 'attendance_records':
        final record = conflict.local['record'];
        if (record is Map) {
          return (record['total']?.toString()).orPlaceholder('—');
        }
        return '—';
      case 'services':
      case 'operators':
        return (conflict.local['name']?.toString()).orPlaceholder('—');
      default:
        return '—';
    }
  }

  String _conflictRemoteValue(SyncConflict conflict) {
    switch (conflict.entity) {
      case 'attendance_records':
        final nested = conflict.remote['record'];
        final map = nested is Map ? nested : conflict.remote;
        return (map['total']?.toString()).orPlaceholder('—');
      case 'services':
      case 'operators':
        return (conflict.remote['name']?.toString()).orPlaceholder('—');
      default:
        return '—';
    }
  }

  String _entityLabel(String entity) {
    switch (entity) {
      case 'attendance_records':
        return 'Asistencia';
      case 'services':
        return 'Culto';
      case 'operators':
        return 'Hermano';
      default:
        return entity;
    }
  }

  Future<void> _resolve(SyncConflict conflict, {required bool keepLocal}) async {
    final state = context.read<AppState>();
    if (keepLocal) {
      await state.conflicts.resolveKeepLocal(conflict);
    } else {
      await state.conflicts.resolveKeepRemote(conflict);
    }
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final pendingRecords = _recordCounts[SyncStatus.pending] ?? 0;
    final syncedRecords = _recordCounts[SyncStatus.synced] ?? 0;
    final conflictRecords = _recordCounts[SyncStatus.conflict] ?? 0;
    final errorRecords = _recordCounts[SyncStatus.error] ?? 0;
    final configured = _url.text.trim().isNotEmpty;
    final scheme = Theme.of(context).colorScheme;
    final brightness = Theme.of(context).brightness;

    return Scaffold(
      appBar: AppBar(title: const Text('Sincronización')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              keyboardDismissBehavior:
                  ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.all(16).copyWith(
                bottom: BottomPadding.of(context, minimum: 16),
              ),
              children: [
                Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Estado en este dispositivo',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 10),
                        _row('Registros confirmados por el servidor', syncedRecords.humanizedCount()),
                        _row('Registros pendientes', pendingRecords.humanizedCount()),
                        _row('Registros con error', errorRecords.humanizedCount()),
                        _row('Registros en conflicto', conflictRecords.humanizedCount()),
                        _row('Operaciones en cola', _pendingOps.humanizedCount()),
                        _row(
                          'Última sincronización',
                          _lastSyncAt == null
                              ? 'Nunca'
                              : formatDateTimeEs(parseIsoDateTime(_lastSyncAt!)),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Solo se muestra como sincronizado lo que ha sido '
                          'confirmado por el servidor. Todo lo demás está '
                          'guardado localmente.',
                          style: TextStyle(
                            fontSize: 12,
                            color: syncColor(
                              SyncStatus.pending,
                              brightness: brightness,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Conexión con Supabase',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const SizedBox(height: 6),
                Text(
                  'La URL y la clave pública (anon) se guardan en este '
                  'dispositivo, nunca en el código. La sincronización se '
                  'activa cuando el dueño configure el proyecto y se defina la '
                  'autorización remota segura.',
                  style: TextStyle(
                    fontSize: 13,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _url,
                  textInputAction: TextInputAction.next,
                  onChanged: (_) => setState(() {}),
                  keyboardType: TextInputType.url,
                  decoration: const InputDecoration(
                    labelText: 'URL del proyecto Supabase',
                    hintText: 'https://xxxx.supabase.co',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _anonKey,
                  textInputAction: TextInputAction.done,
                  obscureText: true,
                  onSubmitted: (_) => _saveConfig(),
                  decoration: const InputDecoration(
                    labelText: 'Clave pública (anon key)',
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: _saveConfig,
                  icon: const Icon(Icons.save_outlined),
                  label: const Text('Guardar configuración'),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: (!configured || _syncing) ? null : _syncNow,
                  icon: _syncing
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.sync),
                  label: const Text('Sincronizar ahora'),
                ),
                if (_conflicts.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  Text(
                    'Conflictos por resolver (${_conflicts.length.humanizedCount()})',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: syncColor(
                        SyncStatus.conflict,
                        brightness: brightness,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Se conservan ambas versiones. Elija cuál debe prevalecer; '
                    'la decisión queda auditada en la operación enviada.',
                    style: TextStyle(
                      fontSize: 13,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  for (final conflict in _conflicts)
                    Card(
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${_entityLabel(conflict.entity)} · ${formatDateTimeEs(conflict.createdAt)}',
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Este dispositivo: ${_conflictLocalValue(conflict)} · '
                              'Servidor: ${_conflictRemoteValue(conflict)}',
                            ),
                            if (conflict.message.isUsable)
                              Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Text(
                                  conflict.message!,
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    minimumSize: const Size(0, 42),
                                  ),
                                  onPressed: () =>
                                      _resolve(conflict, keepLocal: true),
                                  child: const Text('Conservar este dispositivo'),
                                ),
                                FilledButton(
                                  style: FilledButton.styleFrom(
                                    minimumSize: const Size(0, 42),
                                  ),
                                  onPressed: () =>
                                      _resolve(conflict, keepLocal: false),
                                  child: const Text('Conservar servidor'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
                const SizedBox(height: 20),
                const Text(
                  'Operaciones recientes',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const SizedBox(height: 6),
                if (_operations.isEmpty)
                  const Text('No hay operaciones registradas.')
                else
                  for (final op in _operations.take(30))
                    Card(
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      child: ListTile(
                        dense: true,
                        leading: Icon(
                          op.status == OutboxStatus.sent
                              ? Icons.check_circle_outline
                              : op.status == OutboxStatus.failed
                                  ? Icons.error_outline
                                  : Icons.schedule,
                          color: op.status == OutboxStatus.sent
                              ? syncColor(
                                  SyncStatus.synced,
                                  brightness: brightness,
                                )
                              : op.status == OutboxStatus.failed
                                  ? syncColor(
                                      SyncStatus.error,
                                      brightness: brightness,
                                    )
                                  : syncColor(
                                      SyncStatus.pending,
                                      brightness: brightness,
                                    ),
                        ),
                        title: Text(
                          '${op.entity} · ${op.operation}',
                          style: const TextStyle(fontSize: 14),
                        ),
                        subtitle: Text(
                          '${formatDateTimeEs(op.createdAt)} · intentos: ${op.attempts.humanizedCount()}'
                          '${op.lastError.isUsable ? '\n${op.lastError}' : ''}',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    ),
              ],
            ),
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}
