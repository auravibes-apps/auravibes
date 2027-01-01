import 'package:auravibes_app/features/chats/services/chat_sharing_consent.dart';
import 'package:auravibes_app/features/chats/widgets/chat_sharing_dialog.dart';
import 'package:auravibes_app/router/workspace_route.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('Spanish disclosure names host and cancel denies sharing', (
    tester,
  ) async {
    await tester.runAsync(
      () => tester.pumpWidget(const _LocalizedApp(locale: .new('es'))),
    );
    final _ = await tester.pumpAndSettle();
    const dialog = ChatSharingDialog();
    final destination = _require(
      ChatSharingDestination.forCloud(
        workspaceId: '7',
        url: 'https://cloud.example.com/workspaces/7',
      ),
    );
    final result = dialog.confirm(destination);
    final _ = await tester.pumpAndSettle();

    expect(
      find.textContaining('Compartir chats con el espacio de trabajo'),
      findsOneWidget,
    );
    expect(find.textContaining('https://cloud.example.com'), findsOneWidget);
    expect(
      find.textContaining('El espacio de trabajo en la nube puede reenviarlos'),
      findsOneWidget,
    );
    await tester.tap(find.text('Cancelar'));
    final _ = await tester.pumpAndSettle();
    expect(await result, isFalse);
  });

  testWidgets('English disclosure names host and explicit allow grants', (
    tester,
  ) async {
    await tester.runAsync(
      () => tester.pumpWidget(const _LocalizedApp(locale: .new('en'))),
    );
    final _ = await tester.pumpAndSettle();
    const dialog = ChatSharingDialog();
    final destination = _require(
      ChatSharingDestination.forCloud(
        workspaceId: '7',
        url: 'https://cloud.example.com/workspaces/7',
      ),
    );
    final result = dialog.confirm(destination);
    final _ = await tester.pumpAndSettle();

    expect(
      find.textContaining(
        'Share chats with cloud workspace cloud.example.com?',
      ),
      findsOneWidget,
    );
    expect(
      find.textContaining('Allow this for all chats in this cloud workspace'),
      findsOneWidget,
    );
    await tester.tap(find.text('Allow sharing'));
    final _ = await tester.pumpAndSettle();
    expect(await result, isTrue);
  });
}

T _require<T>(T? value) =>
    value ?? (throw StateError('Expected a chat sharing destination'));

class const _LocalizedApp({required final Locale locale})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => EasyLocalization(
    child: Builder(
      builder: (context) => MaterialApp(
        navigatorKey: rootNavigatorKey,
        home: const SizedBox(),
        locale: context.locale,
        localizationsDelegates: [
          ...GlobalMaterialLocalizations.delegates,
          ...context.localizationDelegates,
        ],
        supportedLocales: context.supportedLocales,
      ),
    ),
    supportedLocales: const [Locale('en'), Locale('es')],
    path: 'assets/i18n',
    fallbackLocale: const Locale('en'),
    startLocale: locale,
    useOnlyLangCode: true,
  );
}
