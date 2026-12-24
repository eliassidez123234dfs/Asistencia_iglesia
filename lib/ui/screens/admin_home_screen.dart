import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/numbers.dart';
import '../../state/app_state.dart';
import '../widgets/bottom_padding.dart';
import 'admin_audit_screen.dart';
import 'admin_operators_screen.dart';
import 'admin_reports_screen.dart';
import 'admin_security_screen.dart';
import 'admin_services_screen.dart';
import 'admin_sync_screen.dart';

/// Menú de administración (requiere haber pasado por el PIN).
class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  int _pending = 0;

  @override
  void initState() {
    super.initState();
    _loadPending();
  }

  Future<void> _loadPending() async {
    final count = await context.read<AppState>().outbox.pendingCount();
    if (!mounted) return;
    setState(() => _pending = count);
  }

  Future<void> _open(Widget screen) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => screen),
    );
    if (mounted) _loadPending();
  }

  @override
  Widget build(BuildContext context) {
    final tiles = <_MenuEntry>[
      _MenuEntry(
        icon: Icons.people_outline,
        title: 'Hermanos de recepción',
        subtitle: 'Agregar, editar o desactivar personas',
        builder: () => const AdminOperatorsScreen(),
      ),
      _MenuEntry(
        icon: Icons.church_outlined,
        title: 'Cultos',
        subtitle: 'Cultos regulares y servicios especiales',
        builder: () => const AdminServicesScreen(),
      ),
      _MenuEntry(
        icon: Icons.bar_chart_outlined,
        title: 'Informes',
        subtitle: 'Conteos por fecha, periodo y culto',
        builder: () => const AdminReportsScreen(),
      ),
      _MenuEntry(
        icon: Icons.history,
        title: 'Historial y auditoría',
        subtitle: 'Registros, correcciones y acciones administrativas',
        builder: () => const AdminAuditScreen(),
      ),
      _MenuEntry(
        icon: Icons.cloud_outlined,
        title: 'Sincronización',
        subtitle: 'Estado de pendientes y configuración de Supabase',
        builder: () => const AdminSyncScreen(),
      ),
      _MenuEntry(
        icon: Icons.lock_outline,
        title: 'Seguridad',
        subtitle: 'Cambiar PIN y código de recuperación',
        builder: () => const AdminSecurityScreen(),
      ),
    ];

    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Administración')),
      body: ListView(
        padding: EdgeInsets.only(
          top: 12,
          bottom: BottomPadding.of(context, minimum: 12),
        ),
        children: [
          if (_pending > 0)
            Container(
              margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: scheme.secondaryContainer,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: scheme.secondary),
              ),
              child: Row(
                children: [
                  Icon(Icons.cloud_upload_outlined,
                      color: scheme.onSecondaryContainer),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _pending == 1
                          ? '1 cambio guardado en el dispositivo, pendiente de sincronizar.'
                          : '${_pending.humanizedCount()} cambios guardados en el dispositivo, pendientes de sincronizar.',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: scheme.onSecondaryContainer,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          for (final entry in tiles)
            Card(
              child: ListTile(
                leading: Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(entry.icon, color: scheme.onPrimaryContainer),
                ),
                title: Text(
                  entry.title,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(entry.subtitle),
                trailing: Icon(Icons.chevron_right,
                    color: scheme.onSurfaceVariant),
                onTap: () => _open(entry.builder()),
              ),
            ),
        ],
      ),
    );
  }
}

class _MenuEntry {
  const _MenuEntry({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.builder,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget Function() builder;
}
