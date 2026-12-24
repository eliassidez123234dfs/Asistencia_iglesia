import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/dates.dart';
import '../../data/models/church_service.dart';
import '../../state/app_state.dart';
import '../widgets/bottom_padding.dart';
import '../widgets/date_picker_sheet.dart';

/// RF-04: crear, editar o desactivar un culto.
class ServiceFormScreen extends StatefulWidget {
  const ServiceFormScreen({super.key, this.service});

  final ChurchService? service;

  @override
  State<ServiceFormScreen> createState() => _ServiceFormScreenState();
}

class _ServiceFormScreenState extends State<ServiceFormScreen> {
  static const String _actor = 'Administración';

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _leader;
  final FocusNode _leaderFocus = FocusNode();
  late Recurrence _recurrence;
  late int _weekdays;
  late DateTime _startDate;
  DateTime? _endDate;
  late TimeOfDay _time;
  String? _error;
  bool _saving = false;

  bool get _editing => widget.service != null;

  @override
  void initState() {
    super.initState();
    final service = widget.service;
    _name = TextEditingController(text: service?.name ?? '');
    _leader = TextEditingController(text: service?.leader ?? '');
    _recurrence = service?.recurrence ?? Recurrence.weekly;
    _weekdays = service?.weekdays ?? weekdayBit(dateOnly(DateTime.now()));
    _startDate = service?.startDate ?? dateOnly(DateTime.now());
    _endDate = service?.endDate;
    _time = _parseTime(service?.serviceTime) ?? const TimeOfDay(hour: 10, minute: 0);
  }

  TimeOfDay? _parseTime(String? value) {
    if (value == null) return null;
    final parts = value.split(':');
    if (parts.length != 2) return null;
    return TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
  }

  @override
  void dispose() {
    _leaderFocus.dispose();
    _name.dispose();
    _leader.dispose();
    super.dispose();
  }

  Future<void> _pickDate({required bool isStart}) async {
    final initial = isStart ? _startDate : (_endDate ?? _startDate);
    FocusManager.instance.primaryFocus?.unfocus();
    final picked = await showIntuitiveDatePicker(
      context,
      initialDate: initial,
      title: isStart ? 'Fecha de inicio del culto' : 'Fecha final del culto',
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _startDate = dateOnly(picked);
        if (_endDate != null && _endDate!.isBefore(_startDate)) {
          _endDate = null;
        }
      } else {
        _endDate = dateOnly(picked);
      }
    });
  }

  Future<void> _pickTime() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final picked = await showTimePicker(
      context: context,
      initialTime: _time,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked == null) return;
    setState(() => _time = picked);
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_recurrence == Recurrence.weekly && _weekdays == 0) {
      setState(() => _error = 'Seleccione al menos un día de la semana.');
      return;
    }
    final timeText = normalizeTime(_time.hour, _time.minute)!;
    setState(() {
      _saving = true;
      _error = null;
    });
    final state = context.read<AppState>();
    try {
      if (_editing) {
        final updated = widget.service!.copyWith(
          name: _name.text.trim(),
          recurrence: _recurrence,
          weekdays: _recurrence == Recurrence.weekly ? _weekdays : 0,
          startDate: _startDate,
          endDate: _recurrence == Recurrence.weekly ? _endDate : null,
          clearEndDate: _recurrence == Recurrence.none || _endDate == null,
          serviceTime: timeText,
          leader: _leader.text.trim(),
          clearLeader: _leader.text.trim().isEmpty,
        );
        await state.services.update(service: updated, actor: _actor);
      } else {
        await state.services.create(
          name: _name.text.trim(),
          recurrence: _recurrence,
          weekdays: _recurrence == Recurrence.weekly ? _weekdays : 0,
          startDate: _startDate,
          endDate: _recurrence == Recurrence.weekly ? _endDate : null,
          serviceTime: timeText,
          leader: _leader.text.trim(),
          actor: _actor,
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = e is ArgumentError ? '${e.message}' : 'No se pudo guardar.';
      });
    }
  }

  Future<void> _toggleActive() async {
    final service = widget.service!;
    final activating = !service.active;
    if (!activating) {
      FocusManager.instance.primaryFocus?.unfocus();
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Desactivar culto'),
          content: const Text(
            'El culto dejará de aparecer en recepción para fechas futuras. '
            'Los registros históricos se conservan y la acción queda auditada.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(80, 44)),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Desactivar'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    }
    if (!mounted) return;
    await context.read<AppState>().services.setActive(
          id: service.id,
          active: activating,
          actor: _actor,
        );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(_editing ? 'Editar culto' : 'Nuevo culto'),
      ),
      body: SafeArea(top: true, left: true, right: true, bottom: false,
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: EdgeInsets.all(16).copyWith(
            bottom: BottomPadding.of(context, minimum: 16),
          ),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _name,
                  textInputAction: TextInputAction.next,
                  onFieldSubmitted: (_) => _leaderFocus.requestFocus(),
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Nombre del culto',
                    hintText: 'Ej.: Culto dominical',
                  ),
                  validator: (value) => (value == null || value.trim().isEmpty)
                      ? 'El nombre es obligatorio'
                      : null,
                ),
                const SizedBox(height: 16),
                const Text(
                  'Repetición',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                SegmentedButton<Recurrence>(
                  segments: const [
                    ButtonSegment(
                      value: Recurrence.none,
                      label: Text('Una sola vez'),
                      icon: Icon(Icons.event),
                    ),
                    ButtonSegment(
                      value: Recurrence.weekly,
                      label: Text('Semanal'),
                      icon: Icon(Icons.repeat),
                    ),
                  ],
                  selected: {_recurrence},
                  onSelectionChanged: (selection) {
                    setState(() {
                      _recurrence = selection.first;
                      _error = null;
                    });
                  },
                ),
                const SizedBox(height: 16),
                if (_recurrence == Recurrence.weekly) ...[
                  const Text(
                    'Días de la semana',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (var i = 0; i < 7; i++)
                        FilterChip(
                          label: Text(
                            weekdayNamesEs[i].substring(
                              0,
                              weekdayNamesEs[i].length > 3
                                  ? 3
                                  : weekdayNamesEs[i].length,
                            ),
                          ),
                          tooltip: weekdayNamesEs[i],
                          selected: (_weekdays & (1 << i)) != 0,
                          onSelected: (selected) {
                            setState(() {
                              if (selected) {
                                _weekdays |= (1 << i);
                              } else {
                                _weekdays &= ~(1 << i);
                              }
                              _error = null;
                            });
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                ],
                Card(
                  margin: EdgeInsets.zero,
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.calendar_today_outlined),
                        title: Text(
                          _recurrence == Recurrence.weekly
                              ? 'Desde'
                              : 'Fecha del culto',
                        ),
                        subtitle: Text(formatLongDateEs(_startDate)),
                        trailing: const Icon(Icons.edit_outlined),
                        onTap: () => _pickDate(isStart: true),
                      ),
                      if (_recurrence == Recurrence.weekly)
                        ListTile(
                          leading: const Icon(Icons.event_busy_outlined),
                          title: const Text('Hasta (opcional)'),
                          subtitle: Text(
                            _endDate == null
                                ? 'Sin fecha final'
                                : formatLongDateEs(_endDate!),
                          ),
                          trailing: _endDate == null
                              ? const Icon(Icons.edit_outlined)
                              : IconButton(
                                  tooltip: 'Quitar fecha final',
                                  icon: const Icon(Icons.close),
                                  onPressed: () => setState(() => _endDate = null),
                                ),
                          onTap: () => _pickDate(isStart: false),
                        ),
                      ListTile(
                        leading: const Icon(Icons.schedule_outlined),
                        title: const Text('Hora'),
                        subtitle: Text(
                          normalizeTime(_time.hour, _time.minute)!,
                        ),
                        trailing: const Icon(Icons.edit_outlined),
                        onTap: _pickTime,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _leader,
                  focusNode: _leaderFocus,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _save(),
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Responsable del culto (opcional)',
                    hintText: 'Nombre del hermano encargado',
                    prefixIcon: Icon(Icons.person_outline),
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
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: _saving ? null : _save,
                  icon: const Icon(Icons.save_outlined),
                  label: Text(_editing ? 'Guardar cambios' : 'Crear culto'),
                ),
                if (_editing) ...[
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: _saving ? null : _toggleActive,
                    icon: Icon(
                      widget.service!.active
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                    ),
                    label: Text(
                      widget.service!.active ? 'Desactivar culto' : 'Reactivar culto',
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
