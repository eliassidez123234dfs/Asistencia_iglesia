import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app.dart';
import 'core/secure_store_flutter.dart';
import 'data/local/app_database.dart';
import 'state/app_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  ErrorWidget.builder = (details) => Directionality(
        textDirection: TextDirection.ltr,
        child: Container(
          alignment: Alignment.center,
          padding: const EdgeInsets.all(24),
          child: const Text(
            'Algo salió mal',
            textAlign: TextAlign.center,
          ),
        ),
      );
  final state = AppState(
    database: AppDatabase(),
    secureStore: FlutterSecureStore(),
  );
  // Se muestra primero el indicador de carga y la inicialización sigue en
  // segundo plano; al terminar, AppState avisa y aparece la pantalla inicial.
  runApp(
    ChangeNotifierProvider<AppState>.value(
      value: state,
      child: const IglesiaApp(),
    ),
  );
  unawaited(_bootstrap(state));
}

Future<void> _bootstrap(AppState state) async {
  await initializeDateFormatting('es');
  await state.init();
  state.startConnectivityMonitoring();
  // Reintento de pendientes al abrir la app (RF-09).
  unawaited(state.syncIfConfigured());
}
