import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../state/app_state.dart';
import 'first_admin_screen.dart';
import 'setup_pin_screen.dart';
import 'start_session_screen.dart';

/// Decide la pantalla inicial: carga, configuración o selección de hermano.
class StartupScreen extends StatelessWidget {
  const StartupScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    if (!state.ready) {
      return const _StartupLoadingView();
    }
    if (!state.hasPin) return const SetupPinScreen();
    if (!state.hasAdmin) return const FirstAdminScreen();
    return const StartSessionScreen();
  }
}

class _StartupLoadingView extends StatelessWidget {
  const _StartupLoadingView();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: SizedBox(
          width: 36,
          height: 36,
          child: CircularProgressIndicator(strokeWidth: 3),
        ),
      ),
    );
  }
}
