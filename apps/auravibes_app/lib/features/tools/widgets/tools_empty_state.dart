import 'package:auravibes_app/i18n/locale_keys.dart';
import 'package:auravibes_app/widgets/text_locale.dart';
import 'package:auravibes_ui/ui.dart';
import 'package:material_ui/material_ui.dart';

class const ToolsEmptyState({super.key, final Widget? hint})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return _ToolsEmptyViewport(
      child: Center(
        child: AuraEmptyState(
          title: const TextLocale(LocaleKeys.tools_screen_no_tools_added),
          description: hint,
        ),
      ),
    );
  }
}

class const _ToolsEmptyViewport({required final Widget child})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      if (!constraints.hasBoundedHeight) return child;

      return SingleChildScrollView(
        child: ConstrainedBox(
          constraints: .new(minHeight: constraints.maxHeight),
          child: child,
        ),
      );
    },
  );
}
