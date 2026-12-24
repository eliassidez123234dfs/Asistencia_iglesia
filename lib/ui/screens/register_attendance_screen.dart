import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/dates.dart';
import '../../core/numbers.dart';
import '../../core/strings.dart';
import '../../data/models/attendance_counts.dart';
import '../../data/models/attendance_record.dart';
import '../../data/models/operator.dart';
import '../../domain/attendance_views.dart';
import '../../state/app_state.dart';
import '../widgets/bottom_padding.dart';
import '../widgets/counter_stepper.dart';
import '../widgets/sync_status_chip.dart';

/// RF-05 y RF-06: seleccionar registrador y contar asistentes por categoría.
class RegisterAttendanceScreen extends StatefulWidget {
  const RegisterAttendanceScreen({super.key, required this.item});

  final DayOccurrence item;

  @override
  State<RegisterAttendanceScreen> createState() =>
      _RegisterAttendanceScreenState();
}

class _RegisterAttendanceScreenState extends State<RegisterAttendanceScreen> {
  final _formKey = GlobalKey<FormState>();
  late AttendanceRecord? _record;
  late AttendanceCounts _counts;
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
    _counts = _record?.counts ?? AttendanceCounts.zero;
    _load();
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

  void _setCounts(AttendanceCounts counts) {
    setState(() => _counts = counts);
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final operatorId = _selectedOperatorId;
    if (operatorId == null) {
      setState(() => _error = 'Seleccione quién está registrando.');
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
        counts: _counts,
        operatorId: operatorId,
        actor: operator.name,
      );
      if (!mounted) return;
      final revisions = await state.attendance.revisionsFor(saved.id);
      if (!mounted) return;
      setState(() {
        _record = saved;
        _counts = saved.counts ?? _counts;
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
    final legacyTotal =
        record != null && record.counts == null && record.total > 0;

    return Scaffold(
      appBar: AppBar(title: const Text('Registrar asistencia')),
      body: SafeArea(top: true, left: true, right: true, bottom: false,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: EdgeInsets.all(16).copyWith(
                  bottom: BottomPadding.of(context, minimum: 16),
                ),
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
                                      record.total.humanizedCount(),
                                      style: const TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                SyncStatusChip(status: record.syncStatus),
                                if (record.lastError.isUsable) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    record.lastError!,
                                    style: TextStyle(
                                      color: theme.colorScheme.error,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                                if (legacyTotal) ...[
                                  const SizedBox(height: 8),
                                  Text(
                                    'Registro anterior al desglose por categorías: '
                                    'solo guardó el total. Registre los conteos; '
                                    'el nuevo total será su suma.',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: theme.colorScheme.onSurfaceVariant,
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
                              'Correcciones anteriores (${_revisions.length.humanizedCount()})',
                            ),
                            children: [
                              for (final view in _revisions)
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
                            color: theme.colorScheme.secondaryContainer,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: theme.colorScheme.secondary,
                            ),
                          ),
                          child: Text(
                            'No hay hermanos activos en recepción. '
                            'Administración debe agregarlos para poder registrar.',
                            style: TextStyle(
                              color: theme.colorScheme.onSecondaryContainer,
                              fontWeight: FontWeight.w500,
                            ),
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
                      const Text(
                        'Conteo presencial',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Card(
                        margin: EdgeInsets.zero,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 4,
                          ),
                          child: Column(
                            children: [
                              CounterStepper(
                                label: 'Niños',
                                value: _counts.children,
                                onIncrement: () => _setCounts(
                                  _counts.copyWith(
                                    children: _counts.children + 1,
                                  ),
                                ),
                                onDecrement: _counts.children == 0
                                    ? null
                                    : () => _setCounts(
                                          _counts.copyWith(
                                            children: _counts.children - 1,
                                          ),
                                        ),
                              ),
                              const Divider(height: 1),
                              CounterStepper(
                                label: 'Adolescentes',
                                value: _counts.teens,
                                onIncrement: () => _setCounts(
                                  _counts.copyWith(
                                    teens: _counts.teens + 1,
                                  ),
                                ),
                                onDecrement: _counts.teens == 0
                                    ? null
                                    : () => _setCounts(
                                          _counts.copyWith(
                                            teens: _counts.teens - 1,
                                          ),
                                        ),
                              ),
                              const Divider(height: 1),
                              CounterStepper(
                                label: 'Hermanos',
                                value: _counts.brothers,
                                onIncrement: () => _setCounts(
                                  _counts.copyWith(
                                    brothers: _counts.brothers + 1,
                                  ),
                                ),
                                onDecrement: _counts.brothers == 0
                                    ? null
                                    : () => _setCounts(
                                          _counts.copyWith(
                                            brothers: _counts.brothers - 1,
                                          ),
                                        ),
                              ),
                              const Divider(height: 1),
                              CounterStepper(
                                label: 'Hermanas',
                                value: _counts.sisters,
                                onIncrement: () => _setCounts(
                                  _counts.copyWith(
                                    sisters: _counts.sisters + 1,
                                  ),
                                ),
                                onDecrement: _counts.sisters == 0
                                    ? null
                                    : () => _setCounts(
                                          _counts.copyWith(
                                            sisters: _counts.sisters - 1,
                                          ),
                                        ),
                              ),
                              const Divider(height: 1),
                              CounterStepper(
                                label: 'Visitas',
                                value: _counts.visitors,
                                onIncrement: () => _setCounts(
                                  _counts.copyWith(
                                    visitors: _counts.visitors + 1,
                                  ),
                                ),
                                onDecrement: _counts.visitors == 0
                                    ? null
                                    : () => _setCounts(
                                          _counts.copyWith(
                                            visitors: _counts.visitors - 1,
                                          ),
                                        ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Conteo virtual (opcional)',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Deje en 0 las redes que no se usaron en este culto.',
                        style: TextStyle(
                          fontSize: 13,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Card(
                        margin: EdgeInsets.zero,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 4,
                          ),
                          child: Column(
                            children: [
                              CounterStepper(
                                label: 'Facebook',
                                value: _counts.facebook,
                                onIncrement: () => _setCounts(
                                  _counts.copyWith(
                                    facebook: _counts.facebook + 1,
                                  ),
                                ),
                                onDecrement: _counts.facebook == 0
                                    ? null
                                    : () => _setCounts(
                                          _counts.copyWith(
                                            facebook: _counts.facebook - 1,
                                          ),
                                        ),
                              ),
                              const Divider(height: 1),
                              CounterStepper(
                                label: 'YouTube',
                                value: _counts.youtube,
                                onIncrement: () => _setCounts(
                                  _counts.copyWith(
                                    youtube: _counts.youtube + 1,
                                  ),
                                ),
                                onDecrement: _counts.youtube == 0
                                    ? null
                                    : () => _setCounts(
                                          _counts.copyWith(
                                            youtube: _counts.youtube - 1,
                                          ),
                                        ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Card(
                        margin: EdgeInsets.zero,
                        color: theme.colorScheme.primaryContainer,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                          side: BorderSide(
                            color: theme.colorScheme.primary
                                .withValues(alpha: 0.35),
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Suma total',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: theme.colorScheme.onPrimaryContainer,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Text(
                                _counts.total.humanizedCount(),
                                style: TextStyle(
                                  fontSize: 30,
                                  fontWeight: FontWeight.bold,
                                  color: theme.colorScheme.onPrimaryContainer,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'No se registran nombres; solo conteos por categoría.',
                        style: TextStyle(
                          fontSize: 13,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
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
