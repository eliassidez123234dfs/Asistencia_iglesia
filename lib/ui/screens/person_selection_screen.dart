import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/dates.dart';
import '../../core/strings.dart';
import '../../data/models/operator.dart';
import '../../domain/attendance_views.dart';
import '../../state/app_state.dart';
import '../widgets/bottom_padding.dart';
import '../widgets/flow_steps.dart';
import '../widgets/operator_dropdown.dart';
import 'admin_gate_screen.dart';
import 'admin_home_screen.dart';
import 'register_attendance_screen.dart';

/// Paso 2 del flujo: elegir quién registra y, opcionalmente, un apoyo.
class PersonSelectionScreen extends StatefulWidget {
  const PersonSelectionScreen({super.key, required this.item});

  final DayOccurrence item;

  @override
  State<PersonSelectionScreen> createState() => _PersonSelectionScreenState();
}

class _PersonSelectionScreenState extends State<PersonSelectionScreen> {
  List<Operator> _operators = const [];
  bool _loading = true;
  String? _selectedOperatorId;
  String? _supportOperatorId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final state = context.read<AppState>();
    final operators = await state.operators.listActive();
    if (!mounted) return;
    setState(() {
      _operators = operators;
      _loading = false;
      final record = widget.item.record;
      final recorder = record?.recordedBy;
      final session = state.sessionOperator;
      if (record == null &&
          session != null &&
          operators.any((o) => o.id == session.id)) {
        _selectedOperatorId = session.id;
      } else if (recorder != null && operators.any((o) => o.id == recorder)) {
        _selectedOperatorId = recorder;
      }
      final support = record?.supportBy;
      if (support != null &&
          support != _selectedOperatorId &&
          operators.any((o) => o.id == support)) {
        _supportOperatorId = support;
      }
    });
  }

  Future<void> _openAdmin() async {
    final state = context.read<AppState>();
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => state.canManage
            ? const AdminHomeScreen()
            : const AdminGateScreen(),
      ),
    );
    if (!mounted) return;
    setState(() => _loading = true);
    await _load();
  }

  Future<void> _continue() async {
    final operatorId = _selectedOperatorId;
    if (operatorId == null) return;
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => RegisterAttendanceScreen(
          item: widget.item,
          operatorId: operatorId,
          supportOperatorId: _supportOperatorId,
        ),
      ),
    );
    if (changed == true && mounted) {
      Navigator.of(context).pop(true);
    }
  }

  void _selectPrimary(String id) {
    setState(() {
      _selectedOperatorId = id;
      if (_supportOperatorId == id) {
        _supportOperatorId = null;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final item = widget.item;
    final service = item.service;
    final occurrence = item.occurrence;
    final leader = service.leader;
    final isCorrection = item.record != null;
    final supportOptions = _operators
        .where((operator) => operator.id != _selectedOperatorId)
        .toList();
    final usePrimarySelect = _operators.length >= operatorSelectThreshold;
    final useSupportSelect = supportOptions.length >= operatorSelectThreshold;

    return Scaffold(
      appBar: AppBar(title: const Text('Seleccionar persona')),
      body: SafeArea(
        top: true,
        left: true,
        right: true,
        bottom: false,
        child: Column(
          children: [
            const FlowSteps(currentStep: 2),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : SingleChildScrollView(
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: EdgeInsets.fromLTRB(
                        16,
                        16,
                        16,
                        BottomPadding.of(context, minimum: 16),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Card(
                            margin: EdgeInsets.zero,
                            color: scheme.primaryContainer,
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    service.name,
                                    style: theme.textTheme.titleLarge?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: scheme.onPrimaryContainer,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    '${formatLongDateEs(occurrence.scheduledDate)} · ${occurrence.scheduledTime}',
                                    style: TextStyle(
                                      color: scheme.onPrimaryContainer,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    (leader == null || leader.isEmpty)
                                        ? 'Responsable del culto: sin asignar'
                                        : 'Responsable del culto: $leader',
                                    style: TextStyle(
                                      color: scheme.onPrimaryContainer
                                          .withValues(alpha: 0.8),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),
                          Text(
                            isCorrection
                                ? '¿Quién hace la corrección?'
                                : '¿Quién registra la asistencia?',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Elija a la persona principal que realizará el conteo.',
                            style: TextStyle(
                              fontSize: 13,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 10),
                          if (_operators.isEmpty)
                            Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: scheme.secondaryContainer,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: scheme.secondary),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'No hay hermanos activos en recepción.',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: scheme.onSecondaryContainer,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Administración debe agregar al menos un hermano para poder contar.',
                                    style: TextStyle(
                                      color: scheme.onSecondaryContainer,
                                    ),
                                  ),
                                  if (context.watch<AppState>().canManage) ...[
                                    const SizedBox(height: 10),
                                    OutlinedButton.icon(
                                      onPressed: _openAdmin,
                                      icon: const Icon(
                                        Icons.admin_panel_settings_outlined,
                                      ),
                                      label: const Text('Abrir administración'),
                                    ),
                                  ],
                                ],
                              ),
                            )
                          else ...[
                            if (usePrimarySelect)
                              OperatorDropdown(
                                operators: _operators,
                                value: _selectedOperatorId,
                                label: 'Persona que registra',
                                keyPrefix: 'primary_',
                                onChanged: (id) {
                                  if (id != null) _selectPrimary(id);
                                },
                              )
                            else
                              for (final operator in _operators)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: _PersonOptionCard(
                                    operator: operator,
                                    selected:
                                        _selectedOperatorId == operator.id,
                                    onTap: () => _selectPrimary(operator.id),
                                  ),
                                ),
                            const SizedBox(height: 16),
                            Text(
                              'Hermano de apoyo (opcional)',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Puede seleccionar a otro hermano para que acompañe en el conteo.',
                              style: TextStyle(
                                fontSize: 13,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 10),
                            if (_selectedOperatorId == null)
                              Text(
                                'Primero seleccione a la persona principal.',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: scheme.onSurfaceVariant,
                                ),
                              )
                            else if (supportOptions.isEmpty)
                              Text(
                                'No hay otro hermano activo disponible para apoyo.',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: scheme.onSurfaceVariant,
                                ),
                              )
                            else if (useSupportSelect)
                              OperatorDropdown(
                                operators: supportOptions,
                                value: _supportOperatorId,
                                label: 'Hermano de apoyo',
                                icon: Icons.group_outlined,
                                noneLabel: 'Sin apoyo',
                                keyPrefix: 'support_',
                                onChanged: (id) {
                                  setState(() => _supportOperatorId = id);
                                },
                              )
                            else
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  ChoiceChip(
                                    label: const Text('Sin apoyo'),
                                    selected: _supportOperatorId == null,
                                    onSelected: (_) {
                                      setState(() => _supportOperatorId = null);
                                    },
                                  ),
                                  for (final operator in supportOptions)
                                    ChoiceChip(
                                      label: Text(operator.name),
                                      selected:
                                          _supportOperatorId == operator.id,
                                      onSelected: (_) {
                                        setState(
                                          () => _supportOperatorId = operator.id,
                                        );
                                      },
                                    ),
                                ],
                              ),
                            const SizedBox(height: 24),
                            FilledButton.icon(
                              onPressed: _selectedOperatorId == null
                                  ? null
                                  : _continue,
                              icon: const Icon(Icons.arrow_forward),
                              label: Text(
                                isCorrection
                                    ? 'Continuar a la corrección'
                                    : 'Continuar al conteo',
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PersonOptionCard extends StatelessWidget {
  const _PersonOptionCard({
    required this.operator,
    required this.selected,
    required this.onTap,
  });

  final Operator operator;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final initial = operator.name.trim().isEmpty
        ? '?'
        : operator.name.trim().characters.first.toUpperCase();
    return Card(
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: selected ? scheme.primary : scheme.outlineVariant,
          width: selected ? 2 : 1,
        ),
      ),
      color: selected
          ? scheme.primaryContainer.withValues(alpha: 0.55)
          : scheme.surfaceContainerLowest,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor:
                    selected ? scheme.primary : scheme.primaryContainer,
                foregroundColor:
                    selected ? scheme.onPrimary : scheme.onPrimaryContainer,
                child: Text(
                  initial,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  operator.name.isUsable ? operator.name : 'Sin nombre',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Icon(
                selected
                    ? Icons.check_circle
                    : Icons.radio_button_unchecked,
                color: selected ? scheme.primary : scheme.outline,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
