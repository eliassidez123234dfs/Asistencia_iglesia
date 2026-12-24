import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../state/app_state.dart';
import '../widgets/bottom_padding.dart';
import 'admin_home_screen.dart';
import 'recovery_code_screen.dart';

/// RF-02: acceso a administración con PIN o código de recuperación.
class AdminGateScreen extends StatefulWidget {
  const AdminGateScreen({super.key});

  @override
  State<AdminGateScreen> createState() => _AdminGateScreenState();
}

class _AdminGateScreenState extends State<AdminGateScreen> {
  final _pin = TextEditingController();
  final _code = TextEditingController();
  final _newPin = TextEditingController();
  final _confirmNewPin = TextEditingController();
  bool _recovering = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _pin.dispose();
    _code.dispose();
    _newPin.dispose();
    _confirmNewPin.dispose();
    super.dispose();
  }

  Future<void> _unlock() async {
    final pin = _pin.text.trim();
    if (pin.isEmpty) {
      setState(() => _error = 'Ingrese el PIN.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final state = context.read<AppState>();
    final ok = await state.security.verifyPin(pin);
    if (!mounted) return;
    if (ok) {
      _goToAdmin();
    } else {
      setState(() {
        _busy = false;
        _error = 'PIN incorrecto. Intente de nuevo.';
      });
    }
  }

  Future<void> _recover() async {
    final newPin = _newPin.text.trim();
    if (!RegExp(r'^\d{4,6}$').hasMatch(newPin)) {
      setState(() => _error = 'El PIN nuevo debe tener entre 4 y 6 dígitos.');
      return;
    }
    if (newPin != _confirmNewPin.text.trim()) {
      setState(() => _error = 'Los dos PIN no coinciden.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final state = context.read<AppState>();
    final newCode = await state.security.recover(
      recoveryCode: _code.text,
      newPin: newPin,
    );
    if (!mounted) return;
    if (newCode == null) {
      setState(() {
        _busy = false;
        _error = 'Código de recuperación incorrecto.';
      });
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute<bool>(
        builder: (_) => RecoveryCodeScreen(
          code: newCode,
          title: 'Nuevo código de recuperación',
        ),
      ),
    );
    if (!mounted) return;
    _goToAdmin();
  }

  void _goToAdmin() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const AdminHomeScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Administración')),
      body: SafeArea(top: true, left: true, right: true, bottom: false,
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: EdgeInsets.all(20).copyWith(
            bottom: BottomPadding.of(context, minimum: 20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Icon(Icons.lock_outline, size: 52, color: theme.colorScheme.primary),
              const SizedBox(height: 12),
              if (!_recovering) ...[
                const Text(
                  'Ingrese el PIN de administración',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _pin,
                  keyboardType: TextInputType.number,
                  obscureText: true,
                  maxLength: 6,
                  autofocus: true,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    labelText: 'PIN',
                    prefixIcon: Icon(Icons.pin_outlined),
                  ),
                  onSubmitted: (_) => _unlock(),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    _error!,
                    style: TextStyle(color: theme.colorScheme.error),
                    textAlign: TextAlign.center,
                  ),
                ],
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: _busy ? null : _unlock,
                  icon: const Icon(Icons.lock_open),
                  label: const Text('Entrar'),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => setState(() {
                    _recovering = true;
                    _error = null;
                  }),
                  child: const Text('Olvidé mi PIN'),
                ),
              ] else ...[
                const Text(
                  'Recuperar acceso',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Ingrese el código de recuperación que guardó fuera del '
                  'teléfono y defina un PIN nuevo. Se generará un código nuevo.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _code,
                  textInputAction: TextInputAction.next,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    labelText: 'Código de recuperación',
                    hintText: 'XXXX-XXXX-XXXX',
                    prefixIcon: Icon(Icons.key_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _newPin,
                  textInputAction: TextInputAction.next,
                  keyboardType: TextInputType.number,
                  obscureText: true,
                  maxLength: 6,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    labelText: 'PIN nuevo (4 a 6 dígitos)',
                    prefixIcon: Icon(Icons.pin_outlined),
                  ),
                ),
                TextField(
                  controller: _confirmNewPin,
                  textInputAction: TextInputAction.done,
                  keyboardType: TextInputType.number,
                  obscureText: true,
                  maxLength: 6,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    labelText: 'Confirmar PIN nuevo',
                    prefixIcon: Icon(Icons.pin_outlined),
                  ),
                  onSubmitted: (_) => _recover(),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    _error!,
                    style: TextStyle(color: theme.colorScheme.error),
                    textAlign: TextAlign.center,
                  ),
                ],
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: _busy ? null : _recover,
                  icon: const Icon(Icons.key),
                  label: const Text('Recuperar y crear PIN nuevo'),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => setState(() {
                    _recovering = false;
                    _error = null;
                  }),
                  child: const Text('Volver al PIN'),
                ),
              ],
              const SizedBox(height: 20),
              Card(
                margin: EdgeInsets.zero,
                child: ExpansionTile(
                  leading: const Icon(Icons.help_outline),
                  title: const Text('No tengo PIN ni código de recuperación'),
                  children: const [
                    Padding(
                      padding: EdgeInsets.fromLTRB(16, 0, 16, 16),
                      child: Text(
                        'Por seguridad, la aplicación no borra ni restablece los '
                        'datos automáticamente. Sus registros de asistencia se '
                        'conservan intactos.\n\n'
                        'Contacte al dueño o responsable del sistema para '
                        'recuperar el acceso.',
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
