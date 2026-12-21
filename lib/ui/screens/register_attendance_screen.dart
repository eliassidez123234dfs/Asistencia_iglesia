import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/dates.dart';
import '../../data/models/attendance_record.dart';
import '../../data/models/operator.dart';
import '../../domain/attendance_views.dart';
import '../../state/app_state.dart';
import '../widgets/sync_status_chip.dart';

/// RF-05 y RF-06: seleccionar registrador, ingresar o corregir el total.
class RegisterAttendanceScreen extends StatefulWidget {
  const RegisterAttendanceScreen({super.key, required this.item});

  final DayOccurrence item;

  @override
  State<RegisterAttendanceScreen> createState() =>
      _RegisterAttendanceScreenState();
}

class _RegisterAttendanceScreenState extends State<RegisterAttendanceScreen> {
  final _formKey = GlobalKey<FormState>();
  final _totalController = TextEditingController();
  late AttendanceRecord? _record;
  List<Operator> _operators = const [];
  List<RevisionView> _revisions = const [];
  String? _selectedOperatorId;
  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _record = widget.item.record;
    _totalController.text = _record?.total.toString() ?? '';
    _load();
  }

  @override
  void dispose() {
    _totalController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final state = context.read<AppState>();
    final operators = await state.operators.listActive();
    final revisions = _record == null
        ? <RevisionView>[]
        : await state.attendance.revisionsFor(_record!.id);
    if (!mounted) return;
    setState(() {
      _operators = operators;
      _revisions = revisions;
      _loading = false;
      final currentRecorder = _record?.recordedBy;
      if (currentRecorder != null &&
          operators.any((o) => o.id == currentRecorder)) {
        _selectedOperatorId = currentRecorder;
      } else if (operators.length == 1) {
        _selectedOperatorId = operators.single.id;
      }
    });
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final operatorId = _selectedOperatorId;
    if (operatorId == null) {
      setState(() => _error = 'Seleccione quién está registrando.');
      return;
    }
    final total = int.tryParse(_totalController.text.trim());
    if (total == null || total < 0) {
      setState(() => _error = 'Ingrese un total entero no negativo.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final state = context.read<AppState>();
    try {
      final operator = _operators.firstWhere((o) => o.id == operatorId);
      final saved = await state.attendance.saveCount(
        occurrenceId: widget.item.occurrence.id,
        total: total,
        operatorId: operatorId,
        actor: operator.name,
      );
      if (!mounted) return;
      final revisions = await state.attendance.revisionsFor(saved.id);
      if (!mounted) return;
      setState(() {
        _record = saved;
        _revisions = revisions;
        _saving = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Guardado en el dispositivo. Pendiente de sincronizar.',
          ),
        ),
      );
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'No se pudo guardar. Intente de nuevo.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final service = widget.item.service;
    final occurrence = widget.item.occurrence;
    final record = _record;
    final leader = service.leader;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Registrar asistencia')),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Card(
                        margin: EdgeInsets.zero,
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                service.name,
                                style: theme.textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '${formatLongDateEs(occurrence.scheduledDate)} · ${occurrence.scheduledTime}',
                              ),
                              const SizedBox(height: 4),
                              Text(
                                (leader == null || leader.isEmpty)
                                    ? 'Responsable del culto: sin asignar'
                                    : 'Responsable del culto: $leader',
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (record != null) ...[
                        const SizedBox(height: 12),
                        Card(
                          margin: EdgeInsets.zero,
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Text(
                                      'Total registrado: ',
                                      style: TextStyle(fontSize: 16),
                                    ),
                                    Text(
                                      '${record.total}',
                                      style: const TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                SyncStatusChip(status: record.syncStatus),
                                if (record.lastError != null) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    record.lastError!,
                                    style: TextStyle(
                                      color: theme.colorScheme.error,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                        if (_revisions.isNotEmpty)
                          ExpansionTile(
                            title: Text(
                              'Correcciones anteriores (${_revisions.length})',
                            ),
                            children: [
                              for (final view in _revisions)
                                ListTile(
                                  dense: true,
                                  leading: const Icon(Icons.history),
                                  title: Text(
                                    '${view.revision.previousTotal} → ${view.revision.newTotal}',
                                  ),
                                  subtitle: Text(
                                    '${formatDateTimeEs(view.revision.changedAt)}'
                                    '${view.changedBy == null ? '' : ' · ${view.changedBy!.name}'}',
                                  ),
                                ),
                            ],
                          ),
                      ],
                      const SizedBox(height: 16),
                      Text(
                        record == null
                            ? '¿Quién está registrando?'
                            : '¿Quién hace la corrección?',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 8),
                      if (_operators.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.orange.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: Colors.orange.withValues(alpha: 0.6),
                            ),
                          ),
                          child: const Text(
                            'No hay hermanos activos en recepción. '
                            'Administración debe agregarlos para poder registrar.',
                          ),
                        )
                      else
                        DropdownButtonFormField<String>(
                          initialValue: _selectedOperatorId,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Hermano que registra',
                            prefixIcon: Icon(Icons.person_outline),
                          ),
                          items: [
                            for (final person in _operators)
                              DropdownMenuItem(
                                value: person.id,
                                child: Text(person.name),
                              ),
                          ],
                          onChanged: (value) {
                            setState(() => _selectedOperatorId = value);
                          },
                          validator: (value) =>
                              value == null ? 'Seleccione un hermano' : null,
                        ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _totalController,
                        keyboardType: TextInputType.number,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        decoration: const InputDecoration(
                          labelText: 'Total de asistentes',
                          prefixIcon: Icon(Icons.groups_outlined),
                        ),
                        validator: (value) {
                          final text = value?.trim() ?? '';
                          if (text.isEmpty) return 'Ingrese el total';
                          final number = int.tryParse(text);
                          if (number == null || number < 0) {
                            return 'Debe ser un número entero no negativo';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Solo se guarda el total de asistentes; no se registran nombres.',
                        style: TextStyle(fontSize: 13, color: Colors.black54),
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 10),
                        Text(
                          _error!,
                          style: TextStyle(color: theme.colorScheme.error),
                          textAlign: TextAlign.center,
                        ),
                      ],
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: (_saving || _operators.isEmpty) ? null : _save,
                        icon: _saving
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.save_outlined),
                        label: Text(
                          record == null
                              ? 'Guardar asistencia'
                              : 'Guardar corrección',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}
