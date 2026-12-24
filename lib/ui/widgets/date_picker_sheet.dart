import 'package:material_ui/material_ui.dart';

import '../../core/dates.dart';

/// Selector de fecha intuitivo: accesos rápidos (ayer, hoy, mañana) y
/// calendario en una hoja inferior. Devuelve la fecha al tocarla.
Future<DateTime?> showIntuitiveDatePicker(
  BuildContext context, {
  required DateTime initialDate,
  String title = 'Elegir fecha',
  DateTime? firstDate,
  DateTime? lastDate,
}) {
  final first = dateOnly(firstDate ?? DateTime(2020));
  final last = dateOnly(lastDate ?? DateTime(2100));
  var initial = dateOnly(initialDate);
  if (initial.isBefore(first)) initial = first;
  if (initial.isAfter(last)) initial = last;

  return showModalBottomSheet<DateTime>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: Theme.of(context).colorScheme.surfaceContainerLowest,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) {
      final theme = Theme.of(sheetContext);
      final scheme = theme.colorScheme;
      final today = dateOnly(DateTime.now());
      final quickOptions = <({String label, DateTime date})>[
        (label: 'Ayer', date: today.subtract(const Duration(days: 1))),
        (label: 'Hoy', date: today),
        (label: 'Mañana', date: today.add(const Duration(days: 1))),
      ].where((option) {
        return !option.date.isBefore(first) && !option.date.isAfter(last);
      }).toList();

      void pick(DateTime value) {
        Navigator.of(sheetContext).pop(dateOnly(value));
      }

      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(Icons.calendar_month_outlined, color: scheme.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      title,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (today != initial &&
                      !today.isBefore(first) &&
                      !today.isAfter(last))
                    TextButton.icon(
                      onPressed: () => pick(today),
                      icon: const Icon(Icons.today, size: 18),
                      label: const Text('Ir a hoy'),
                    ),
                ],
              ),
              if (quickOptions.isNotEmpty) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    for (var i = 0; i < quickOptions.length; i++) ...[
                      if (i > 0) const SizedBox(width: 8),
                      Expanded(
                        child: quickOptions[i].date == initial
                            ? FilledButton.tonal(
                                style: FilledButton.styleFrom(
                                  minimumSize: const Size(0, 42),
                                  padding: EdgeInsets.zero,
                                ),
                                onPressed: () => pick(quickOptions[i].date),
                                child: Text(quickOptions[i].label),
                              )
                            : OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(0, 42),
                                  padding: EdgeInsets.zero,
                                ),
                                onPressed: () => pick(quickOptions[i].date),
                                child: Text(quickOptions[i].label),
                              ),
                      ),
                    ],
                  ],
                ),
              ],
              const SizedBox(height: 6),
              SizedBox(
                height: 372,
                child: CalendarDatePicker(
                  initialDate: initial,
                  firstDate: first,
                  lastDate: last,
                  onDateChanged: pick,
                ),
              ),
              Text(
                'Toca un día para seleccionarlo.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12.5,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
