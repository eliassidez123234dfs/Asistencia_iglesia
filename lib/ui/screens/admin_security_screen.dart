import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../data/repositories/security_repository.dart';
import '../../state/app_state.dart';
import 'recovery_code_screen.dart';
import '../widgets/bottom_padding.dart';
import '../widgets/version_indicator.dart';

/// RF-02: cambiar PIN y regenerar el código de recuperación.
class AdminSecurityScreen extends StatefulWidget {
  const AdminSecurityScreen({super.key});

  @override
  State<AdminSecurityScreen> createState() => _AdminSecurityScreenState();
}

class _AdminSecurityScreenState extends State<AdminSecurityScreen> {
  final _current = TextEditingController();
  final _newPin = TextEditingController();
  final _confirm = TextEditingController();
  String? _message;
  bool _isError = false;
  bool _busy = false;

  @override
  void dispose() {
    _current.dispose();
    _newPin.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _changePin() async {
    final newPin = _newPin.text.trim();
    if (!SecurityRepository.isValidPin(newPin)) {
      setState(() {
        _isError = true;
        _message = 'El PIN nuevo debe tener entre 4 y 6 dígitos.';
      });
      return;
    }
    if (newPin != _confirm.text.trim()) {
      setState(() {
        _isError = true;
        _message = 'Los dos PIN nuevos no coinciden.';
      });
      return;
    }
    setState(() => _busy = true);
    final security = context.read<AppState>().security;
    final ok = await security.changePin(
      currentPin: _current.text.trim(),
      newPin: newPin,
    );
    if (!mounted) return;
    setState(() {
      _busy = false;
      _isError = !ok;
      _message = ok
          ? 'PIN actualizado correctamente.'
          : 'El PIN actual no es correcto.';
      if (ok) {
        _current.clear();
        _newPin.clear();
        _confirm.clear();
      }
    });
  }

  Future<void> _regenerate() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Generar código nuevo'),
        content: const Text(
          'El código de recuperación anterior dejará de funcionar. '
          'El código nuevo se mostrará una sola vez.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(80, 44)),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Generar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final code = await context.read<AppState>().security.regenerateRecoveryCode();
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<bool>(
        builder: (_) => RecoveryCodeScreen(
          code: code,
          title: 'Nuevo código de recuperación',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Seguridad')),
      body: SafeArea(top: true, left: true, right: true, bottom: false,
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: EdgeInsets.all(16).copyWith(
            bottom: BottomPadding.of(context, minimum: 16),
          ),
          children: [
            const Text(
              'Cambiar el PIN',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _current,
              textInputAction: TextInputAction.next,
              keyboardType: TextInputType.number,
              obscureText: true,
              maxLength: 6,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(labelText: 'PIN actual'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _newPin,
              textInputAction: TextInputAction.next,
              keyboardType: TextInputType.number,
              obscureText: true,
              maxLength: 6,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                labelText: 'PIN nuevo (4 a 6 dígitos)',
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _confirm,
              textInputAction: TextInputAction.done,
              keyboardType: TextInputType.number,
              obscureText: true,
              maxLength: 6,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(labelText: 'Confirmar PIN nuevo'),
              onSubmitted: (_) => _changePin(),
            ),
            if (_message != null) ...[
              const SizedBox(height: 8),
              Text(
                _message!,
                style: TextStyle(
                  color: _isError
                      ? theme.colorScheme.error
                      : theme.colorScheme.primary,
                ),
                textAlign: TextAlign.center,
              ),
            ],
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _busy ? null : _changePin,
              icon: const Icon(Icons.lock_reset),
              label: const Text('Cambiar PIN'),
            ),
            const SizedBox(height: 24),
            const Divider(),
            const SizedBox(height: 8),
            const Text(
              'Código de recuperación',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 6),
            const Text(
              'El código original se mostró una sola vez al configurar el PIN. '
              'Si desea reemplazarlo, genere uno nuevo y guárdelo fuera del teléfono.',
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _regenerate,
              icon: const Icon(Icons.key_outlined),
              label: const Text('Generar código nuevo'),
            ),
            const SizedBox(height: 20),
            const Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: EdgeInsets.all(14),
                child: Text(
                  'Si se pierden el PIN y el código, la aplicación no borra ni '
                  'restablece los datos automáticamente. Contacte al dueño o '
                  'responsable del sistema para recuperar el acceso.',
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Center(child: VersionIndicator()),
          ],
        ),
      ),
    );
  }
}
