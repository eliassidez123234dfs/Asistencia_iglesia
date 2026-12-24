import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/models/operator.dart';
import '../../state/app_state.dart';
import '../widgets/bottom_padding.dart';

/// RF-03: mantener la lista de hermanos que pueden registrar asistencia.
class AdminOperatorsScreen extends StatefulWidget {
  const AdminOperatorsScreen({super.key});

  @override
  State<AdminOperatorsScreen> createState() => _AdminOperatorsScreenState();
}

class _AdminOperatorsScreenState extends State<AdminOperatorsScreen> {
  static const String _actor = 'Administración';

  List<Operator> _operators = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await context.read<AppState>().operators.listAll();
    if (!mounted) return;
    setState(() {
      _operators = list;
      _loading = false;
    });
  }

  Future<String?> _askName({String? initial}) async {
    final controller = TextEditingController(text: initial ?? '');
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(initial == null ? 'Agregar hermano' : 'Editar nombre'),
          content: TextField(
            controller: controller,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'Nombre completo'),
            onSubmitted: (value) {
              if (value.trim().isNotEmpty) {
                Navigator.of(dialogContext).pop(value.trim());
              }
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(80, 44)),
              onPressed: () {
                final value = controller.text.trim();
                if (value.isNotEmpty) {
                  Navigator.of(dialogContext).pop(value);
                }
              },
              child: const Text('Guardar'),
            ),
          ],
        );
      },
    );
    controller.dispose();
    return result;
  }

  Future<void> _add() async {
    final name = await _askName();
    if (name == null || !mounted) return;
    await context.read<AppState>().operators.create(name: name, actor: _actor);
    await _load();
  }

  Future<void> _edit(Operator operator) async {
    final name = await _askName(initial: operator.name);
    if (name == null || !mounted) return;
    await context.read<AppState>().operators.rename(
          id: operator.id,
          name: name,
          actor: _actor,
        );
    await _load();
  }

  int get _activeAdminCount =>
      _operators.where((person) => person.active && person.isAdmin).length;

  Future<void> _toggleAdmin(Operator person) async {
    final makingAdmin = !person.isAdmin;
    if (!makingAdmin && person.active && _activeAdminCount <= 1) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Debe existir al menos un administrador activo.'),
        ),
      );
      return;
    }
    await context.read<AppState>().operators.setAdmin(
          id: person.id,
          isAdmin: makingAdmin,
          actor: _actor,
        );
    await _load();
  }

  Future<void> _toggle(Operator operator) async {
    final activating = !operator.active;
    if (!activating && operator.isAdmin && _activeAdminCount <= 1) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'No puede desactivar al último administrador activo.',
          ),
        ),
      );
      return;
    }
    if (!activating) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Desactivar hermano'),
          content: Text(
            '${operator.name} dejará de aparecer en recepción. '
            'Sus registros históricos se conservan.',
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
    await context.read<AppState>().operators.setActive(
          id: operator.id,
          active: activating,
          actor: _actor,
        );
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Hermanos de recepción'),
        actions: [
          IconButton(
            tooltip: 'Cómo funciona el administrador',
            onPressed: () => showDialog<void>(
              context: context,
              builder: (dialogContext) => AlertDialog(
                title: const Text('Administrador'),
                content: const Text(
                  'Los hermanos marcados como administrador pedirán su PIN al '
                  'elegir su nombre al iniciar la sesión. Solo ellos verán el '
                  'acceso a administración.',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    child: const Text('Entendido'),
                  ),
                ],
              ),
            ),
            icon: const Icon(Icons.help_outline),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _add,
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Agregar'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _operators.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'Aún no hay hermanos registrados.\n'
                      'Toque “Agregar” para crear la lista de recepción.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : ListView.builder(
                  padding: EdgeInsets.only(
                    bottom: BottomPadding.of(context, minimum: 88),
                    top: 8,
                  ),
                  itemCount: _operators.length,
                  itemBuilder: (context, index) {
                    final person = _operators[index];
                    return Card(
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: person.isAdmin
                              ? scheme.tertiaryContainer
                              : null,
                          foregroundColor: person.isAdmin
                              ? scheme.onTertiaryContainer
                              : null,
                          child: Text(
                            person.name.isEmpty
                                ? '?'
                                : person.name.characters.first.toUpperCase(),
                          ),
                        ),
                        title: Text(
                          person.name,
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: person.active
                              ? null
                              : scheme.onSurface.withValues(alpha: 0.45),
                          ),
                        ),
                        subtitle: Wrap(
                          spacing: 6,
                          children: [
                            Text(
                              person.active
                                  ? 'Activo'
                                  : 'Inactivo (no aparece en recepción)',
                            ),
                            if (person.isAdmin)
                              Text(
                                '· Administrador',
                                style: TextStyle(
                                  color: scheme.tertiary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                          ],
                        ),
                        onTap: () => _edit(person),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: person.isAdmin
                                  ? 'Quitar administrador'
                                  : 'Hacer administrador',
                              onPressed: () => _toggleAdmin(person),
                              icon: Icon(
                                person.isAdmin
                                    ? Icons.admin_panel_settings
                                    : Icons.admin_panel_settings_outlined,
                                color: person.isAdmin ? scheme.tertiary : null,
                              ),
                            ),
                            Switch(
                              value: person.active,
                              onChanged: (_) => _toggle(person),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
