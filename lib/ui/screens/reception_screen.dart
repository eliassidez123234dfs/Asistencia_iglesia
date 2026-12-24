import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/dates.dart';
import '../../core/numbers.dart';
import '../../core/strings.dart';
import '../../domain/attendance_views.dart';
import '../../domain/sync_status.dart';
import '../../state/app_state.dart';
import '../theme.dart';
import '../widgets/bottom_padding.dart';
import '../widgets/date_picker_sheet.dart';
import '../widgets/flow_steps.dart';
import '../widgets/sync_status_chip.dart';
import 'admin_home_screen.dart';
import 'person_selection_screen.dart';
import 'start_session_screen.dart';

/// Pantalla principal: cultos del día con la sesión del hermano elegido.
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
    final picked = await showIntuitiveDatePicker(
      context,
      initialDate: _selectedDate,
      title: 'Seleccionar fecha de cultos',
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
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
    final state = context.read<AppState>();
    if (!state.canManage) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const AdminHomeScreen()),
    );
    if (mounted) {
      context.read<AppState>().refreshSecurity();
      _reload();
    }
  }

  Future<void> _changeUser() async {
    final state = context.read<AppState>();
    state.endSession();
    if (!mounted) return;
    await Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const StartSessionScreen()),
      (_) => false,
    );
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
    final state = context.watch<AppState>();
    final session = state.sessionOperator;
    final canManage = state.canManage;
    final scheme = Theme.of(context).colorScheme;
    final initial = (session?.name.isUsable ?? false)
        ? session!.name.trim().characters.first.toUpperCase()
        : '?';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Asistencia de cultos'),
        actions: [
          if (canManage)
            IconButton(
              tooltip: 'Administración',
              onPressed: _openAdmin,
              icon: const Icon(Icons.admin_panel_settings_outlined),
            ),
          PopupMenuButton<String>(
            tooltip: 'Sesión',
            icon: CircleAvatar(
              radius: 16,
              backgroundColor: scheme.primaryContainer,
              foregroundColor: scheme.onPrimaryContainer,
              child: Text(
                initial,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            onSelected: (value) {
              if (value == 'admin') {
                _openAdmin();
              } else if (value == 'switch') {
                _changeUser();
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem<String>(
                enabled: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      session?.name ?? 'Sin sesión',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      (session?.isAdmin ?? false)
                          ? (canManage ? 'Administrador' : 'Administrador (bloqueado)')
                          : 'Recepción',
                      style: TextStyle(
                        fontSize: 12,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const PopupMenuDivider(),
              if (canManage)
                const PopupMenuItem<String>(
                  value: 'admin',
                  child: Row(
                    children: [
                      Icon(Icons.admin_panel_settings_outlined, size: 20),
                      SizedBox(width: 8),
                      Text('Administración'),
                    ],
                  ),
                ),
              const PopupMenuItem<String>(
                value: 'switch',
                child: Row(
                  children: [
                    Icon(Icons.swap_horiz, size: 20),
                    SizedBox(width: 8),
                    Text('Cambiar de hermano'),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              scheme.surface,
              scheme.primaryContainer.withValues(alpha: 0.18),
            ],
          ),
        ),
        child: SafeArea(
          top: true,
          left: true,
          right: true,
          bottom: false,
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
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.cloud_upload_outlined,
                          size: 18,
                          color: pendingColor,
                        ),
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
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text(
                                'No se pudieron cargar los cultos del día.',
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 12),
                              OutlinedButton.icon(
                                onPressed: _reload,
                                icon: const Icon(Icons.refresh),
                                label: const Text('Reintentar'),
                              ),
                            ],
                          ),
                        ),
                      );
                    }
                    final items = snapshot.data ?? const <DayOccurrence>[];
                    if (items.isEmpty) {
                      return ListView(
                        padding: EdgeInsets.fromLTRB(
                          16,
                          16,
                          16,
                          BottomPadding.of(context, minimum: 16),
                        ),
                        children: [
                          const _DaySummary(items: []),
                          const SizedBox(height: 16),
                          _EmptyDay(
                            onOpenAdmin: canManage ? _openAdmin : null,
                          ),
                        ],
                      );
                    }
                    return RefreshIndicator(
                      onRefresh: () async => _reload(),
                      child: ListView(
                        padding: EdgeInsets.fromLTRB(
                          16,
                          14,
                          16,
                          BottomPadding.of(context, minimum: 20),
                        ),
                        children: [
                          _DaySummary(items: items),
                          const SizedBox(height: 18),
                          Row(
                            children: [
                              Text(
                                'Cultos del día',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w800),
                              ),
                              const Spacer(),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: scheme.primaryContainer,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  items.length == 1
                                      ? '1 culto'
                                      : '${items.length} cultos',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: scheme.onPrimaryContainer,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          for (final item in items)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: _OccurrenceCard(
                                item: item,
                                onTap: () => _openOccurrence(item),
                              ),
                            ),
                          const SizedBox(height: 4),
                          _DayFooter(items: items),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DaySummary extends StatelessWidget {
  const _DaySummary({required this.items});

  final List<DayOccurrence> items;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final foreground = scheme.onPrimary;
    final total = items.length;
    final registered = items.where((item) => item.hasRecord).length;
    final attendance = items.fold<int>(
      0,
      (sum, item) => sum + (item.record?.total ?? 0),
    );
    final allDone = total > 0 && registered == total;
    final end = Color.lerp(scheme.primary, scheme.tertiary, 0.75)!;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [scheme.primary, end],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: scheme.primary.withValues(alpha: 0.28),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.calendar_today_outlined,
                  size: 20,
                  color: foreground,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Resumen del día',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: foreground,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      allDone
                          ? Icons.check_circle_outline
                          : Icons.pending_actions_outlined,
                      size: 14,
                      color: foreground,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      allDone ? 'Completo' : '$registered/$total registrados',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: foreground,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _SummaryMetric(
                  label: 'Cultos',
                  value: total.humanizedCount(),
                  color: foreground,
                ),
              ),
              Expanded(
                child: _SummaryMetric(
                  label: 'Registrados',
                  value: registered.humanizedCount(),
                  color: foreground,
                ),
              ),
              Expanded(
                child: _SummaryMetric(
                  label: 'Asistentes',
                  value: attendance.humanizedCount(),
                  color: foreground,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: total == 0 ? 0 : registered / total,
              minHeight: 6,
              backgroundColor: Colors.white.withValues(alpha: 0.2),
              valueColor: AlwaysStoppedAnimation<Color>(foreground),
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryMetric extends StatelessWidget {
  const _SummaryMetric({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            color: color.withValues(alpha: 0.85),
          ),
        ),
      ],
    );
  }
}

class _DayFooter extends StatelessWidget {
  const _DayFooter({required this.items});

  final List<DayOccurrence> items;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final pendingCount = items.where((item) => !item.hasRecord).length;
    final allDone = items.isNotEmpty && pendingCount == 0;
    final title = allDone
        ? 'Asistencia del día completa'
        : pendingCount == 1
            ? 'Falta 1 culto por registrar'
            : 'Faltan $pendingCount cultos por registrar';
    final subtitle = allDone
        ? 'Todos los cultos de esta fecha ya tienen su conteo guardado.'
        : 'Toca un culto, confirma la persona y elige si tiene hermano de apoyo.';
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: allDone
            ? scheme.primaryContainer.withValues(alpha: 0.55)
            : scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: allDone
              ? scheme.primary.withValues(alpha: 0.35)
              : scheme.outlineVariant.withValues(alpha: 0.6),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: allDone
                  ? scheme.primary.withValues(alpha: 0.14)
                  : scheme.secondaryContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              allDone ? Icons.task_alt : Icons.touch_app_outlined,
              size: 21,
              color: allDone ? scheme.primary : scheme.onSecondaryContainer,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: scheme.onSurfaceVariant,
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
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        child: Row(
          children: [
            IconButton.filledTonal(
              tooltip: 'Día anterior',
              onPressed: onPrevious,
              icon: const Icon(Icons.chevron_left),
              style: IconButton.styleFrom(
                minimumSize: const Size(42, 42),
                padding: EdgeInsets.zero,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Material(
                color: scheme.surfaceContainerLowest,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(
                    color: scheme.primary.withValues(alpha: 0.35),
                  ),
                ),
                child: InkWell(
                  onTap: onPick,
                  borderRadius: BorderRadius.circular(14),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 7,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.calendar_month_outlined,
                          size: 20,
                          color: scheme.primary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                formatLongDateEs(date),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 14.5,
                                  height: 1.15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                isToday
                                    ? 'Hoy · toca para cambiar la fecha'
                                    : 'Toca para cambiar la fecha',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: scheme.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.expand_more,
                          size: 20,
                          color: scheme.onSurfaceVariant,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (onToday != null) ...[
              const SizedBox(width: 6),
              TextButton(
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, 42),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                onPressed: onToday,
                child: const Text('Hoy'),
              ),
            ],
            const SizedBox(width: 4),
            IconButton.filledTonal(
              tooltip: 'Día siguiente',
              onPressed: onNext,
              icon: const Icon(Icons.chevron_right),
              style: IconButton.styleFrom(
                minimumSize: const Size(42, 42),
                padding: EdgeInsets.zero,
              ),
            ),
          ],
        ),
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
      margin: EdgeInsets.zero,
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

  final VoidCallback? onOpenAdmin;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.6),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: scheme.primaryContainer.withValues(alpha: 0.6),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.event_busy_outlined,
              size: 32,
              color: scheme.primary,
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'No hay cultos configurados para este día.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Text(
            onOpenAdmin != null
                ? 'Cree un culto en administración para empezar a registrar la asistencia.'
                : 'Pide al administrador que configure los cultos para este día.',
            textAlign: TextAlign.center,
            style: TextStyle(color: scheme.onSurfaceVariant),
          ),
          if (onOpenAdmin != null) ...[
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: onOpenAdmin,
              icon: const Icon(Icons.admin_panel_settings_outlined),
              label: const Text('Crear culto'),
            ),
          ],
        ],
      ),
    );
  }
}
