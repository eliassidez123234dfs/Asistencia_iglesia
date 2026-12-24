import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../data/repositories/settings_repository.dart';
import '../../state/app_state.dart';
import '../widgets/bottom_padding.dart';
import 'start_session_screen.dart';

/// Muestra el código de recuperación una sola vez (RF-01, RF-02).
class RecoveryCodeScreen extends StatefulWidget {
  const RecoveryCodeScreen({
    super.key,
    required this.code,
    this.firstRun = false,
    this.title = 'Código de recuperación',
  });

  final String code;
  final bool firstRun;
  final String title;

  @override
  State<RecoveryCodeScreen> createState() => _RecoveryCodeScreenState();
}

class _RecoveryCodeScreenState extends State<RecoveryCodeScreen> {
  bool _acknowledged = false;

  Future<void> _continue() async {
    final state = context.read<AppState>();
    await state.settings.setBool(SettingsRepository.recoveryAcknowledgedKey, true);
    if (!mounted) return;
    if (widget.firstRun) {
      state.endSession();
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => const StartSessionScreen()),
        (_) => false,
      );
    } else {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        automaticallyImplyLeading: !widget.firstRun,
      ),
      body: SafeArea(top: true, left: true, right: true, bottom: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.all(20).copyWith(
            bottom: BottomPadding.of(context, minimum: 20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.key_outlined, size: 52),
              const SizedBox(height: 12),
              const Text(
                'Guarde este código fuera del teléfono',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              const Text(
                'Si olvida el PIN, este código le permitirá crear uno nuevo. '
                'Escríbalo en papel o guárdelo en un lugar seguro. '
                'No es posible verlo de nuevo más adelante.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: SelectableText(
                  widget.code,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 2,
                    fontFamily: 'monospace',
                  ),
                ),
              ),
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: widget.code));
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Código copiado')),
                  );
                },
                icon: const Icon(Icons.copy),
                label: const Text('Copiar código'),
              ),
              const SizedBox(height: 8),
              Card(
                margin: EdgeInsets.zero,
                child: CheckboxListTile(
                  value: _acknowledged,
                  onChanged: (v) => setState(() => _acknowledged = v ?? false),
                  title: const Text(
                    'Guardé el código en un lugar seguro fuera del teléfono',
                  ),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _acknowledged ? _continue : null,
                child: const Text('Continuar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
