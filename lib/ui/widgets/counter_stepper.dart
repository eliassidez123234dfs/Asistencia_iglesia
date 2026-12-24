import 'package:material_ui/material_ui.dart';

import '../../core/numbers.dart';

/// Fila de conteo con etiqueta, valor y botones grandes de restar/sumar.
class CounterStepper extends StatelessWidget {
  const CounterStepper({
    super.key,
    required this.label,
    required this.value,
    required this.onIncrement,
    this.onDecrement,
  });

  final String label;
  final int value;
  final VoidCallback onIncrement;
  final VoidCallback? onDecrement;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filledTonal(
            onPressed: onDecrement,
            tooltip: 'Restar $label',
            icon: const Icon(Icons.remove, size: 28),
            style: IconButton.styleFrom(
              minimumSize: const Size(56, 56),
            ),
          ),
          SizedBox(
            width: 52,
            child: Text(
              value.humanizedCount(),
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          IconButton.filledTonal(
            onPressed: onIncrement,
            tooltip: 'Sumar $label',
            icon: const Icon(Icons.add, size: 28),
            style: IconButton.styleFrom(
              minimumSize: const Size(56, 56),
            ),
          ),
        ],
      ),
    );
  }
}
