import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:auravibes_app/features/workspaces/models/workspace_asset.dart';
import 'package:auravibes_app/features/workspaces/providers/workspace_assets_provider.dart';
import 'package:auravibes_app/features/workspaces/screens/workspace_file_screen.dart';
import 'package:auravibes_app/features/workspaces/usecases/manage_workspace_assets_usecase.dart';
import 'package:auravibes_app/features/workspaces/widgets/workspace_asset_preview_panel.dart';
import 'package:auravibes_ui/ui.dart';
import 'package:crypto/crypto.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../helpers/test_app.dart';

void main() {
  final _ = TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
  });

  testWidgets('compact file shows preview without page controls', (
    tester,
  ) async {
    final repository = _Assets();
    const file = WorkspaceFile(
      id: 'file',
      name: 'Stored notes',
      assetId: 'asset',
      revision: 1,
    );
    await tester.runAsync(() async {
      await tester.pumpWidget(
        TestableApp(
          child: Scaffold(
            body: WorkspaceFileScreen(
              workspaceId: 'one',
              fileId: 'file',
              onBack: () {
                return;
              },
              compact: true,
            ),
          ),
          overrides: [
            workspaceFileProvider(
              'one',
              'file',
            ).overrideWith((ref) async => file),
            workspaceAssetsUsecaseProvider('one').overrideWith(
              (ref) async => ManageWorkspaceAssetsUsecase(repository),
            ),
          ],
          workspaceId: 'one',
        ),
      );
    });
    final _ = await tester.pumpAndSettle();
    expect(find.text('Private notes'), findsOneWidget);
    expect(find.byIcon(Icons.arrow_back), findsNothing);
    expect(find.text('Stored notes'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('File reload hides stale preview while reauthorizing metadata', (
    tester,
  ) async {
    final repository = _Assets();
    Completer<WorkspaceFile>? metadata;
    const file = WorkspaceFile(
      id: 'file',
      name: 'Stored notes',
      assetId: 'asset',
      revision: 1,
    );
    await tester.runAsync(() async {
      await tester.pumpWidget(
        TestableApp(
          child: Scaffold(
            body: WorkspaceFileScreen(
              workspaceId: 'one',
              fileId: 'file',
              onBack: () => fail('Back should not be invoked'),
            ),
          ),
          overrides: [
            workspaceFileProvider('one', 'file').overrideWith(
              (ref) =>
                  metadata?.future ?? Future<WorkspaceFile>.syncValue(file),
            ),
            workspaceAssetsUsecaseProvider('one').overrideWith(
              (ref) async => ManageWorkspaceAssetsUsecase(repository),
            ),
          ],
          workspaceId: 'one',
        ),
      );
    });
    final _ = await tester.pumpAndSettle();
    expect(find.text('Private notes'), findsOneWidget);
    final pending = Completer<WorkspaceFile>();
    metadata = pending;
    repository.denied = true;
    expect(find.text('Reload'), findsNothing);
    ProviderScope.containerOf(tester.element(find.byType(WorkspaceFileScreen)))
      ..invalidate(workspaceAssetPreviewProvider('one', 'asset'))
      ..invalidate(workspaceFileProvider('one', 'file'));
    final _ = await tester.pump();
    expect(find.text('Private notes'), findsNothing);
    pending.complete(file);
    final _ = await tester.pumpAndSettle();
    expect(find.text('Private notes'), findsNothing);
    final reload = find.widgetWithText(AuraButton, 'Reload');
    expect(reload, findsOneWidget);
    expect(tester.getSize(reload).width, lessThan(400));
    repository.denied = false;
    await tester.tap(reload);
    final _ = await tester.pumpAndSettle();
    expect(find.text('Private notes'), findsOneWidget);
    expect(reload, findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('file that fails to load shows one inline Reload', (
    tester,
  ) async {
    var attempts = 0;
    await tester.runAsync(() async {
      await tester.pumpWidget(
        TestableApp(
          child: Scaffold(
            body: WorkspaceFileScreen(
              workspaceId: 'one',
              fileId: 'file',
              onBack: () => fail('Back should not be invoked'),
            ),
          ),
          overrides: [
            workspaceFileProvider('one', 'file').overrideWith((ref) async {
              attempts++;
              // An Error skips the automatic provider retry.
              throw StateError('disk failure');
            }),
          ],
          workspaceId: 'one',
        ),
      );
    });
    final _ = await tester.pumpAndSettle();
    final reload = find.widgetWithText(AuraButton, 'Reload');
    expect(reload, findsOneWidget);
    expect(tester.getSize(reload).width, lessThan(400));
    await tester.tap(reload);
    final _ = await tester.pumpAndSettle();
    expect(attempts, 2);
  });

  testWidgets(
    'preview clears old content while current authorization is checked',
    (tester) async {
      final prefix = String.fromCharCode(0x1F600) * 16384;
      final repository = _Assets('$prefix$prefix');
      await tester.runAsync(() async {
        await tester.pumpWidget(
          TestableApp(
            child: const Scaffold(
              body: SingleChildScrollView(
                child: WorkspaceAssetPreviewPanel(
                  workspaceId: 'one',
                  assetId: 'asset',
                ),
              ),
            ),
            overrides: [
              workspaceAssetsUsecaseProvider('one').overrideWith(
                (ref) async => ManageWorkspaceAssetsUsecase(repository),
              ),
            ],
            workspaceId: 'one',
          ),
        );
      });
      final _ = await tester.pumpAndSettle();
      expect(find.text(prefix), findsOneWidget);
      expect(
        find.text('Preview shortened. Save a copy for the full file.'),
        findsOneWidget,
      );
      final pending = Completer<WorkspaceAsset>();
      repository.pending = pending;
      ProviderScope.containerOf(
        tester.element(find.byType(WorkspaceAssetPreviewPanel)),
      ).invalidate(workspaceAssetPreviewProvider('one', 'asset'));
      final _ = await tester.pump();
      expect(find.text(prefix), findsNothing);
      pending.completeError(const WorkspaceAssetException(.denied));
      final _ = await tester.pumpAndSettle();
      expect(find.text(prefix), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}

class _Assets implements WorkspaceAssetRepository {
  new([String text = 'Private notes']) : bytesValue = utf8.encode(text);

  Completer<WorkspaceAsset>? pending;
  bool denied = false;
  final Uint8List bytesValue;
  @override
  Future<WorkspaceAsset> asset(String id) async {
    if (denied) throw const WorkspaceAssetException(.denied);
    if (pending case final pending?) return await pending.future;

    return WorkspaceAsset(
      id: id,
      name: 'notes.txt',
      mimeType: 'text/plain',
      sizeBytes: bytesValue.length,
      checksum: sha256.convert(bytesValue).toString(),
    );
  }

  @override
  Future<Uint8List> bytes(String id) async => bytesValue;
  @override
  Future<WorkspaceAsset> upload(String name, Uint8List bytes) =>
      throw UnimplementedError();
}
