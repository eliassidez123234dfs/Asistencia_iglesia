import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/dates.dart';
import '../../data/models/church_service.dart';
import '../../state/app_state.dart';
import '../widgets/bottom_padding.dart';
import 'service_form_screen.dart';

/// RF-04: listado de cultos configurados.
class AdminServicesScreen extends StatefulWidget {
  const AdminServicesScreen({super.key});

  @override
  State<AdminServicesScreen> createState() => _AdminServicesScreenState();
}

class _AdminServicesScreenState extends State<AdminServicesScreen> {
  List<ChurchService> _services = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await context.read<AppState>().services.listAll();
    if (!mounted) return;
    setState(() {
      _services = list;
      _loading = false;
    });
  }

  Future<void> _openForm([ChurchService? service]) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ServiceFormScreen(service: service),
      ),
    );
    if (mounted) _load();
  }

  String _scheduleText(ChurchService service) {
    if (service.recurrence == Recurrence.none) {
      return '${formatShortDateEs(service.startDate)} · ${service.serviceTime}';
    }
    final days = service.weekdayLabels.join(', ');
    final end = service.endDate;
    return '$days · ${service.serviceTime}'
        '${end == null ? '' : ' · hasta ${formatShortDateEs(end)}'}';
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Cultos')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add),
        label: const Text('Nuevo culto'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _services.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'Aún no hay cultos configurados.\n'
                      'Toque “Nuevo culto” para crear los cultos regulares y '
                      'los servicios especiales.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : ListView.builder(
                  padding: EdgeInsets.only(
                    bottom: BottomPadding.of(context, minimum: 88),
                    top: 8,
                  ),
                  itemCount: _services.length,
                  itemBuilder: (context, index) {
                    final service = _services[index];
                    return Card(
                      child: ListTile(
                        leading: Icon(
                          service.recurrence == Recurrence.weekly
                              ? Icons.repeat
                              : Icons.event,
                          color: service.active
                              ? null
                              : scheme.onSurface.withValues(alpha: 0.38),
                        ),
                        title: Text(
                          service.name,
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: service.active
                                ? null
                                : scheme.onSurface.withValues(alpha: 0.45),
                          ),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_scheduleText(service)),
                            Text(
                              (service.leader == null || service.leader!.isEmpty)
                                  ? 'Responsable: sin asignar'
                                  : 'Responsable: ${service.leader}',
                            ),
                            if (!service.active)
                              const Text(
                                'Inactivo',
                                style: TextStyle(fontWeight: FontWeight.w600),
                              ),
                          ],
                        ),
                        isThreeLine: true,
                        trailing: const Icon(Icons.edit_outlined),
                        onTap: () => _openForm(service),
                      ),
                    );
                  },
                ),
    );
  }
}
