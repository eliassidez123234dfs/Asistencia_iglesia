import 'package:material_ui/material_ui.dart';

/// Indicador visual de los tres pasos: culto, persona y conteo.
class FlowSteps extends StatelessWidget {
  const FlowSteps({super.key, required this.currentStep});

  final int currentStep;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        border: Border(
          bottom: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: 0.5),
          ),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      child: Row(
        children: [
          Expanded(child: _StepItem(index: 1, label: 'Culto', current: currentStep, scheme: scheme)),
          _Connector(color: currentStep > 1 ? scheme.primary : scheme.outlineVariant),
          Expanded(child: _StepItem(index: 2, label: 'Persona', current: currentStep, scheme: scheme)),
          _Connector(color: currentStep > 2 ? scheme.primary : scheme.outlineVariant),
          Expanded(child: _StepItem(index: 3, label: 'Conteo', current: currentStep, scheme: scheme)),
        ],
      ),
    );
  }
}

class _StepItem extends StatelessWidget {
  const _StepItem({
    required this.index,
    required this.label,
    required this.current,
    required this.scheme,
  });

  final int index;
  final String label;
  final int current;
  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    final active = index == current;
    final done = index < current;
    final bg = (active || done) ? scheme.primary : scheme.surfaceContainerHighest;
    final fg = (active || done) ? scheme.onPrimary : scheme.onSurfaceVariant;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
          child: Center(
            child: done
                ? Icon(Icons.check, size: 16, color: fg)
                : Text(
                    '$index',
                    style: TextStyle(
                      color: fg,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: active ? FontWeight.w700 : FontWeight.w500,
            color: active ? scheme.primary : scheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _Connector extends StatelessWidget {
  const _Connector({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 18,
      height: 2,
      margin: const EdgeInsets.only(bottom: 18),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(1),
      ),
    );
  }
}
