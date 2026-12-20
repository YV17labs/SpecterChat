import 'package:material_ui/material_ui.dart';

import '../../../core/theme.dart';
import '../../../domain/models/model_info.dart';
import '../widgets/settings_fields.dart';

/// What the selected text model reads and calls: images (the
/// conversation's pictures are sent to it) and tools (the MCP servers'
/// tools are offered). What the server reports is shown and cannot be
/// changed; the rest the user sets, [onDeclared] receiving what they say.
class ModelTraitsField extends StatelessWidget {
  final EffectiveTraits traits;
  final ValueChanged<ModelTraits> onDeclared;

  const ModelTraitsField({
    super.key,
    required this.traits,
    required this.onDeclared,
  });

  static const _reported = 'Reported by the server';

  @override
  Widget build(BuildContext context) {
    final reported = traits.reported;
    final declared = traits.declared;
    return LabeledField(
      label: 'Capabilities',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SwitchRow(
            label: 'Reads images',
            value: traits.vision,
            enabled: reported.vision == null,
            disabledTooltip: _reported,
            onChanged: (on) => onDeclared(declared.copyWith(vision: on)),
          ),
          SwitchRow(
            label: 'Calls tools',
            value: traits.tools,
            enabled: reported.tools == null,
            disabledTooltip: _reported,
            onChanged: (on) => onDeclared(declared.copyWith(tools: on)),
          ),
          Text(switch ((reported.vision, reported.tools)) {
            (null, null) =>
              'Not reported by the server: say what the model does.',
            (_?, _?) => '$_reported.',
            _ => 'Partly reported by the server: say the rest.',
          }, style: context.specterStyles.caption),
        ],
      ),
    );
  }
}
