import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/dates.dart';
import '../../core/numbers.dart';
import '../../domain/attendance_views.dart';
import '../../domain/sync_status.dart';
import '../../state/app_state.dart';
import '../theme.dart';
import '../widgets/bottom_padding.dart';
import '../widgets/flow_steps.dart';
import '../widgets/sync_status_chip.dart';
import 'admin_gate_screen.dart';
import 'person_selection_screen.dart';

/// Pantalla inicial de recepción: cultos del día sin iniciar sesión (RF-05).
class ReceptionScreen extends StatefulWidget {
  const ReceptionScreen({super.key});

  @override
  State<ReceptionScreen> createState() => _ReceptionScreenState();
}

class _ReceptionScreenState extends State<ReceptionScreen>
    with WidgetsBindingObserver {
  DateTime _selectedDate = dateOnly(DateTime.now());
  late Future<List<DayOccurrence>> _future;
  late Future<int> _pendingFuture;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _reload();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Al volver a la app se reintentan pendientes y se refresca el estado.
      context.read<AppState>().syncIfConfigured().whenComplete(() {
        if (mounted) _reload();
      });
    }
  }

  void _reload() {
    final state = context.read<AppState>();
    _future = state.attendance.dayView(_selectedDate);
    _pendingFuture = state.outbox.pendingCount();
    setState(() {});
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      locale: const Locale('es'),
    );
    if (picked == null) return;
    setState(() => _selectedDate = dateOnly(picked));
    _reload();
  }

  void _moveDay(int days) {
    setState(() {
      _selectedDate = _selectedDate.add(Duration(days: days));
    });
    _reload();
  }

  Future<void> _openAdmin() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const AdminGateScreen()),
    );
    if (mounted) _reload();
  }

  Future<void> _openOccurrence(DayOccurrence item) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => PersonSelectionScreen(item: item),
      ),
    );
    if (changed == true && mounted) _reload();
  }

  @override
  Widget build(BuildContext context) {
    final today = dateOnly(DateTime.now());
    final isToday = _selectedDate == today;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Asistencia de cultos'),
        actions: [
          IconButton(
            tooltip: 'Administración',
            onPressed: _openAdmin,
            icon: const Icon(Icons.admin_panel_settings_outlined),
          ),
        ],
      ),
      body: SafeArea(top: true, left: true, right: true, bottom: false,
        child: Column(
          children: [
            const FlowSteps(currentStep: 1),
            _DateNavigator(
              date: _selectedDate,
              isToday: isToday,
              onPrevious: () => _moveDay(-1),
              onNext: () => _moveDay(1),
              onPick: _pickDate,
              onToday: isToday
                  ? null
                  : () {
                      setState(() => _selectedDate = today);
                      _reload();
                    },
            ),
            FutureBuilder<int>(
              future: _pendingFuture,
              builder: (context, snapshot) {
                final pending = snapshot.data ?? 0;
                if (pending == 0) return const SizedBox.shrink();
                final pendingColor = syncColor(
                  SyncStatus.pending,
                  brightness: Theme.of(context).brightness,
                );
                return Container(
                  width: double.infinity,
                  color: pendingColor.withValues(alpha: 0.12),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    children: [
                      Icon(Icons.cloud_upload_outlined,
                          size: 18, color: pendingColor),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          pending == 1
                              ? '1 cambio pendiente de sincronizar'
                              : '${pending.humanizedCount()} cambios pendientes de sincronizar',
                          style: TextStyle(
                            color: pendingColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            Expanded(
              child: FutureBuilder<List<DayOccurrence>>(
                future: _future,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text('No se pudieron cargar los cultos del día.'),
                      ),
                    );
                  }
                  final items = snapshot.data ?? const [];
                  if (items.isEmpty) {
                    return _EmptyDay(onOpenAdmin: _openAdmin);
                  }
                  return RefreshIndicator(
                    onRefresh: () async => _reload(),
                    child: ListView.builder(
                      padding: EdgeInsets.only(
                        top: 8,
                        bottom: BottomPadding.of(context, minimum: 8),
                      ),
                      itemCount: items.length,
                      itemBuilder: (context, index) {
                        final item = items[index];
                        return _OccurrenceCard(
                          item: item,
                          onTap: () => _openOccurrence(item),
                        );
                      },
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DateNavigator extends StatelessWidget {
  const _DateNavigator({
    required this.date,
    required this.isToday,
    required this.onPrevious,
    required this.onNext,
    required this.onPick,
    required this.onToday,
  });

  final DateTime date;
  final bool isToday;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onPick;
  final VoidCallback? onToday;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        border: Border(
          bottom: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: 0.5),
          ),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Día anterior',
            onPressed: onPrevious,
            icon: const Icon(Icons.chevron_left),
          ),
          Expanded(
            child: InkWell(
              onTap: onPick,
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Flexible(
                          child: Text(
                            formatLongDateEs(date),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          Icons.calendar_month_outlined,
                          size: 18,
                          color: scheme.primary,
                        ),
                      ],
                    ),
                    if (isToday)
                      Text(
                        'Hoy',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: scheme.primary,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          if (onToday != null)
            TextButton(onPressed: onToday, child: const Text('Hoy')),
          IconButton(
            tooltip: 'Día siguiente',
            onPressed: onNext,
            icon: const Icon(Icons.chevron_right),
          ),
        ],
      ),
    );
  }
}

class _OccurrenceCard extends StatelessWidget {
  const _OccurrenceCard({required this.item, required this.onTap});

  final DayOccurrence item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final record = item.record;
    final leader = item.service.leader;
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.primaryContainer,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      item.occurrence.scheduledTime,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: scheme.onPrimaryContainer,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.service.name,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          (leader == null || leader.isEmpty)
                              ? 'Responsable del culto: sin asignar'
                              : 'Responsable del culto: $leader',
                          style: TextStyle(
                            fontSize: 14,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right, color: scheme.onSurfaceVariant),
                ],
              ),
              const SizedBox(height: 12),
              if (record == null)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: scheme.secondaryContainer,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'Sin registrar · toque para elegir quién cuenta',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: scheme.onSecondaryContainer,
                    ),
                  ),
                )
              else ...[
                Row(
                  children: [
                    Text(
                      'Total: ${record.total.humanizedCount()}',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 10),
                    if (item.recorder != null)
                      Expanded(
                        child: Text(
                          item.supporter == null
                              ? 'Registró: ${item.recorder!.name}'
                              : 'Registró: ${item.recorder!.name} · Apoyo: ${item.supporter!.name}',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                SyncStatusChip(status: record.syncStatus),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyDay extends StatelessWidget {
  const _EmptyDay({required this.onOpenAdmin});

  final VoidCallback onOpenAdmin;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.event_busy_outlined,
              size: 52,
              color: scheme.onSurfaceVariant.withValues(alpha: 0.6),
            ),
            const SizedBox(height: 12),
            const Text(
              'No hay cultos configurados para este día.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text(
              'Administración debe crear los cultos, sus horarios y responsables.',
              textAlign: TextAlign.center,
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: onOpenAdmin,
              icon: const Icon(Icons.admin_panel_settings_outlined),
              label: const Text('Abrir administración'),
            ),
          ],
        ),
      ),
    );
  }
}
