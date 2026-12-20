import 'package:material_ui/material_ui.dart';

import '../../../core/theme.dart';

/// Section header with optional trailing widget.
class SectionHeader extends StatelessWidget {
  final String title;
  final Widget? trailing;

  const SectionHeader({super.key, required this.title, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: Theme.of(context).colorScheme.primary,
            letterSpacing: 0.5,
          ),
        ),
        if (trailing != null) ...[const Spacer(), trailing!],
      ],
    );
  }
}

/// Small uppercase tracked label for a section inside a card or block.
class SectionLabel extends StatelessWidget {
  final String label;
  final EdgeInsetsGeometry padding;

  const SectionLabel(this.label, {super.key, this.padding = EdgeInsets.zero});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Text(
        label.toUpperCase(),
        style: context.specterStyles.sectionLabel,
      ),
    );
  }
}

/// A label above a child widget.
class LabeledField extends StatelessWidget {
  final String label;
  final Widget child;

  const LabeledField({super.key, required this.label, required this.child});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: context.specterStyles.smallMuted),
        const SizedBox(height: 4),
        child,
      ],
    );
  }
}

/// A slider with label and current value display.
class SliderField extends StatelessWidget {
  final String label;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final ValueChanged<double> onChanged;

  /// Decimals shown next to the label (0 for integer-valued sliders).
  final int fractionDigits;

  const SliderField({
    super.key,
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.onChanged,
    this.fractionDigits = 2,
  });

  @override
  Widget build(BuildContext context) {
    final styles = context.specterStyles;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: styles.smallMuted,
              ),
            ),
            Text(
              value.toStringAsFixed(fractionDigits),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
          ],
        ),
        SliderTheme(
          data: const SliderThemeData(
            trackHeight: 3,
            thumbShape: RoundSliderThumbShape(enabledThumbRadius: 6),
          ),
          child: Slider(
            value: value,
            min: min,
            max: max,
            divisions: divisions,
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}

/// A label with a switch at the end of the row. When [enabled] is false the
/// switch is inert, the label faint, and [disabledTooltip] says why.
class SwitchRow extends StatelessWidget {
  final String label;
  final bool value;
  final bool enabled;
  final String? disabledTooltip;
  final ValueChanged<bool> onChanged;

  const SwitchRow({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.enabled = true,
    this.disabledTooltip,
  });

  @override
  Widget build(BuildContext context) {
    final styles = context.specterStyles;
    final row = Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: enabled
                ? styles.smallMuted
                : styles.smallMuted.copyWith(color: styles.textFaint),
          ),
        ),
        Switch(
          value: value,
          onChanged: enabled ? onChanged : null,
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
      ],
    );
    final tooltip = disabledTooltip;
    return enabled || tooltip == null
        ? row
        : Tooltip(message: tooltip, child: row);
  }
}

/// Standard input decoration used across the settings panel.
InputDecoration settingsInputDecoration(BuildContext context, String hint) {
  return InputDecoration(
    hintText: hint,
    isDense: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: BorderSide(
        color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.3),
      ),
    ),
    filled: true,
    fillColor: Theme.of(context).colorScheme.surfaceContainerHighest,
  );
}

/// What a field counting something takes: a whole number from 1.
int? positiveInt(String text) => switch (int.tryParse(text)) {
  final n? when n >= 1 => n,
  _ => null,
};

/// A number that may be left unset: empty, nothing is sent and [hint]
/// says what happens then ("server default", "random").
///
/// Text that does not [parse] sets nothing, and says so: the field turns
/// to its error state while it holds such text, and goes back to the
/// value actually set when it is left — so what it shows at rest is
/// always what is sent. Owns its controller, refilled when the value
/// comes from elsewhere (a conversation switch, Reset, a button in
/// [suffixIcon]) and never while the text already says it.
class OptionalNumberField<T extends num> extends StatefulWidget {
  final String label;
  final String hint;
  final T? value;

  /// The number [text] (trimmed, not empty) stands for, `null` when it
  /// is not one this field takes.
  final T? Function(String text) parse;
  final ValueChanged<T?> onChanged;
  final Widget? suffixIcon;

  const OptionalNumberField({
    required this.label,
    required this.hint,
    required this.value,
    required this.parse,
    required this.onChanged,
    this.suffixIcon,
    super.key,
  });

  @override
  State<OptionalNumberField<T>> createState() => _OptionalNumberFieldState<T>();
}

class _OptionalNumberFieldState<T extends num>
    extends State<OptionalNumberField<T>> {
  late final TextEditingController _controller = TextEditingController(
    text: _valueText,
  );
  late final FocusNode _focus = FocusNode()..addListener(_onFocusChange);

  String get _valueText => widget.value?.toString() ?? '';

  /// What the text stands for: unset when empty, else what it parses to.
  ({bool valid, T? value}) get _typed {
    final text = _controller.text.trim();
    if (text.isEmpty) return (valid: true, value: null);
    final value = widget.parse(text);
    return (valid: value != null, value: value);
  }

  /// Whether the text says the value — text that does not parse says
  /// nothing, whatever the value is.
  bool get _inStep {
    final typed = _typed;
    return typed.valid && typed.value == widget.value;
  }

  void _showValue() {
    if (!_inStep) _controller.text = _valueText;
  }

  void _onFocusChange() {
    if (mounted && !_focus.hasFocus) setState(_showValue);
  }

  @override
  void didUpdateWidget(covariant OptionalNumberField<T> old) {
    super.didUpdateWidget(old);
    // While the user types, the text leads: only a value that changed
    // under it replaces it.
    if (!_focus.hasFocus || widget.value != old.value) _showValue();
  }

  @override
  void dispose() {
    _focus.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LabeledField(
    label: widget.label,
    child: TextField(
      controller: _controller,
      focusNode: _focus,
      keyboardType: TextInputType.numberWithOptions(decimal: T == double),
      style: const TextStyle(fontSize: 13),
      decoration: settingsInputDecoration(context, widget.hint).copyWith(
        suffixIcon: widget.suffixIcon,
        errorText: _typed.valid ? null : 'Not a value this takes: not sent',
      ),
      onChanged: (_) {
        final typed = _typed;
        if (typed.valid) widget.onChanged(typed.value);
        // The error state follows the text, valid or not.
        setState(() {});
      },
    ),
  );
}
