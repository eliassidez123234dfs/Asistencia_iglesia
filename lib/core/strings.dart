extension StringX on String? {
  bool get isUsable {
    final value = this?.trim();
    return value != null &&
        value.isNotEmpty &&
        value.toLowerCase() != 'null';
  }

  String orPlaceholder([String placeholder = '-']) {
    if (!isUsable) return placeholder;

    return this!;
  }
}
