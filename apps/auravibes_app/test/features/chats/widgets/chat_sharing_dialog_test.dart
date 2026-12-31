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
    final dialog = ChatSharingDialog();
    final result = dialog.authorizeCloud(
      '7',
      'https://cloud.example.com/workspaces/7',
      interactive: true,
    );
    final _ = await tester.pumpAndSettle();

    expect(
      find.textContaining('Compartir chats con cloud.example.com?'),
      findsOneWidget,
    );
    expect(find.textContaining('https://cloud.example.com'), findsOneWidget);
    expect(
      find.textContaining('Modelo configurado en este espacio de trabajo'),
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
    final dialog = ChatSharingDialog();
    final result = dialog.authorizeCloud(
      '7',
      'https://cloud.example.com/workspaces/7',
      interactive: true,
    );
    final _ = await tester.pumpAndSettle();

    expect(
      find.textContaining('Share chats with cloud.example.com?'),
      findsOneWidget,
    );
    expect(
      find.textContaining('Model configured in this cloud workspace'),
      findsOneWidget,
    );
    await tester.tap(find.text('Allow sharing'));
    final _ = await tester.pumpAndSettle();
    expect(await result, isTrue);
  });
}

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
