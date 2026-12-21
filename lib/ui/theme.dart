import 'package:material_ui/material_ui.dart';

import '../domain/sync_status.dart';

const Color seedColor = Color(0xFF1F4E79);

ThemeData buildAppTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: seedColor,
    brightness: Brightness.light,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: const Color(0xFFF6F7FA),
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.primary,
      foregroundColor: scheme.onPrimary,
      centerTitle: false,
      elevation: 0,
    ),
    cardTheme: CardThemeData(
      elevation: 1,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
    inputDecorationTheme: const InputDecorationTheme(
      border: OutlineInputBorder(),
      contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    ),
    listTileTheme: const ListTileThemeData(
      contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    ),
  );
}

Color syncColor(SyncStatus status) {
  switch (status) {
    case SyncStatus.pending:
      return const Color(0xFFB26A00); // ámbar oscuro
    case SyncStatus.synced:
      return const Color(0xFF1B7F3B); // verde
    case SyncStatus.error:
      return const Color(0xFFB3261E); // rojo
    case SyncStatus.conflict:
      return const Color(0xFF7B1FA2); // morado
  }
}

IconData syncIcon(SyncStatus status) {
  switch (status) {
    case SyncStatus.pending:
      return Icons.cloud_upload_outlined;
    case SyncStatus.synced:
      return Icons.cloud_done_outlined;
    case SyncStatus.error:
      return Icons.cloud_off_outlined;
    case SyncStatus.conflict:
      return Icons.warning_amber_rounded;
  }
}

String syncLabel(SyncStatus status) {
  switch (status) {
    case SyncStatus.pending:
      return 'Guardado en el dispositivo · pendiente de sincronizar';
    case SyncStatus.synced:
      return 'Confirmado por el servidor';
    case SyncStatus.error:
      return 'Error al sincronizar · guardado en el dispositivo';
    case SyncStatus.conflict:
      return 'Conflicto · requiere revisión de administración';
  }
}
