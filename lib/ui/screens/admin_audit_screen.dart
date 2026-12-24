import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/dates.dart';
import '../../core/numbers.dart';
import '../../data/models/audit_event.dart';
import '../../domain/attendance_views.dart';
import '../../state/app_state.dart';
import '../widgets/bottom_padding.dart';
import '../widgets/sync_status_chip.dart';

/// RF-08: historial de asistencia con correcciones y auditoría administrativa.
class AdminAuditScreen extends StatefulWidget {
  const AdminAuditScreen({super.key});

  @override
  State<AdminAuditScreen> createState() => _AdminAuditScreenState();
}

class _AdminAuditScreenState extends State<AdminAuditScreen> {
  List<AttendanceRow> _rows = const [];
  List<AuditEvent> _events = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final state = context.read<AppState>();
    final rows = await state.attendance.listRange(
      from: DateTime(2020),
      to: DateTime(2100),
    );
    final events = await state.audit.list();
    if (!mounted) return;
    setState(() {
      _rows = rows;
      _events = events;
      _loading = false;
    });
  }

  String _entityLabel(String entity) {
    switch (entity) {
      case 'operators':
        return 'hermano';
      case 'services':
        return 'culto';
      case 'attendance_records':
        return 'asistencia';
      default:
        return entity;
    }
  }

  @override
  Widget build(BuildContext context) {
    final onPrimary = Theme.of(context).colorScheme.onPrimary;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Historial y auditoría'),
          bottom: TabBar(
            labelColor: onPrimary,
            unselectedLabelColor: onPrimary.withValues(alpha: 0.75),
            indicatorColor: onPrimary,
            tabs: const [
              Tab(text: 'Asistencia'),
              Tab(text: 'Acciones admin.'),
            ],
          ),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : TabBarView(
                children: [
                  _buildAttendance(),
                  _buildAudit(),
                ],
              ),
      ),
    );
  }

  Widget _buildAttendance() {
    if (_rows.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('Aún no hay registros de asistencia.'),
        ),
      );
    }
    return ListView.builder(
      padding: EdgeInsets.only(
        top: 8,
        bottom: BottomPadding.of(context, minimum: 8),
      ),
      itemCount: _rows.length,
      itemBuilder: (context, index) {
        final row = _rows[index];
        return Card(
          child: ExpansionTile(
            title: Text(
              '${row.service.name} · ${row.record.total.humanizedCount()}',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${formatShortDateEs(row.occurrence.scheduledDate)} '
                  '${row.occurrence.scheduledTime} · '
                  'Registró: ${row.recorder?.name ?? 'No disponible'}'
                  '${row.supporter == null ? '' : ' · Apoyo: ${row.supporter!.name}'}',
                ),
                const SizedBox(height: 4),
                SyncStatusChip(status: row.record.syncStatus, compact: true),
              ],
            ),
            children: [
              FutureBuilder<List<RevisionView>>(
                future: context
                    .read<AppState>()
                    .attendance
                    .revisionsFor(row.record.id),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) {
                    return const Padding(
                      padding: EdgeInsets.all(12),
                      child: LinearProgressIndicator(),
                    );
                  }
                  final revisions = snapshot.data!;
                  if (revisions.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.fromLTRB(16, 0, 16, 16),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text('Sin correcciones.'),
                      ),
                    );
                  }
                  return Column(
                    children: [
                      for (final view in revisions)
                        ListTile(
                          dense: true,
                          leading: const Icon(Icons.history),
                          title: Text(
                            '${view.revision.previousTotal.humanizedCount()} → ${view.revision.newTotal.humanizedCount()}',
                          ),
                          subtitle: Text(
                            '${formatDateTimeEs(view.revision.changedAt)}'
                            '${view.changedBy == null ? '' : ' · ${view.changedBy!.name}'}',
                          ),
                        ),
                    ],
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildAudit() {
    if (_events.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('Aún no hay acciones administrativas registradas.'),
        ),
      );
    }
    final encoder = const JsonEncoder.withIndent('  ');
    return ListView.builder(
      padding: EdgeInsets.only(
        top: 8,
        bottom: BottomPadding.of(context, minimum: 8),
      ),
      itemCount: _events.length,
      itemBuilder: (context, index) {
        final event = _events[index];
        return Card(
          child: ExpansionTile(
            title: Text(
              '${event.action} ${_entityLabel(event.entity)}',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              '${formatDateTimeEs(event.createdAt)} · ${event.actor}',
            ),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (event.before != null) ...[
                      const Text(
                        'Antes:',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      SelectableText(
                        encoder.convert(event.before),
                        style: const TextStyle(fontSize: 12),
                      ),
                      const SizedBox(height: 8),
                    ],
                    if (event.after != null) ...[
                      const Text(
                        'Después:',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      SelectableText(
                        encoder.convert(event.after),
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
