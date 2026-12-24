import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

/// Fila de conteo: etiqueta, campo numérico editable y botones de restar/sumar.
class CounterStepper extends StatefulWidget {
  const CounterStepper({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.maxValue = 9999,
  });

  final String label;
  final int value;
  final ValueChanged<int> onChanged;
  final int maxValue;

  @override
  State<CounterStepper> createState() => _CounterStepperState();
}

class _CounterStepperState extends State<CounterStepper> {
  late final TextEditingController _controller;
  late final FocusNode _focusNode;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: '${widget.value}');
    _focusNode = FocusNode()..addListener(_handleFocus);
  }

  @override
  void didUpdateWidget(covariant CounterStepper oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != oldWidget.value) {
      final parsed = int.tryParse(_controller.text.trim());
      if (parsed != widget.value) {
        _controller.text = '${widget.value}';
        _controller.selection = TextSelection.collapsed(
          offset: _controller.text.length,
        );
      }
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_handleFocus);
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  int _clamp(int value) => value.clamp(0, widget.maxValue);

  void _handleFocus() {
    if (_focusNode.hasFocus) {
      _controller.selection = TextSelection(
        baseOffset: 0,
        extentOffset: _controller.text.length,
      );
      return;
    }
    final text = _controller.text.trim();
    final parsed = text.isEmpty ? 0 : (int.tryParse(text) ?? widget.value);
    final next = _clamp(parsed);
    _controller.text = '$next';
    if (next != widget.value) widget.onChanged(next);
  }

  void _onTextChanged(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    final parsed = int.tryParse(trimmed);
    if (parsed == null) return;
    final next = _clamp(parsed);
    if (next != parsed) {
      _controller.text = '$next';
      _controller.selection = TextSelection.collapsed(
        offset: _controller.text.length,
      );
    }
    if (next != widget.value) widget.onChanged(next);
  }

  void _step(int delta) {
    final next = _clamp(widget.value + delta);
    if (next == widget.value) return;
    widget.onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              widget.label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 6),
          IconButton.filledTonal(
            onPressed: widget.value == 0 ? null : () => _step(-1),
            tooltip: 'Restar ${widget.label}',
            icon: const Icon(Icons.remove, size: 24),
            style: IconButton.styleFrom(
              minimumSize: const Size(46, 46),
              padding: EdgeInsets.zero,
            ),
          ),
          const SizedBox(width: 6),
          Container(
            width: 64,
            height: 46,
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: scheme.outlineVariant),
            ),
            alignment: Alignment.center,
            child: TextField(
              controller: _controller,
              focusNode: _focusNode,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.done,
              textAlign: TextAlign.center,
              maxLength: 4,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
                fontSize: 22,
              ),
              decoration: const InputDecoration(
                isDense: true,
                counterText: '',
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(vertical: 10),
              ),
              onChanged: _onTextChanged,
              onSubmitted: (_) => _focusNode.unfocus(),
            ),
          ),
          const SizedBox(width: 6),
          IconButton.filledTonal(
            onPressed: widget.value >= widget.maxValue
                ? null
                : () => _step(1),
            tooltip: 'Sumar ${widget.label}',
            icon: const Icon(Icons.add, size: 24),
            style: IconButton.styleFrom(
              minimumSize: const Size(46, 46),
              padding: EdgeInsets.zero,
            ),
          ),
        ],
      ),
    );
  }
}
