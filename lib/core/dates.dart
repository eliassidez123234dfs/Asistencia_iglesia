/// Utilidades de fecha/hora locales (sin zona horaria remota).
library;

DateTime dateOnly(DateTime value) =>
    DateTime(value.year, value.month, value.day);

String isoDate(DateTime value) {
  final d = dateOnly(value);
  final y = d.year.toString().padLeft(4, '0');
  final m = d.month.toString().padLeft(2, '0');
  final day = d.day.toString().padLeft(2, '0');
  return '$y-$m-$day';
}

DateTime parseIsoDate(String value) {
  final parts = value.split('-');
  if (parts.length != 3) {
    throw FormatException('Fecha inválida: $value');
  }
  return DateTime(
    int.parse(parts[0]),
    int.parse(parts[1]),
    int.parse(parts[2]),
  );
}

String isoDateTime(DateTime value) => value.toIso8601String();

DateTime parseIsoDateTime(String value) => DateTime.parse(value);

/// Bit del día de la semana: lunes = bit 0 … domingo = bit 6.
int weekdayBit(DateTime date) => 1 << (date.weekday - 1);

const List<String> weekdayNamesEs = [
  'Lunes',
  'Martes',
  'Miércoles',
  'Jueves',
  'Viernes',
  'Sábado',
  'Domingo',
];

const List<String> monthNamesEs = [
  'enero',
  'febrero',
  'marzo',
  'abril',
  'mayo',
  'junio',
  'julio',
  'agosto',
  'septiembre',
  'octubre',
  'noviembre',
  'diciembre',
];

/// Ejemplo: "Domingo, 21 de diciembre de 2026".
String formatLongDateEs(DateTime value) {
  final d = dateOnly(value);
  final dayName = weekdayNamesEs[d.weekday - 1];
  return '$dayName, ${d.day} de ${monthNamesEs[d.month - 1]} de ${d.year}';
}

/// Ejemplo: "21/12/2026".
String formatShortDateEs(DateTime value) {
  final d = dateOnly(value);
  final dd = d.day.toString().padLeft(2, '0');
  final mm = d.month.toString().padLeft(2, '0');
  return '$dd/$mm/${d.year}';
}

/// Ejemplo: "21/12/2026 09:05".
String formatDateTimeEs(DateTime value) {
  final hh = value.hour.toString().padLeft(2, '0');
  final min = value.minute.toString().padLeft(2, '0');
  return '${formatShortDateEs(value)} $hh:$min';
}

/// Valida hora en formato HH:mm (24 h).
bool isValidTime(String value) {
  final match = RegExp(r'^([01]\d|2[0-3]):([0-5]\d)$').firstMatch(value);
  return match != null;
}

/// Normaliza a HH:mm; devuelve null si no es válida.
String? normalizeTime(int hour, int minute) {
  if (hour < 0 || hour > 23 || minute < 0 || minute > 59) return null;
  return '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
}
