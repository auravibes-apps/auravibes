// Required: Existing helpers remain top-level for local feature use.
import 'package:auravibes_ui/ui.dart';
import 'package:flutter/widgets.dart';
import 'package:widgetbook/widgetbook.dart';
import 'package:widgetbook_workspace/aura_ui/story_helpers.dart';

part 'auravibes_checkbox_focus.stories.bridge.g.dart';
part 'auravibes_checkbox_focus.stories.g.dart';

class const _FocusInput({required final bool selected});

const _component = ComponentMeta(name: 'AuraCheckbox');
const _meta = Meta(AuraCheckbox.new, argsType: _FocusInput.new);

final _Defaults _focusDefaults = _Defaults(
  builder: (context, args) => AuraCheckbox(
    value: args.selected,
    onChanged: _noopCheckboxChanged,
    autofocus: true,
  ),
);

abstract final class _StorybookDefinitions {
  static final $FocusStates = _Story(
    name: 'Focus States',
    setup: (context, child, args) => AuraPadding(
      child: Column(
        mainAxisSize: .min,
        children: [
          DefaultTextStyle.merge(
            style: .new(color: context.auraColors.onSurface),
            child: Row(
              mainAxisSize: .min,
              children: [
                child,
                const AuraSizedBox(width: .smd),
                const Text('Focused'),
              ],
            ),
          ),
          const AuraSizedBox(height: .md),
          _FocusStateRow(label: 'Not focused', value: args.selected),
        ],
      ),
    ),
    args: _Args(selected: BoolArg(true, name: 'selected')),
    scenarios: [
      _Scenario(name: 'RTL', modes: [AuraDirectionalityMode(.rtl)]),
      _Scenario(
        name: 'Focuses Checkbox',
        run: (tester, args) async {
          await tester.tap(find.byType(AuraCheckbox).first);
          await tester.pump(const Duration(milliseconds: 300));
        },
      ),
    ],
  );
}

class const _FocusStateRow({
  required final String label,
  required final bool value,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: .min,
      children: [
        AuraCheckbox(value: value, onChanged: _noopCheckboxChanged),
        const AuraSizedBox(width: .smd),
        Text(label, style: .new(color: context.auraColors.onSurface)),
      ],
    );
  }
}

void _noopCheckboxChanged(bool value) {
  if (value) return;
}
