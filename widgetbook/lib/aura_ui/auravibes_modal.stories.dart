import 'package:auravibes_ui/ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:widgetbook/widgetbook.dart';
import 'package:widgetbook_workspace/aura_ui/story_helpers.dart';

part 'auravibes_modal.stories.bridge.g.dart';
part 'auravibes_modal.stories.g.dart';

class const _ModalInput();

const _component = ComponentMeta(name: 'AuraModal');
const _meta = Meta(AuraModal.new, argsType: _ModalInput.new);

final _Defaults _modalDefaults = _Defaults(
  builder: (context, args) => AuraModal(
    entryPointChild: const AuraButton(
      onPressed: StoryHelpers.noopCallback,
      child: Text('Open Modal'),
    ),
    contentChild: Builder(
      builder: (modalContext) => Column(
        mainAxisSize: .min,
        crossAxisAlignment: .stretch,
        children: [
          Text(
            'Modal content',
            style: Theme.of(modalContext).textTheme.titleLarge,
          ),
          const AuraSizedBox(height: .md),
          const Text('This content is supplied independently of the trigger.'),
          const AuraSizedBox(height: .md),
          AuraButton(
            onPressed: Navigator.of(modalContext).pop,
            child: const Text('Close'),
          ),
        ],
      ),
    ),
    barrierLabel: 'Dismiss modal',
    semanticLabel: 'Example modal',
  ),
);

abstract final class _StorybookDefinitions {
  static final $Modal = _Story(
    name: 'Modal',
    setup: (context, child, args) => ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420, maxHeight: 500),
      child: child,
    ),
    args: _Args(),
    scenarios: [
      _Scenario(
        name: 'Compact Phone',
        modes: [ViewportMode(StoryHelpers.compactPhoneViewport)],
      ),
      _Scenario(name: 'RTL', modes: [AuraDirectionalityMode(.rtl)]),
      _Scenario(
        name: 'Opens Modal',
        run: (tester, args) async {
          await tester.tap(find.text('Open Modal'));
          await tester.pump(const Duration(milliseconds: 300));
          expect(find.text('Modal content'), findsOneWidget);
        },
      ),
    ],
  );
}
