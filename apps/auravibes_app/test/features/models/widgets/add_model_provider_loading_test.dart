import 'dart:async';

import 'package:auravibes_app/domain/entities/model_providers_type.dart';
import 'package:auravibes_app/features/models/providers/api_model_repository_providers.dart';
import 'package:auravibes_app/features/models/widgets/add_model_provider_widget.dart';
import 'package:auravibes_app/features/workspaces/models/workspace_ref.dart';
import 'package:auravibes_app/features/workspaces/providers/workspace_session_provider.dart';
import 'package:auravibes_app/widgets/aura_legacy_material_bridge.dart';
import 'package:auravibes_ui/ui.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _workspaceId = 'test-workspace';

void main() {
  final _ = TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
  });

  testWidgets('shows a spinner, not reload, while providers load', (
    tester,
  ) async {
    final pending = Completer<List<ApiModelProviderEntity>>();
    final container = ProviderContainer(
      overrides: [
        apiModelProvidersProvider.overrideWith((_, _) => pending.future),
        workspaceSessionForRouteProvider(_workspaceId).overrideWithValue(
          const AsyncData(
            WorkspaceSession(LocalWorkspaceRef(localWorkspaceId: _workspaceId)),
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    final didPump = await tester.runAsync(() async {
      expect(await rootBundle.loadString('assets/i18n/en.json'), isNotEmpty);
      await tester.pumpWidget(
        EasyLocalization(
          child: UncontrolledProviderScope(
            container: container,
            child: Builder(
              builder: (context) => MaterialApp(
                home: AuraThemeScope(
                  theme: .light,
                  child: const Scaffold(
                    body: AddModelProviderWidget(workspaceId: _workspaceId),
                  ),
                ),
                builder: (_, child) => AuraLegacyMaterialBridge(
                  child: child ?? const SizedBox.shrink(),
                ),
                locale: context.locale,
                localizationsDelegates: context.localizationDelegates,
                supportedLocales: context.supportedLocales,
              ),
            ),
          ),
          supportedLocales: const [Locale('en')],
          path: 'assets/i18n',
          fallbackLocale: const Locale('en'),
          startLocale: const Locale('en'),
          useOnlyLangCode: true,
          useFallbackTranslations: true,
        ),
      );

      return true;
    });
    expect(didPump, isTrue);
    await tester.pump();
    await tester.pump();

    expect(find.byType(AuraSpinner), findsOneWidget);
    expect(find.byType(AuraInput), findsOneWidget);
    expect(find.byType(AuraButton), findsNothing);
  });
}
