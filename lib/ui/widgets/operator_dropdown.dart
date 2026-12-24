import 'package:material_ui/material_ui.dart';

import '../../data/models/operator.dart';

/// A partir de esta cantidad de hermanos se usa un desplegable en lugar de
/// pintar una tarjeta por cada uno.
const int operatorSelectThreshold = 30;

/// Desplegable estilizado para elegir un hermano de la lista.
class OperatorDropdown extends StatelessWidget {
  const OperatorDropdown({
    super.key,
    required this.operators,
    required this.value,
    required this.onChanged,
    this.label = 'Hermano',
    this.icon = Icons.person_outline,
    this.noneLabel,
    this.keyPrefix = '',
  });

  final List<Operator> operators;
  final String? value;
  final ValueChanged<String?> onChanged;
  final String label;
  final IconData icon;
  final String? noneLabel;
  final String keyPrefix;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final hasValue = value != null && operators.any((o) => o.id == value);
    final selected = hasValue ? value : (noneLabel != null ? '' : null);
    return DropdownButtonFormField<String>(
      key: ValueKey('$keyPrefix${selected ?? ''}'),
      initialValue: selected,
      isExpanded: true,
      borderRadius: BorderRadius.circular(14),
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
      ),
      style: TextStyle(
        fontSize: 16,
        color: scheme.onSurface,
        fontWeight: FontWeight.w500,
      ),
      items: [
        if (noneLabel != null)
          DropdownMenuItem<String>(
            value: '',
            child: Text(noneLabel!, overflow: TextOverflow.ellipsis),
          ),
        for (final person in operators)
          DropdownMenuItem<String>(
            value: person.id,
            child: Text(
              person.isAdmin ? '${person.name} · Administrador' : person.name,
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
      onChanged: (selectedValue) {
        if (selectedValue == null) return;
        if (selectedValue.isEmpty) {
          onChanged(null);
        } else {
          onChanged(selectedValue);
        }
      },
    );
  }
}
