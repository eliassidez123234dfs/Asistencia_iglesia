import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'core/secure_store_flutter.dart';
import 'data/local/app_database.dart';
import 'state/app_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final state = AppState(
    database: AppDatabase(),
    secureStore: FlutterSecureStore(),
  );
  await state.init();
  state.startConnectivityMonitoring();
  // Reintento de pendientes al abrir la app (RF-09).
  unawaited(state.syncIfConfigured());
  runApp(
    ChangeNotifierProvider<AppState>.value(
      value: state,
      child: const IglesiaApp(),
    ),
  );
}
