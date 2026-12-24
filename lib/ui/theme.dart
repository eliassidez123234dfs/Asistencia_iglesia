import 'package:material_ui/material_ui.dart';

import '../domain/sync_status.dart';

const Color seedColor = Color(0xFF4338CA);

ColorScheme _lightScheme() {
  return ColorScheme.fromSeed(
    seedColor: seedColor,
    brightness: Brightness.light,
  ).copyWith(
    primary: const Color(0xFF4338CA),
    onPrimary: Colors.white,
    primaryContainer: const Color(0xFFE0E7FF),
    onPrimaryContainer: const Color(0xFF1E1B4B),
    secondary: const Color(0xFFB45309),
    onSecondary: Colors.white,
    secondaryContainer: const Color(0xFFFEF3C7),
    onSecondaryContainer: const Color(0xFF451A03),
    tertiary: const Color(0xFF0F766E),
    onTertiary: Colors.white,
    tertiaryContainer: const Color(0xFFCCFBF1),
    onTertiaryContainer: const Color(0xFF042F2E),
    error: const Color(0xFFB91C1C),
    onError: Colors.white,
    errorContainer: const Color(0xFFFEE2E2),
    onErrorContainer: const Color(0xFF7F1D1D),
    surface: const Color(0xFFFDFCFF),
    onSurface: const Color(0xFF1B1B21),
    onSurfaceVariant: const Color(0xFF5A5D72),
    surfaceContainerLowest: Colors.white,
    surfaceContainerLow: const Color(0xFFF8F7FC),
    surfaceContainer: const Color(0xFFF2F1F8),
    surfaceContainerHigh: const Color(0xFFECEBF4),
    surfaceContainerHighest: const Color(0xFFE6E4F0),
    outline: const Color(0xFF8B8DA3),
    outlineVariant: const Color(0xFFD6D5E4),
  );
}

ColorScheme _darkScheme() {
  return ColorScheme.fromSeed(
    seedColor: seedColor,
    brightness: Brightness.dark,
  ).copyWith(
    primary: const Color(0xFF6366F1),
    onPrimary: Colors.white,
    primaryContainer: const Color(0xFF312E81),
    onPrimaryContainer: const Color(0xFFE0E7FF),
    secondary: const Color(0xFFFBBF24),
    onSecondary: const Color(0xFF3B2200),
    secondaryContainer: const Color(0xFF5A3B00),
    onSecondaryContainer: const Color(0xFFFEF3C7),
    tertiary: const Color(0xFF2DD4BF),
    onTertiary: const Color(0xFF042F2E),
    tertiaryContainer: const Color(0xFF115E59),
    onTertiaryContainer: const Color(0xFFCCFBF1),
    error: const Color(0xFFF87171),
    onError: const Color(0xFF450A0A),
    errorContainer: const Color(0xFF7F1D1D),
    onErrorContainer: const Color(0xFFFEE2E2),
    surface: const Color(0xFF14141B),
    onSurface: const Color(0xFFE8E6F2),
    onSurfaceVariant: const Color(0xFFC4C2D6),
    surfaceContainerLowest: const Color(0xFF0C0C11),
    surfaceContainerLow: const Color(0xFF1A1A24),
    surfaceContainer: const Color(0xFF1F1F2B),
    surfaceContainerHigh: const Color(0xFF282836),
    surfaceContainerHighest: const Color(0xFF333345),
    outline: const Color(0xFF9293AB),
    outlineVariant: const Color(0xFF44455A),
  );
}

ThemeData _buildTheme(ColorScheme scheme, Color scaffoldBackground) {
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: scaffoldBackground,
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.primary,
      foregroundColor: scheme.onPrimary,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: TextStyle(
        color: scheme.onPrimary,
        fontSize: 20,
        fontWeight: FontWeight.w700,
      ),
    ),
    cardTheme: CardThemeData(
      color: scheme.surfaceContainerLowest,
      elevation: 0,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: scheme.outlineVariant.withValues(alpha: 0.6),
        ),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        foregroundColor: scheme.primary,
        side: BorderSide(
          color: scheme.primary.withValues(alpha: 0.55),
          width: 1.4,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        textStyle: const TextStyle(fontWeight: FontWeight.w600),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surfaceContainerLowest,
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: scheme.outlineVariant),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: scheme.outlineVariant),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: scheme.primary, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: scheme.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: scheme.error, width: 2),
      ),
    ),
    listTileTheme: const ListTileThemeData(
      contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    ),
    dividerTheme: DividerThemeData(
      color: scheme.outlineVariant.withValues(alpha: 0.6),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: scheme.primary,
      foregroundColor: scheme.onPrimary,
      elevation: 2,
    ),
  );
}

ThemeData buildAppTheme() {
  return _buildTheme(_lightScheme(), const Color(0xFFF4F3FA));
}

ThemeData buildAppDarkTheme() {
  return _buildTheme(_darkScheme(), const Color(0xFF0D0D13));
}

Color syncColor(SyncStatus status, {Brightness brightness = Brightness.light}) {
  final bool dark = brightness == Brightness.dark;
  switch (status) {
    case SyncStatus.pending:
      return dark ? const Color(0xFFFBBF24) : const Color(0xFFB45309);
    case SyncStatus.synced:
      return dark ? const Color(0xFF4ADE80) : const Color(0xFF15803D);
    case SyncStatus.error:
      return dark ? const Color(0xFFF87171) : const Color(0xFFB91C1C);
    case SyncStatus.conflict:
      return dark ? const Color(0xFFC084FC) : const Color(0xFF7E22CE);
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
