import 'package:app_iglesia/core/dates.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('es');
  });

  test('isoDate y parseIsoDate son estables', () {
    final date = DateTime(2026, 1, 5, 18, 30);
    expect(isoDate(date), '2026-01-05');
    expect(parseIsoDate('2026-01-05'), DateTime(2026, 1, 5));
  });

  test('weekdayBit usa lunes como bit 0', () {
    expect(weekdayBit(DateTime(2026, 12, 21)), 1); // lunes
    expect(weekdayBit(DateTime(2026, 12, 27)), 64); // domingo
  });

  test('formatLongDateEs está en español', () {
    expect(
      formatLongDateEs(DateTime(2026, 12, 21)),
      'Lunes, 21 de diciembre de 2026',
    );
  });

  test('isValidTime valida HH:mm 24h', () {
    expect(isValidTime('09:05'), isTrue);
    expect(isValidTime('23:59'), isTrue);
    expect(isValidTime('24:00'), isFalse);
    expect(isValidTime('9:05'), isFalse);
  });
}
