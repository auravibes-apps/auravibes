import 'dart:async';
import 'dart:io';

import 'package:auravibes_app/domain/entities/message_tool_call_entity.dart';
import 'package:auravibes_app/features/chats/services/chat_attachment_modality.dart';
import 'package:auravibes_app/features/chats/services/local_chat_attachment_service_io.dart';
import 'package:auravibes_app/providers/app_providers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:record/record.dart';
import 'package:riverpod/riverpod.dart';

void main() {
  final _ = TestWidgetsFlutterBinding.ensureInitialized();

  var tempDirectory = Directory.systemTemp;
  var originalRecordPlatform = RecordPlatform.instance;

  setUp(() async {
    tempDirectory = await Directory.systemTemp.createTemp('attachment_test_');
    originalRecordPlatform = RecordPlatform.instance;
    RecordPlatform.instance = _FakeRecordPlatform();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (methodCall) async {
            if (methodCall.method == 'getTemporaryDirectory') {
              return tempDirectory.path;
            }

            return null;
          },
        );
  });

  tearDown(() async {
    RecordPlatform.instance = originalRecordPlatform;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          null,
        );
    if (tempDirectory.existsSync()) {
      final _ = await tempDirectory.delete(recursive: true);
    }
  });

  test('reports pause and resume events and resumes the recorder', () async {
    final states = StreamController<RecordState>.broadcast();
    addTearDown(states.close);
    final platform = _FakeRecordPlatform(states: states.stream);
    RecordPlatform.instance = platform;
    final recorder = AudioRecorder();
    addTearDown(recorder.dispose);
    final service = LocalChatAttachmentServiceIo(recorder: recorder);
    final received = <bool>[];
    final subscription = service.voiceRecordingPaused.listen(received.add);
    addTearDown(subscription.cancel);
    await Future<void>.delayed(.zero);
    states
      ..add(.pause)
      ..add(.record);
    await Future<void>.delayed(.zero);
    await service.resumeVoiceRecording();
    expect(received, [true, false]);
    expect(platform.resumeCount, 1);
  });

  test(
    'saves partial audio after a platform stop without stopping twice',
    () async {
      final stops = StreamController<RecordStop>.broadcast();
      addTearDown(stops.close);
      final platform = _FakeRecordPlatform(stops: stops.stream);
      RecordPlatform.instance = platform;
      final recorder = AudioRecorder();
      addTearDown(recorder.dispose);
      final service = LocalChatAttachmentServiceIo(recorder: recorder);
      final interruptions = service.voiceRecordingInterruptions;
      final interrupted = interruptions.first;
      await service.startVoiceRecording();
      final unowned = File('${tempDirectory.path}/unowned.wav');
      final _ = await unowned.writeAsBytes([7]);
      if (Platform.isMacOS) {
        platform.addStreamBytes([1, 2, 3, 4]);
        await platform.closeAudioStream();
      } else {
        final path = platform.outputPath;
        if (path == null) fail('Expected recording path.');
        final _ = await File(path).writeAsBytes([1, 2, 3, 4]);
      }
      stops.add(
        RecordStop(
          reason: .error,
          path: Platform.isMacOS ? unowned.path : platform.outputPath,
        ),
      );
      expect(await interrupted, isTrue);
      final attachment = await service.stopVoiceRecording();
      expect(platform.stopCalled, isFalse);
      if (attachment == null) fail('Expected voice attachment.');
      expect(File(attachment.localPath).existsSync(), isTrue);
      if (Platform.isMacOS) {
        final bytes = await File(attachment.localPath).readAsBytes();
        expect(bytes.sublist(44), [1, 2, 3, 4]);
        expect(await unowned.readAsBytes(), [7]);
      }
      await service.deleteAttachment(attachment.localPath);
    },
  );

  test(
    'saves captured macOS audio when the stream fails and capture stops',
    () async {
      if (!Platform.isMacOS) return;
      final stops = StreamController<RecordStop>.broadcast();
      addTearDown(stops.close);
      final platform = _FakeRecordPlatform(stops: stops.stream);
      RecordPlatform.instance = platform;
      final recorder = AudioRecorder();
      addTearDown(recorder.dispose);
      final service = LocalChatAttachmentServiceIo(recorder: recorder);
      final interrupted = service.voiceRecordingInterruptions.first;
      await service.startVoiceRecording();
      platform.addStreamBytes([1, 2, 3, 4]);
      await Future<void>.delayed(.zero);
      platform.addStreamError();
      await Future<void>.delayed(.zero);
      stops.add(const RecordStop(reason: .error));
      expect(await interrupted, isTrue);
      final attachment = await service.stopVoiceRecording();
      expect(platform.stopCalled, isFalse);
      if (attachment == null) fail('Expected voice attachment.');
      final bytes = await File(attachment.localPath).readAsBytes();
      expect(bytes.sublist(44), [1, 2, 3, 4]);
      await service.deleteAttachment(attachment.localPath);
    },
  );

  test(
    'saves partial macOS audio when an interrupted stream stays open',
    () async {
      if (!Platform.isMacOS) return;
      final stops = StreamController<RecordStop>.broadcast();
      addTearDown(stops.close);
      final platform = _FakeRecordPlatform(stops: stops.stream);
      RecordPlatform.instance = platform;
      final recorder = AudioRecorder();
      addTearDown(recorder.dispose);
      final service = LocalChatAttachmentServiceIo(recorder: recorder);
      final interrupted = service.voiceRecordingInterruptions.first;
      await service.startVoiceRecording();
      platform.addStreamBytes([1, 2, 3, 4]);
      await Future<void>.delayed(.zero);
      stops.add(const RecordStop(reason: .error));
      expect(await interrupted, isTrue);
      final attachment = await service.stopVoiceRecording();
      expect(platform.stopCalled, isFalse);
      if (attachment == null) fail('Expected voice attachment.');
      final bytes = await File(attachment.localPath).readAsBytes();
      expect(bytes.sublist(44), [1, 2, 3, 4]);
      await service.deleteAttachment(attachment.localPath);
    },
  );

  test('ignores a delayed stop event while recording is active', () async {
    final stops = StreamController<RecordStop>.broadcast();
    addTearDown(stops.close);
    final platform = _FakeRecordPlatform(stops: stops.stream);
    RecordPlatform.instance = platform;
    final recorder = AudioRecorder();
    addTearDown(recorder.dispose);
    final service = LocalChatAttachmentServiceIo(recorder: recorder);
    final interruptions = <bool>[];
    final subscription = service.voiceRecordingInterruptions.listen(
      interruptions.add,
    );
    addTearDown(subscription.cancel);
    await service.startVoiceRecording();
    platform.active = true;
    stops.add(const RecordStop(reason: .error));
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(interruptions, isEmpty);
    platform.active = false;
    await service.cancelVoiceRecording();
    expect(platform.stopCalled, isTrue);
  });

  test('copyIntoAppStorage copies file into draft storage', () async {
    final source = File('${tempDirectory.path}/image.png');
    final _ = await source.writeAsBytes([
      0x89,
      0x50,
      0x4E,
      0x47,
      0x0D,
      0x0A,
      0x1A,
      0x0A,
    ]);
    final service = LocalChatAttachmentService();

    final attachment = await service.copyIntoAppStorage(
      source.path,
      displayName: 'Screenshot',
    );

    expect(attachment.displayName, 'Screenshot');
    expect(attachment.fileName, 'image.png');
    expect(attachment.mimeType, 'image/png');
    expect(attachment.modality, MessageAttachmentModality.image);
    expect(File(attachment.localPath).existsSync(), isTrue);
    expect(attachment.localPath, contains('chat_attachments_draft'));
  });

  test('copyBytesIntoAppStorage stores a sanitized dropped file', () async {
    final bytes = Uint8List.fromList([
      0x89,
      0x50,
      0x4E,
      0x47,
      0x0D,
      0x0A,
      0x1A,
      0x0A,
    ]);

    final attachment = await LocalChatAttachmentService()
        .copyBytesIntoAppStorage(
          bytes,
          fileName: '../image:bad?.png',
          displayName: 'Screenshot',
        );

    expect(attachment.fileName, 'image_bad_.png');
    expect(attachment.displayName, 'Screenshot');
    expect(attachment.mimeType, 'image/png');
    expect(attachment.modality, MessageAttachmentModality.image);
    expect(attachment.sizeBytes, bytes.length);
    expect(await File(attachment.localPath).readAsBytes(), bytes);
  });

  test(
    'removes a partial draft file when a dropped-file write fails',
    () async {
      final service = LocalChatAttachmentServiceIo(
        attachmentWriter: (file, bytes) async {
          final _ = await file.writeAsBytes(bytes.take(2).toList());
          throw const FileSystemException('simulated write failure');
        },
      );

      await expectLater(
        service.copyBytesIntoAppStorage(
          .fromList([1, 2, 3, 4]),
          fileName: 'report.pdf',
          displayName: 'report.pdf',
        ),
        throwsA(isA<FileSystemException>()),
      );

      final draftDirectory = Directory(
        '${tempDirectory.path}/chat_attachments_draft',
      );
      expect(draftDirectory.existsSync(), isTrue);
      expect(draftDirectory.listSync(), isEmpty);
    },
  );

  test(
    'createToolResultAttachment stores image with tool call association',
    () async {
      final bytes = Uint8List.fromList([
        0x89,
        0x50,
        0x4E,
        0x47,
        0x0D,
        0x0A,
        0x1A,
        0x0A,
      ]);

      final attachment = await LocalChatAttachmentService()
          .createToolResultAttachment(
            bytes: bytes,
            fileName: 'capture.png',
            mimeType: 'image/png',
            toolCallId: 'browser-call',
          );

      expect(attachment.toolCallId, 'browser-call');
      expect(attachment.mimeType, 'image/png');
      expect(attachment.sizeBytes, bytes.length);
      expect(await File(attachment.localPath).readAsBytes(), bytes);
    },
  );

  test('rejects image type mismatch before creating draft file', () async {
    await expectLater(
      LocalChatAttachmentService().createToolResultAttachment(
        bytes: .fromList([1, 2, 3]),
        fileName: 'capture.txt',
        mimeType: 'image/png',
        toolCallId: 'browser-call',
      ),
      throwsArgumentError,
    );

    expect(
      Directory('${tempDirectory.path}/chat_attachments_draft').existsSync(),
      isFalse,
    );
  });

  test('rejects attachments larger than 25 MiB with a typed error', () async {
    final source = File('${tempDirectory.path}/large.pdf');
    final output = await source.open(mode: .write);
    final _ = await output.truncate(25 * 1024 * 1024 + 1);
    await output.close();

    await expectLater(
      LocalChatAttachmentService().copyIntoAppStorage(source.path),
      throwsA(
        isA<ChatAttachmentTooLargeException>().having(
          (error) => error.toString(),
          'localization key',
          const ChatAttachmentTooLargeException().localizationKey,
        ),
      ),
    );
  });

  test('copies drafts into namespaced temporary storage', () async {
    const namespace = 'auravibes_app_0123456789abcdef';
    final source = await File('${tempDirectory.path}/image.png')
        .writeAsBytes([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]);

    final attachment = await LocalChatAttachmentService(
      storageNamespace: namespace,
    ).copyIntoAppStorage(source.path);

    expect(attachment.localPath, contains('$namespace/chat_attachments_draft'));
  });

  test('does not delete legacy draft from namespaced storage', () async {
    final draftDirectory = await Directory(
      '${tempDirectory.path}/chat_attachments_draft',
    ).create(recursive: true);
    final legacyFile = await File('${draftDirectory.path}/legacy.png')
        .writeAsBytes([1]);

    await LocalChatAttachmentService(
      storageNamespace: 'auravibes_app_0123456789abcdef',
    ).deleteAttachment(legacyFile.path);

    expect(legacyFile.existsSync(), isTrue);
  });

  test('deleteAttachment removes only draft attachment files', () async {
    final service = LocalChatAttachmentService();
    final draftDirectory = Directory(
      '${tempDirectory.path}/chat_attachments_draft',
    );
    final _ = await draftDirectory.create(recursive: true);
    final draftFile = File('${draftDirectory.path}/draft.txt');
    final outsideFile = File('${tempDirectory.path}/outside.txt');
    final _ = await draftFile.writeAsString('draft');
    final _ = await outsideFile.writeAsString('outside');

    await service.deleteAttachment(draftFile.path);
    await service.deleteAttachment(outsideFile.path);

    expect(draftFile.existsSync(), isFalse);
    expect(outsideFile.existsSync(), isTrue);
  });

  test('provider records into namespaced temporary storage', () async {
    const namespace = 'auravibes_app_0123456789abcdef';
    final platform = _FakeRecordPlatform();
    RecordPlatform.instance = platform;
    final container = ProviderContainer(
      overrides: [appStorageNamespaceProvider.overrideWithValue(namespace)],
    );
    addTearDown(container.dispose);

    await container
        .read(localChatAttachmentServiceProvider)
        .startVoiceRecording();

    if (!Platform.isMacOS) {
      expect(
        platform.startPath,
        startsWith('${tempDirectory.path}/$namespace/'),
      );
    }
    await container
        .read(localChatAttachmentServiceProvider)
        .cancelVoiceRecording();
  });

  test('startVoiceRecording returns when recorder is already active', () async {
    final platform = _FakeRecordPlatform(isRecordingValue: true);
    RecordPlatform.instance = platform;
    final service = LocalChatAttachmentService();

    await service.startVoiceRecording();

    expect(platform.startPath, isNull);
    expect(platform.startStreamCalled, isFalse);
  });

  test(
    'startVoiceRecording fails when microphone permission is denied',
    () async {
      RecordPlatform.instance = _FakeRecordPlatform(hasPermissionValue: false);
      final service = LocalChatAttachmentService();

      await expectLater(
        service.startVoiceRecording(),
        throwsA(isA<ChatMicrophonePermissionDeniedException>()),
      );
    },
  );

  test('stopVoiceRecording returns attachment for recorded audio', () async {
    final platform = _FakeRecordPlatform();
    RecordPlatform.instance = platform;
    final service = LocalChatAttachmentService();

    await service.startVoiceRecording();

    expect(platform.lastConfig?.audioRouteChange, AudioRouteChangeMode.pause);

    if (Platform.isMacOS) {
      platform.addStreamBytes([1, 2, 3, 4]);
    } else {
      final outputPath = platform.outputPath;
      if (outputPath == null) fail('Expected recording path.');

      final _ = await File(outputPath).writeAsBytes([1, 2, 3, 4]);
    }

    final attachment = await service.stopVoiceRecording();

    expect(platform.startStreamCalled, Platform.isMacOS);
    if (attachment == null) fail('Expected voice attachment.');
    expect(attachment.displayName, endsWith('.wav'));
    expect(File(attachment.localPath).existsSync(), isTrue);
    if (Platform.isMacOS) {
      final bytes = await File(attachment.localPath).readAsBytes();
      expect(bytes.sublist(44), [1, 2, 3, 4]);
      final header = ByteData.sublistView(bytes);
      expect(header.getUint32(4, .little), 40);
      expect(header.getUint32(40, .little), 4);
      expect(tempDirectory.listSync().whereType<File>(), isEmpty);
    }
  });

  test('cancelVoiceRecording stops and cleans recording', () async {
    final platform = _FakeRecordPlatform();
    RecordPlatform.instance = platform;
    final service = LocalChatAttachmentService();

    await service.startVoiceRecording();

    final outputPath = platform.outputPath;
    if (Platform.isMacOS) platform.addStreamBytes([1, 2, 3, 4]);
    if (!Platform.isMacOS && outputPath != null) {
      final _ = await File(outputPath).writeAsBytes([1, 2, 3, 4]);
    }

    await service.cancelVoiceRecording();

    expect(platform.startStreamCalled, Platform.isMacOS);
    expect(platform.stopCalled, isTrue);
    if (!Platform.isMacOS && outputPath != null) {
      expect(File(outputPath).existsSync(), isFalse);
    }
    if (Platform.isMacOS) {
      expect(tempDirectory.listSync().whereType<File>(), isEmpty);
    }
  });

  test(
    'empty macOS recordings remove their temporary file',
    () async {
      final platform = _FakeRecordPlatform();
      RecordPlatform.instance = platform;
      final service = LocalChatAttachmentService();
      await service.startVoiceRecording();

      expect(await service.stopVoiceRecording(), isNull);
      expect(tempDirectory.listSync().whereType<File>(), isEmpty);
    },
    skip: Platform.isMacOS
        ? false
        : 'Requires macOS audio capture through a recording stream',
  );

  test(
    'macOS recorder startup errors remove the temporary file',
    () async {
      RecordPlatform.instance = _FakeRecordPlatform(startStreamFails: true);
      final service = LocalChatAttachmentService();

      await expectLater(service.startVoiceRecording(), throwsStateError);
      expect(tempDirectory.listSync().whereType<File>(), isEmpty);
    },
    skip: Platform.isMacOS
        ? false
        : 'Requires macOS audio capture through a recording stream',
  );

  test(
    'macOS stream errors remove the partial recording',
    () async {
      final platform = _FakeRecordPlatform();
      RecordPlatform.instance = platform;
      final service = LocalChatAttachmentService();
      await service.startVoiceRecording();
      platform
        ..addStreamBytes([1, 2, 3, 4])
        ..addStreamError();

      await expectLater(service.stopVoiceRecording(), throwsStateError);
      expect(tempDirectory.listSync().whereType<File>(), isEmpty);
      await service.startVoiceRecording();
      platform.addStreamBytes([5, 6]);
      final attachment = await service.stopVoiceRecording();
      if (attachment == null) fail('Expected voice attachment.');
      expect(await File(attachment.localPath).readAsBytes(), hasLength(46));
    },
    skip: Platform.isMacOS
        ? false
        : 'Requires macOS audio capture through a recording stream',
  );

  test(
    'macOS recording enforces the attachment size limit',
    () async {
      final platform = _FakeRecordPlatform();
      RecordPlatform.instance = platform;
      final service = LocalChatAttachmentService();
      await service.startVoiceRecording();
      platform.addStreamBytes(Uint8List(25 * 1024 * 1024));

      await expectLater(
        service.stopVoiceRecording(),
        throwsA(isA<ChatAttachmentTooLargeException>()),
      );
      expect(tempDirectory.listSync().whereType<File>(), isEmpty);
    },
    skip: Platform.isMacOS
        ? false
        : 'Requires macOS audio capture through a recording stream',
  );

  test('waitForRecordedFile waits until recorder flushes file', () async {
    final dir = await Directory.systemTemp.createTemp('recording_test_');
    addTearDown(() async {
      final _ = await dir.delete(recursive: true);
    });

    final file = File('${dir.path}/voice.wav');
    final wait = LocalChatAttachmentRecording.waitForRecordedFile(
      file,
      timeout: const Duration(milliseconds: 200),
      pollInterval: const Duration(milliseconds: 10),
    );
    await Future<void>.delayed(const Duration(milliseconds: 30));
    final _ = await file.writeAsBytes([1, 2, 3]);

    expect(await wait, isTrue);
  });

  test('pcm16ToWav writes a playable wav header', () {
    final wav = LocalChatAttachmentRecording.pcm16ToWav(
      .fromList([1, 2, 3, 4]),
      sampleRate: 44100,
      channels: 1,
    );

    expect(String.fromCharCodes(wav.sublist(0, 4)), 'RIFF');
    expect(String.fromCharCodes(wav.sublist(8, 12)), 'WAVE');
    expect(String.fromCharCodes(wav.sublist(36, 40)), 'data');
    expect(wav.length, 48);
  });
}

class _FakeRecordPlatform({
  final bool isRecordingValue = false,
  final bool hasPermissionValue = true,
  final bool startStreamFails = false,
  final Stream<RecordState>? states,
  final Stream<RecordStop>? stops,
}) extends RecordPlatform {
  String? startPath;
  bool startStreamCalled = false;
  bool stopCalled = false;
  int resumeCount = 0;
  bool? active;
  RecordConfig? lastConfig;
  void Function(RecordConfig config)? configChangedHandler;
  StreamController<Uint8List>? _streamController;

  String? get outputPath => startPath;

  @override
  Future<void> create(String recorderId) => Future.value();

  @override
  Future<void> start(
    String recorderId,
    RecordConfig config, {
    required String path,
  }) async {
    lastConfig = config;
    startPath = path;
  }

  @override
  Future<Stream<Uint8List>> startStream(
    String recorderId,
    RecordConfig config,
  ) async {
    lastConfig = config;
    startStreamCalled = true;
    if (startStreamFails) throw StateError('recording start failed');

    final streamController = StreamController<Uint8List>();
    _streamController = streamController;

    return streamController.stream;
  }

  void addStreamBytes(List<int> bytes) {
    _streamController?.add(Uint8List.fromList(bytes));
  }

  void addStreamError() {
    _streamController?.addError(StateError('recording stream failed'));
  }

  Future<void> closeAudioStream() async {
    final _ = await _streamController?.close();
  }

  @override
  Future<String?> stop(String recorderId) async {
    stopCalled = true;
    final _ = await _streamController?.close();

    return startPath;
  }

  @override
  Future<void> pause(String recorderId) => Future.value();

  @override
  Future<void> resume(String recorderId) async {
    resumeCount++;
  }

  @override
  Future<bool> isRecording(String recorderId) async =>
      active ?? isRecordingValue;

  @override
  Future<bool> isPaused(String recorderId) async => false;

  @override
  Future<bool> hasPermission(String recorderId, {bool request = true}) async =>
      hasPermissionValue;

  @override
  Future<void> dispose(String recorderId) => Future.value();

  @override
  Future<Amplitude> getAmplitude(String recorderId) async {
    return Amplitude(current: 0, max: 0);
  }

  @override
  Future<bool> isEncoderSupported(
    String recorderId,
    AudioEncoder encoder,
  ) async => true;

  @override
  Future<List<InputDevice>> listInputDevices(String recorderId) async {
    return const [
      InputDevice(id: 'built-in', label: 'Built In', type: .builtIn),
    ];
  }

  @override
  Future<void> cancel(String recorderId) => Future.value();

  @override
  Stream<RecordState> onStateChanged(String recorderId) {
    return states ?? const Stream.empty();
  }

  @override
  Stream<RecordStop> onStopped(String recorderId) =>
      stops ?? const Stream.empty();

  @override
  void setOnConfigChanged(
    String recorderId,
    void Function(RecordConfig config)? handler,
  ) {
    configChangedHandler = handler;
  }
}
