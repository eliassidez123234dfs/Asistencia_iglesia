import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/dates.dart';
import '../../core/numbers.dart';
import '../../core/strings.dart';
import '../../data/models/church_service.dart';
import '../../domain/attendance_views.dart';
import '../../domain/sync_status.dart';
import '../../state/app_state.dart';
import '../theme.dart';
import '../widgets/bottom_padding.dart';
import '../widgets/date_picker_sheet.dart';
import '../widgets/sync_status_chip.dart';

/// RF-07: conteos por fecha, periodo y culto con estados reales de sync.
class AdminReportsScreen extends StatefulWidget {
  const AdminReportsScreen({super.key});

  @override
  State<AdminReportsScreen> createState() => _AdminReportsScreenState();
}

class _AdminReportsScreenState extends State<AdminReportsScreen> {
  late DateTime _from;
  late DateTime _to;
  String? _serviceId;
  String _preset = 'month';
  List<ChurchService> _services = const [];
  List<AttendanceRow> _rows = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    final today = dateOnly(DateTime.now());
    _from = DateTime(today.year, today.month, 1);
    _to = today;
    _init();
  }

  Future<void> _init() async {
    final services = await context.read<AppState>().services.listAll();
    if (!mounted) return;
    setState(() => _services = services);
    await _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final rows = await context.read<AppState>().attendance.listRange(
          from: _from,
          to: _to,
          serviceId: _serviceId,
        );
    if (!mounted) return;
    setState(() {
      _rows = rows;
      _loading = false;
    });
  }

  void _applyPreset(String preset) {
    final today = dateOnly(DateTime.now());
    late DateTime from;
    late DateTime to;
    switch (preset) {
      case 'today':
        from = today;
        to = today;
      case 'week':
        final monday = today.subtract(Duration(days: today.weekday - 1));
        from = monday;
        to = monday.add(const Duration(days: 6));
      case 'month':
        from = DateTime(today.year, today.month, 1);
        to = DateTime(today.year, today.month + 1, 0);
      case 'previous':
        from = DateTime(today.year, today.month - 1, 1);
        to = DateTime(today.year, today.month, 0);
      default:
        from = _from;
        to = _to;
    }
    setState(() {
      _from = from;
      _to = to;
      _preset = preset;
    });
    _load();
  }

  Future<void> _pickDate({required bool isFrom}) async {
    final picked = await showIntuitiveDatePicker(
      context,
      initialDate: isFrom ? _from : _to,
      title: isFrom ? 'Fecha desde' : 'Fecha hasta',
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    setState(() {
      if (isFrom) {
        _from = dateOnly(picked);
        if (_to.isBefore(_from)) _to = _from;
      } else {
        _to = dateOnly(picked);
        if (_from.isAfter(_to)) _from = _to;
      }
      _preset = 'custom';
    });
    _load();
  }

  Map<String, int> _totalsByService() {
    final totals = <String, int>{};
    for (final row in _rows) {
      final key = row.service.name;
      totals[key] = (totals[key] ?? 0) + row.record.total;
    }
    return totals;
  }

  Future<void> _showDetails(AttendanceRow row) async {
    final revisions =
        await context.read<AppState>().attendance.revisionsFor(row.record.id);
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  row.service.name,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${formatLongDateEs(row.occurrence.scheduledDate)} · '
                  '${row.occurrence.scheduledTime}',
                ),
                const SizedBox(height: 12),
                Text('Total: ${row.record.total.humanizedCount()}'),
                Text(
                  'Registró: ${row.recorder?.name ?? 'No disponible'}',
                ),
                if (row.supporter != null)
                  Text('Apoyo: ${row.supporter!.name}'),
                Text(
                  'Responsable del culto: ${row.service.leader ?? 'Sin asignar'}',
                ),
                Text('Guardado: ${formatDateTimeEs(row.record.recordedAt)}'),
                if (row.record.serverUpdatedAt != null)
                  Text(
                    'Confirmado por servidor: '
                    '${formatDateTimeEs(row.record.serverUpdatedAt!)}',
                  ),
                const SizedBox(height: 8),
                SyncStatusChip(status: row.record.syncStatus),
                if (row.record.lastError.isUsable) ...[
                  const SizedBox(height: 6),
                  Text(
                    row.record.lastError!,
                    style: TextStyle(
                      color: Theme.of(sheetContext).colorScheme.error,
                      fontSize: 13,
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                const Text(
                  'Correcciones',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                if (revisions.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 4),
                    child: Text('Sin correcciones registradas.'),
                  )
                else
                  for (final view in revisions)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        '${view.revision.previousTotal.humanizedCount()} → ${view.revision.newTotal.humanizedCount()}'
                        ' · ${formatDateTimeEs(view.revision.changedAt)}'
                        '${view.changedBy == null ? '' : ' · ${view.changedBy!.name}'}',
                      ),
                    ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final totals = _totalsByService();
    final grandTotal = _rows.fold<int>(0, (sum, r) => sum + r.record.total);
    final pending = _rows
        .where((r) => r.record.syncStatus == SyncStatus.pending)
        .length;
    final synced =
        _rows.where((r) => r.record.syncStatus == SyncStatus.synced).length;
    final conflicts = _rows
        .where((r) => r.record.syncStatus == SyncStatus.conflict)
        .length;
    final errors =
        _rows.where((r) => r.record.syncStatus == SyncStatus.error).length;
    final scheme = Theme.of(context).colorScheme;
    final brightness = Theme.of(context).brightness;

    return Scaffold(
      appBar: AppBar(title: const Text('Informes')),
      body: Column(
        children: [
          Container(
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLowest,
              border: Border(
                bottom: BorderSide(
                  color: scheme.outlineVariant.withValues(alpha: 0.5),
                ),
              ),
            ),
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('Hoy'),
                      selected: _preset == 'today',
                      onSelected: (_) => _applyPreset('today'),
                    ),
                    ChoiceChip(
                      label: const Text('Esta semana'),
                      selected: _preset == 'week',
                      onSelected: (_) => _applyPreset('week'),
                    ),
                    ChoiceChip(
                      label: const Text('Este mes'),
                      selected: _preset == 'month',
                      onSelected: (_) => _applyPreset('month'),
                    ),
                    ChoiceChip(
                      label: const Text('Mes anterior'),
                      selected: _preset == 'previous',
                      onSelected: (_) => _applyPreset('previous'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 44),
                        ),
                        onPressed: () => _pickDate(isFrom: true),
                        icon: const Icon(Icons.date_range, size: 18),
                        label: Text('Desde ${formatShortDateEs(_from)}'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 44),
                        ),
                        onPressed: () => _pickDate(isFrom: false),
                        icon: const Icon(Icons.date_range, size: 18),
                        label: Text('Hasta ${formatShortDateEs(_to)}'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String?>(
                  initialValue: _serviceId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Culto',
                    isDense: true,
                  ),
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('Todos los cultos'),
                    ),
                    for (final service in _services)
                      DropdownMenuItem<String?>(
                        value: service.id,
                        child: Text(service.name),
                      ),
                  ],
                  onChanged: (value) {
                    setState(() => _serviceId = value);
                    _load();
                  },
                ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : ListView(
                    padding: EdgeInsets.only(
                      bottom: BottomPadding.of(context, minimum: 24),
                    ),
                    children: [
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Total del periodo'),
                              Text(
                                grandTotal.humanizedCount(),
                                style: const TextStyle(
                                  fontSize: 34,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const Divider(),
                              if (totals.isEmpty)
                                const Text('Sin registros en el periodo.')
                              else
                                for (final entry in totals.entries)
                                  Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 2),
                                    child: Row(
                                      children: [
                                        Expanded(child: Text(entry.key)),
                                        Text(
                                          entry.value.humanizedCount(),
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                children: [
                                  _CountBadge(
                                    label: 'Pendientes: ${pending.humanizedCount()}',
                                    color: syncColor(
                                      SyncStatus.pending,
                                      brightness: brightness,
                                    ),
                                  ),
                                  _CountBadge(
                                    label: 'Sincronizados: ${synced.humanizedCount()}',
                                    color: syncColor(
                                      SyncStatus.synced,
                                      brightness: brightness,
                                    ),
                                  ),
                                  if (conflicts > 0)
                                    _CountBadge(
                                      label: 'Conflictos: ${conflicts.humanizedCount()}',
                                      color: syncColor(
                                        SyncStatus.conflict,
                                        brightness: brightness,
                                      ),
                                    ),
                                  if (errors > 0)
                                    _CountBadge(
                                      label: 'Errores: ${errors.humanizedCount()}',
                                      color: syncColor(
                                        SyncStatus.error,
                                        brightness: brightness,
                                      ),
                                    ),
                                ],
                              ),
                              if (pending > 0)
                                Padding(
                                  padding: const EdgeInsets.only(top: 8),
                                  child: Text(
                                    'Los datos pendientes o con error no han sido '
                                    'confirmados por el servidor.',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      for (final row in _rows)
                        Card(
                          child: ListTile(
                            title: Text(
                              '${row.service.name} · ${row.record.total.humanizedCount()}',
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${formatShortDateEs(row.occurrence.scheduledDate)} ${row.occurrence.scheduledTime}'
                                  ' · Registró: ${row.recorder?.name ?? 'No disponible'}'
                                  '${row.supporter == null ? '' : ' · Apoyo: ${row.supporter!.name}'}',
                                ),
                                const SizedBox(height: 6),
                                SyncStatusChip(
                                  status: row.record.syncStatus,
                                  compact: true,
                                ),
                              ],
                            ),
                            isThreeLine: true,
                            onTap: () => _showDetails(row),
                          ),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _CountBadge extends StatelessWidget {
  const _CountBadge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 13),
      ),
    );
  }
}
