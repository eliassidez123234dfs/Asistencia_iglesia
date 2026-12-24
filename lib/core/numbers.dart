import 'package:intl/intl.dart';

extension NumX on num {
  String humanizedCount({
    int? decimalDigits,
  }) {
    return NumberFormat.decimalPatternDigits(
      locale: 'es',
      decimalDigits: decimalDigits,
    ).format(this);
  }
}
