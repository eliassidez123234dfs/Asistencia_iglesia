import 'package:app_iglesia/app.dart';
import 'package:app_iglesia/core/security.dart';
import 'package:app_iglesia/data/local/app_database.dart';
import 'package:app_iglesia/state/app_state.dart';
import 'package:app_iglesia/ui/screens/reception_screen.dart';
import 'package:app_iglesia/ui/widgets/counter_stepper.dart';
import 'package:material_ui/material_ui.dart';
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
      final admin = await state.operators.create(
        name: 'Jhon Jairo',
        isAdmin: true,
        actor: 'Administración',
      );
      await state.refreshSecurity();
      state.startSession(admin, adminVerified: true);
    });
    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: const MaterialApp(home: ReceptionScreen()),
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

  testWidgets('al elegir un hermano común inicia sesión sin PIN', (tester) async {
    late AppState state;
    await tester.runAsync(() async {
      state = await buildState();
      await state.security.configurePin('1234');
      await state.operators.create(
        name: 'Marta',
        isAdmin: true,
        actor: 'Administración',
      );
      await state.operators.create(
        name: 'Ana',
        actor: 'Administración',
      );
      await state.refreshSecurity();
    });
    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: const IglesiaApp(),
      ),
    );
    for (var i = 0; i < 8; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
    }
    expect(find.text('¿Quién va a registrar la asistencia hoy?'), findsOneWidget);
    expect(find.text('Marta'), findsOneWidget);
    expect(find.text('Ana'), findsOneWidget);
    await tester.tap(find.text('Ana'));
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
    expect(state.sessionOperator?.name, 'Ana');
    expect(state.canManage, isFalse);
  });

  testWidgets('contador permite escribir la cantidad y usar + y -', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var value = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => CounterStepper(
              label: 'Hermanos',
              value: value,
              onChanged: (next) => setState(() => value = next),
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    await tester.enterText(find.byType(TextField), '30');
    await tester.pump();
    expect(value, 30);
    await tester.tap(find.byTooltip('Sumar Hermanos'));
    await tester.pump();
    expect(value, 31);
    await tester.tap(find.byTooltip('Restar Hermanos'));
    await tester.pump();
    expect(value, 30);
    expect(tester.takeException(), isNull);
  });
}
