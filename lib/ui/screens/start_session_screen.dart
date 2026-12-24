import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/strings.dart';
import '../../data/models/operator.dart';
import '../../state/app_state.dart';
import '../widgets/blur_backdrop.dart';
import '../widgets/bottom_padding.dart';
import '../widgets/operator_dropdown.dart';
import 'admin_unlock_screen.dart';
import 'first_admin_screen.dart';
import 'reception_screen.dart';

/// Pantalla inicial de sesión: el hermano elige su nombre.
class StartSessionScreen extends StatefulWidget {
  const StartSessionScreen({super.key});

  @override
  State<StartSessionScreen> createState() => _StartSessionScreenState();
}

class _StartSessionScreenState extends State<StartSessionScreen> {
  List<Operator> _operators = const [];
  bool _loading = true;
  String? _selectedId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await context.read<AppState>().operators.listActive();
    if (!mounted) return;
    setState(() {
      _operators = list;
      _loading = false;
    });
  }

  Operator? get _selectedOperator {
    for (final person in _operators) {
      if (person.id == _selectedId) return person;
    }
    return null;
  }

  void _select(Operator person) {
    if (person.isAdmin) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => AdminUnlockScreen(operator: person),
        ),
      );
      return;
    }
    context.read<AppState>().startSession(person);
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const ReceptionScreen()),
    );
  }

  void _openFirstAdmin() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const FirstAdminScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final foreground = scheme.onPrimary;
    final useSelect = _operators.length >= operatorSelectThreshold;
    final selected = _selectedOperator;
    return Scaffold(
      body: BlurBackdrop(
        child: SafeArea(
          child: _loading
              ? Center(
                  child: CircularProgressIndicator(color: foreground),
                )
              : SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    20,
                    32,
                    20,
                    BottomPadding.of(context, minimum: 24),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 78,
                          height: 78,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.45),
                            ),
                          ),
                          child: Icon(
                            Icons.church_outlined,
                            size: 40,
                            color: foreground,
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        'Asistencia de Cultos',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          color: foreground,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '¿Quién va a registrar la asistencia hoy?',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: foreground.withValues(alpha: 0.9),
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 26),
                      if (_operators.isEmpty)
                        GlassCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                'No hay hermanos activos todavía.',
                                textAlign: TextAlign.center,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Cree el perfil del administrador para empezar a configurar la aplicación.',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: scheme.onSurfaceVariant),
                              ),
                              const SizedBox(height: 14),
                              FilledButton.icon(
                                onPressed: _openFirstAdmin,
                                icon: const Icon(Icons.person_add_alt_1),
                                label: const Text('Crear administrador'),
                              ),
                            ],
                          ),
                        )
                      else if (useSelect)
                        GlassCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              OperatorDropdown(
                                operators: _operators,
                                value: _selectedId,
                                label: 'Elige tu nombre',
                                keyPrefix: 'session_',
                                onChanged: (id) {
                                  if (id != null) {
                                    setState(() => _selectedId = id);
                                  }
                                },
                              ),
                              if (selected?.isAdmin ?? false) ...[
                                const SizedBox(height: 10),
                                Text(
                                  'Al continuar se pedirá tu PIN de administrador.',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 14),
                              FilledButton.icon(
                                onPressed: selected == null
                                    ? null
                                    : () => _select(selected),
                                icon: Icon(
                                  (selected?.isAdmin ?? false)
                                      ? Icons.lock_open_outlined
                                      : Icons.arrow_forward,
                                ),
                                label: const Text('Continuar'),
                              ),
                            ],
                          ),
                        )
                      else
                        for (final person in _operators)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _PersonGlassCard(
                              person: person,
                              onTap: () => _select(person),
                            ),
                          ),
                      if (_operators.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.info_outline,
                              size: 16,
                              color: foreground.withValues(alpha: 0.85),
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                'El administrador deberá ingresar su PIN para entrar.',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: foreground.withValues(alpha: 0.85),
                                ),
                              ),
                            ),
                          ],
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

class _PersonGlassCard extends StatelessWidget {
  const _PersonGlassCard({required this.person, required this.onTap});

  final Operator person;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final name = person.name.isUsable ? person.name : 'Sin nombre';
    final initial = name.trim().isEmpty
        ? '?'
        : name.trim().characters.first.toUpperCase();
    return GlassCard(
      padding: EdgeInsets.zero,
      radius: 20,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: person.isAdmin
                    ? scheme.tertiaryContainer
                    : scheme.primaryContainer,
                foregroundColor: person.isAdmin
                    ? scheme.onTertiaryContainer
                    : scheme.onPrimaryContainer,
                child: Text(
                  initial,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (person.isAdmin) ...[
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: scheme.tertiaryContainer,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.lock_outline,
                              size: 12,
                              color: scheme.onTertiaryContainer,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Administrador',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: scheme.onTertiaryContainer,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ] else
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          'Recepción',
                          style: TextStyle(
                            fontSize: 13,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Icon(
                person.isAdmin
                    ? Icons.lock_open_outlined
                    : Icons.arrow_forward_ios_rounded,
                size: person.isAdmin ? 22 : 16,
                color: scheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
