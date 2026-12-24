import 'package:app_iglesia/app.dart';
import 'package:app_iglesia/core/security.dart';
import 'package:app_iglesia/data/local/app_database.dart';
import 'package:app_iglesia/state/app_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('es');
    sqfliteFfiInit();
  });

  Future<AppState> buildState() async {
    final state = AppState(
      database: AppDatabase(
        factory: databaseFactoryFfi,
        path: inMemoryDatabasePath,
      ),
      secureStore: MemorySecureStore(),
    );
    await state.init();
    return state;
  }

  testWidgets('primera ejecución pide crear el PIN', (tester) async {
    late AppState state;
    await tester.runAsync(() async {
      state = await buildState();
    });
    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: const IglesiaApp(),
      ),
    );
    await tester.pump();
    expect(find.text('Cree el PIN de administración'), findsOneWidget);
  });

  testWidgets('recepción sin cultos muestra mensaje en español', (tester) async {
    late AppState state;
    await tester.runAsync(() async {
      state = await buildState();
      await state.security.configurePin('1234');
      await state.refreshSecurity();
    });
    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: const IglesiaApp(),
      ),
    );
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
    }
    expect(find.text('Asistencia de cultos'), findsOneWidget);
    expect(
      find.text('No hay cultos configurados para este día.'),
      findsOneWidget,
    );
  });
}
