import 'dart:async';
import 'dart:io';

import 'package:auravibes_app/domain/entities/message_tool_call_entity.dart';
import 'package:auravibes_app/features/chats/models/conversation_archive.dart';
import 'package:auravibes_app/features/chats/services/chat_attachment_modality.dart';
import 'package:auravibes_app/providers/app_providers.dart';
import 'package:flutter/foundation.dart';
import 'package:logging/logging.dart';
import 'package:mime/mime.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:riverpod/riverpod.dart';
import 'package:uuid/v7.dart';

final _logger = Logger('local_chat_attachment_service');
const _macRecordingSampleRate = 44100;
const _macRecordingChannels = 1;
const _wavFormatChunkOffset = 16;
const _wavHeaderSize = 44;
const _mimeHeaderLength = 12;
const int _maxToolResultAttachmentBytes = 5 * 1024 * 1024;

typedef _ToolResultAttachmentRequest = ({
  Uint8List bytes,
  String fileName,
  String mimeType,
  String toolCallId,
});

@visibleForTesting
typedef LocalChatAttachmentWriter = Future<void> Function(
  File file,
  Uint8List bytes,
);

mixin _LocalAttachmentFiles {
  LocalChatAttachmentServiceIo get _attachmentService;

  Future<MessageAttachmentToCreate> copyIntoAppStorage(
    String sourcePath, {
    String? displayName,
  }) => _copyIntoAppStorage(_attachmentService, sourcePath, displayName);

  Future<MessageAttachmentToCreate> copyBytesIntoAppStorage(
    Uint8List bytes, {
    required String fileName,
    required String displayName,
  }) => _copyBytesIntoAppStorage(_attachmentService, (
    bytes: bytes,
    fileName: fileName,
    displayName: displayName,
  ));

  Future<Uint8List> readAttachmentBytes(String localPath) =>
      File(localPath).readAsBytes();

  Future<MessageAttachmentToCreate> createArchiveAttachment(
    ConversationArchiveAttachment attachment,
  ) => _createArchiveAttachment(_attachmentService, attachment);
}

class LocalChatAttachmentServiceIo({
  AudioRecorder? recorder,
  final String storageNamespace = 'auravibes_app',
  @visibleForTesting LocalChatAttachmentWriter? attachmentWriter,
}) with _LocalAttachmentFiles {
  final LocalChatAttachmentWriter? _attachmentWriter = attachmentWriter;

  // Defer platform-channel setup until voice recording is requested.
  AudioRecorder? _recorder = recorder;
  String? _recordingPath;
  Future<void>? _recordingStart;
  bool _recordingInterrupted = false;
  RandomAccessFile? _recordingFile;
  int _recordingByteCount = 0;
  Future<void>? _recordingWrite;
  Completer<({Object error, StackTrace stack})?>? _recordingStreamDone;
  StreamSubscription<void>? _recordingStreamSubscription;
  Stream<bool> get voiceRecordingPaused => _recorderOrCreate
      .onStateChanged()
      .where(
        (state) => state == RecordState.pause || state == RecordState.record,
      )
      .map((state) => state == RecordState.pause);

  Stream<bool> get voiceRecordingInterruptions => _recorderOrCreate
      .onStopped()
      .where((event) => event.reason != RecordStopReason.stop)
      .asyncMap((event) => _handleVoiceInterruption(this, event))
      .where((interrupted) => interrupted);

  AudioRecorder get _recorderOrCreate => _recorder ??= .new();

  @override
  LocalChatAttachmentServiceIo get _attachmentService => this;

  Future<MessageAttachmentToCreate> createToolResultAttachment({
    required Uint8List bytes,
    required String fileName,
    required String mimeType,
    required String toolCallId,
  }) => _createToolResultAttachment(this, (
    bytes: bytes,
    fileName: fileName,
    mimeType: mimeType,
    toolCallId: toolCallId,
  ));

  Future<void> startVoiceRecording() {
    final start = _startVoiceRecording(this);
    _recordingStart = start;

    return start;
  }

  Future<void> resumeVoiceRecording() => _recorderOrCreate.resume();

  Future<MessageAttachmentToCreate?> stopVoiceRecording() =>
      _stopVoiceRecording(this);

  Future<void> cancelVoiceRecording() => _cancelVoiceRecording(this);

  Future<void> deleteAttachment(String localPath) async {
    final draftDirectory = (await _draftDirectory()).path;
    if (!p.isWithin(draftDirectory, p.normalize(localPath))) return;

    final file = File(localPath);
    if (file.existsSync()) {
      final _ = await file.delete();
    }
  }
}

Future<bool> _recordingStartSucceeded(Future<void> start) async {
  try {
    await start;
  } on Object {
    return false;
  }

  return true;
}

Future<bool> _handleVoiceInterruption(
  LocalChatAttachmentServiceIo service,
  RecordStop event,
) async {
  final start = service._recordingStart;
  if (start == null || !await _recordingStartSucceeded(start)) return false;
  if (!identical(start, service._recordingStart)) return false;

  return await _markVoiceInterruption(service, event);
}

Future<bool> _markVoiceInterruption(
  LocalChatAttachmentServiceIo service,
  RecordStop event,
) async {
  final path = service._recordingPath;
  if (path == null || await service._recorderOrCreate.isRecording()) {
    return false;
  }
  if (path != service._recordingPath) return false;
  service._recordingInterrupted = true;
  if (service._recordingStreamSubscription == null) {
    service._recordingPath = event.path ?? path;
  }

  return true;
}

typedef _AttachmentSource = ({
  File file,
  String fileName,
  int sizeBytes,
  String mimeType,
});
typedef _DroppedFileRequest = ({
  Uint8List bytes,
  String fileName,
  String displayName,
});

Future<MessageAttachmentToCreate> _copyIntoAppStorage(
  LocalChatAttachmentServiceIo service,
  String sourcePath,
  String? displayName,
) async {
  final source = await _readAttachmentSource(sourcePath);
  _ensureAttachmentSize(source.sizeBytes);
  final localPath = await _newAttachmentPath(service, source.fileName);
  final copied = await source.file.copy(localPath);

  return _newAttachment(copied, source, displayName);
}

Future<MessageAttachmentToCreate> _copyBytesIntoAppStorage(
  LocalChatAttachmentServiceIo service,
  _DroppedFileRequest request,
) async {
  _ensureAttachmentSize(request.bytes.length);
  final localPath = await _newAttachmentPath(service, 'attachment');
  final file = File(localPath);
  await _writeArchiveAttachment(service, file, request.bytes);
  final source = _droppedFileSource(file, request);

  return _newAttachment(file, source, request.displayName);
}

_AttachmentSource _droppedFileSource(File file, _DroppedFileRequest request) {
  final fileName = _safeAttachmentFileName(request.fileName);

  return (
    file: file,
    fileName: fileName,
    sizeBytes: request.bytes.length,
    mimeType: _attachmentMimeType(fileName, request.bytes),
  );
}

String _attachmentMimeType(String fileName, Uint8List bytes) =>
    lookupMimeType(
      fileName,
      headerBytes: bytes.take(_mimeHeaderLength).toList(),
    ) ??
    'application/octet-stream';

String _safeAttachmentFileName(String fileName) {
  final safeFileName = p.posix
      .basename(fileName.replaceAll(r'\', '/'))
      .replaceAll(RegExp(r'[<>:"|?*\u0000-\u001F]'), '_')
      .replaceFirst(RegExp(r'[ .]+$'), '');

  return safeFileName.isEmpty || safeFileName == '.'
      ? 'attachment'
      : safeFileName;
}

Future<MessageAttachmentToCreate> _createArchiveAttachment(
  LocalChatAttachmentServiceIo service,
  ConversationArchiveAttachment attachment,
) async {
  final fileName = _archiveAttachmentFileName(attachment.fileName);
  _ensureAttachmentSize(attachment.bytes.length);
  final localPath = await _newAttachmentPath(service, fileName);
  await _writeArchiveAttachment(service, .new(localPath), attachment.bytes);
  final mimeType = _archiveAttachmentMimeType(fileName, attachment);

  return _archiveAttachmentToCreate(attachment, localPath, fileName, mimeType);
}

Future<MessageAttachmentToCreate> _createToolResultAttachment(
  LocalChatAttachmentServiceIo service,
  _ToolResultAttachmentRequest request,
) async {
  final fileName = _validateToolResultAttachmentRequest(request);
  final mimeType = _toolResultAttachmentMimeType(request, fileName);
  final localPath = await _newAttachmentPath(service, fileName);
  await _writeArchiveAttachment(service, .new(localPath), request.bytes);

  return _toolResultAttachmentEntity(request, fileName, mimeType, localPath);
}

String _validateToolResultAttachmentRequest(
  _ToolResultAttachmentRequest request,
) {
  final fileName = _archiveAttachmentFileName(request.fileName);
  _validateToolResultToolCallId(request.toolCallId);
  _validateToolResultImage(request.bytes, request.mimeType);

  return fileName;
}

void _validateToolResultToolCallId(String toolCallId) {
  if (toolCallId.isEmpty) throw ArgumentError.value(toolCallId, 'toolCallId');
}

void _validateToolResultImage(Uint8List bytes, String mimeType) {
  if (bytes.isEmpty) throw ArgumentError.value(bytes, 'bytes');
  if (bytes.length > _maxToolResultAttachmentBytes) {
    throw const ChatAttachmentTooLargeException();
  }
  if (!mimeType.toLowerCase().startsWith('image/')) {
    throw ArgumentError.value(mimeType, 'mimeType');
  }
}

String _toolResultAttachmentMimeType(
  _ToolResultAttachmentRequest request,
  String fileName,
) {
  final mimeType =
      lookupMimeType(
        fileName,
        headerBytes: request.bytes.take(_mimeHeaderLength).toList(),
      ) ??
      request.mimeType;
  if (!mimeType.toLowerCase().startsWith('image/')) {
    throw ArgumentError.value(mimeType, 'mimeType');
  }

  return mimeType;
}

MessageAttachmentToCreate _toolResultAttachmentEntity(
  _ToolResultAttachmentRequest request,
  String fileName,
  String mimeType,
  String localPath,
) => MessageAttachmentToCreate(
  localPath: localPath,
  fileName: fileName,
  displayName: fileName,
  mimeType: mimeType,
  modality: ChatAttachmentModality.forMimeType(mimeType),
  sizeBytes: request.bytes.length,
  toolCallId: request.toolCallId,
);

MessageAttachmentToCreate _archiveAttachmentToCreate(
  ConversationArchiveAttachment attachment,
  String localPath,
  String fileName,
  String mimeType,
) => MessageAttachmentToCreate(
  localPath: localPath,
  fileName: fileName,
  displayName: attachment.displayName,
  mimeType: mimeType,
  modality: ChatAttachmentModality.forMimeType(mimeType),
  sizeBytes: attachment.bytes.length,
  toolCallId: attachment.toolCallId,
);

String _archiveAttachmentFileName(String value) {
  final fileName = p.posix.basename(value.replaceAll(r'\', '/'));
  if (fileName.isEmpty || fileName != value) {
    throw ArgumentError.value(value, 'fileName');
  }

  return fileName;
}

Future<void> _writeArchiveAttachment(
  LocalChatAttachmentServiceIo service,
  File file,
  Uint8List bytes,
) async {
  try {
    final writer = service._attachmentWriter;
    if (writer == null) {
      final _ = await file.writeAsBytes(bytes, flush: true);
    } else {
      await writer(file, bytes);
    }
  } on Object {
    await _deletePartialArchiveAttachment(file);
    rethrow;
  }
}

Future<void> _deletePartialArchiveAttachment(File file) async {
  try {
    final _ = await file.delete();
  } on FileSystemException {
    // Preserve original write error when partial-file cleanup fails.
  }
}

String _archiveAttachmentMimeType(
  String fileName,
  ConversationArchiveAttachment attachment,
) =>
    lookupMimeType(
      fileName,
      headerBytes: attachment.bytes.take(_mimeHeaderLength).toList(),
    ) ??
    attachment.mimeType;

void _ensureAttachmentSize(int sizeBytes) {
  if (sizeBytes > ChatAttachmentModality.maxChatAttachmentBytes) {
    throw const ChatAttachmentTooLargeException();
  }
}

Future<String> _newAttachmentPath(
  LocalChatAttachmentServiceIo service,
  String fileName,
) async {
  final attachmentDirectory = await service._draftDirectory();
  final createdDirectory = await attachmentDirectory.create(recursive: true);

  return p.join(
    createdDirectory.path,
    '${const UuidV7().generate()}-$fileName',
  );
}

MessageAttachmentToCreate _newAttachment(
  File copied,
  _AttachmentSource source,
  String? displayName,
) => MessageAttachmentToCreate(
  localPath: copied.path,
  fileName: source.fileName,
  displayName: displayName ?? source.fileName,
  mimeType: source.mimeType,
  modality: ChatAttachmentModality.forMimeType(source.mimeType),
  sizeBytes: source.sizeBytes,
);

Future<_AttachmentSource> _readAttachmentSource(String sourcePath) async {
  final file = File(sourcePath);
  final sizeBytes = await file.length();
  final headerBytes = await file
      .openRead(0, _mimeHeaderLength)
      .expand((bytes) => bytes)
      .toList();

  return (
    file: file,
    fileName: p.basename(sourcePath),
    sizeBytes: sizeBytes,
    mimeType:
        lookupMimeType(sourcePath, headerBytes: headerBytes) ??
        'application/octet-stream',
  );
}

Future<void> _startVoiceRecording(LocalChatAttachmentServiceIo service) async {
  if (await service._recorderOrCreate.isRecording()) return;

  service._recordingInterrupted = false;

  await _ensureRecordingPermission(service._recorderOrCreate);
  final device = await _recordingInputDevice(service._recorderOrCreate);
  final path = await _newRecordingPath(service);
  service._recordingPath = path;
  try {
    await _startRecordingForPlatform(service, device, path);
  } on Object {
    service._recordingPath = null;
    rethrow;
  }
}

Future<void> _startRecordingForPlatform(
  LocalChatAttachmentServiceIo service,
  InputDevice? device,
  String path,
) async {
  if (Platform.isMacOS) {
    await service._startMacVoiceRecording(device);

    return;
  }
  await _startStandardVoiceRecording(service._recorderOrCreate, device, path);
}

Future<InputDevice?> _recordingInputDevice(AudioRecorder recorder) async {
  final devices = await recorder.listInputDevices();
  _logger.fine('Voice recording input devices detected: ${devices.length}');

  return _preferredInputDevice(devices);
}

Future<void> _startStandardVoiceRecording(
  AudioRecorder recorder,
  InputDevice? device,
  String path,
) async {
  await recorder.start(
    .new(encoder: AudioEncoder.wav, device: device),
    path: path,
  );
  _logger.fine('Started voice recording');
}

Future<void> _ensureRecordingPermission(AudioRecorder recorder) async {
  if (await recorder.hasPermission()) return;

  _logger.warning('Microphone permission was denied');
  throw const ChatMicrophonePermissionDeniedException();
}

InputDevice? _preferredInputDevice(List<InputDevice> devices) {
  if (!Platform.isMacOS) return null;

  for (final device in devices) {
    if (device.type == InputDeviceType.builtIn) return device;
  }

  return null;
}

Future<String> _newRecordingPath(LocalChatAttachmentServiceIo service) async {
  final directory = await service._temporaryRoot();
  final createdDirectory = await directory.create(recursive: true);

  return p.join(createdDirectory.path, '${const UuidV7().generate()}.wav');
}

Future<MessageAttachmentToCreate?> _stopVoiceRecording(
  LocalChatAttachmentServiceIo service,
) async {
  String? path;
  try {
    path = service._recordingStreamSubscription == null
        ? await _stopStandardVoiceRecording(service)
        : await service._stopMacVoiceRecording();
  } finally {
    service
      .._recordingPath = null
      .._recordingInterrupted = false;
  }
  if (path == null) {
    _logger.warning('Voice recording stop returned no path');

    return null;
  }

  return await _createStoppedVoiceAttachment(service, path);
}

Future<String?> _stopStandardVoiceRecording(
  LocalChatAttachmentServiceIo service,
) async {
  if (service._recordingInterrupted) return service._recordingPath;

  return await service._recorderOrCreate.stop() ?? service._recordingPath;
}

Future<MessageAttachmentToCreate?> _createStoppedVoiceAttachment(
  LocalChatAttachmentServiceIo service,
  String path,
) async {
  final file = File(path);
  if (!await LocalChatAttachmentRecording.waitForRecordedFile(file)) {
    _logger.warning('Voice recording file was not ready');

    return null;
  }

  try {
    final attachment = await service.copyIntoAppStorage(path);
    _logger.fine('Created voice attachment');

    return attachment;
  } finally {
    if (file.existsSync()) file.deleteSync();
  }
}

Future<void> _cancelVoiceRecording(LocalChatAttachmentServiceIo service) async {
  String? path;
  try {
    path = service._recordingStreamSubscription == null
        ? await _stopStandardVoiceRecording(service)
        : await service._cancelMacVoiceRecording();
  } finally {
    service
      .._recordingPath = null
      .._recordingInterrupted = false;
  }
  if (path == null) return;

  final file = File(path);
  if (file.existsSync()) file.deleteSync();
}

extension on LocalChatAttachmentServiceIo {
  Future<Directory> _temporaryRoot() async {
    final directory = await getTemporaryDirectory();
    if (storageNamespace == 'auravibes_app') return directory;

    return Directory(p.join(directory.path, storageNamespace));
  }

  Future<Directory> _draftDirectory() async {
    final root = await _temporaryRoot();

    return Directory(p.join(root.path, 'chat_attachments_draft'));
  }

  Future<void> _startMacVoiceRecording(InputDevice? device) async {
    final path = _recordingPath;
    if (path == null) throw StateError('Missing recording path');

    final file = await File(path).open(mode: .write);
    try {
      final stream = await _startMacRecordingStream(
        _recorderOrCreate,
        file,
        device,
      );
      _recordingFile = file;
      _attachRecordingStream(stream, file);
    } on Object {
      await _cleanupFailedRecordingStart(this, file, path);
      rethrow;
    }
  }

  void _attachRecordingStream(Stream<Uint8List> stream, RandomAccessFile file) {
    final done = Completer<({Object error, StackTrace stack})?>();
    _recordingStreamDone = done;
    _recordingByteCount = 0;
    _recordingStreamSubscription = _subscribeRecordingStream(
      this,
      stream,
      file,
      done,
    );
    _logger.fine('Started voice stream recording');
  }

  Future<String?> _stopMacVoiceRecording() async {
    final path = _recordingPath;
    try {
      final length = await _stopMacVoiceStream(save: true);
      if (path == null || length == 0) {
        _logger.warning('Voice stream stopped without audio bytes');
        await _deleteRecordingPath(path);

        return null;
      }
      _logger.fine('Voice stream captured $length PCM bytes');

      return path;
    } on Object {
      if (path != null) await _deletePartialArchiveAttachment(.new(path));
      rethrow;
    }
  }

  Future<String?> _cancelMacVoiceRecording() async {
    final path = _recordingPath;
    try {
      final _ = await _stopMacVoiceStream(save: false);
    } on Object {
      if (path != null) await _deletePartialArchiveAttachment(.new(path));
      rethrow;
    }
    if (path != null) {
      final _ = await File(path).delete();
    }

    return null;
  }

  Future<int> _stopMacVoiceStream({required bool save}) async {
    final file = _recordingFile;
    final done = _recordingStreamDone;
    if (file == null || done == null) {
      throw StateError('Missing recording stream');
    }
    try {
      if (!_recordingInterrupted) {
        final _ = await _recorderOrCreate.stop();
      }
      await _waitForRecordingStream(this, done, save);
      if (save && _recordingByteCount > 0) {
        await _writeRecordingHeader(this, file);
      }

      return _recordingByteCount;
    } finally {
      await _closeRecordingStream(this, file);
    }
  }
}

Future<void> _cleanupFailedRecordingStart(
  LocalChatAttachmentServiceIo service,
  RandomAccessFile file,
  String path,
) async {
  await file.close();
  await _deletePartialArchiveAttachment(.new(path));
  service._recordingPath = null;
}

StreamSubscription<void> _subscribeRecordingStream(
  LocalChatAttachmentServiceIo service,
  Stream<Uint8List> stream,
  RandomAccessFile file,
  Completer<({Object error, StackTrace stack})?> done,
) => stream
    .asyncMap((bytes) => _writeRecordingChunk(service, file, bytes))
    .listen(
      null,
      onError: (Object error, StackTrace stack) =>
          _completeRecordingStream(done, (error: error, stack: stack)),
      onDone: () => _completeRecordingStream(done, null),
      cancelOnError: true,
    );

Future<void> _closeRecordingStream(
  LocalChatAttachmentServiceIo service,
  RandomAccessFile file,
) async {
  try {
    await service._recordingStreamSubscription?.cancel();
    await service._recordingWrite;
  } finally {
    await file.close();
    service
      .._recordingFile = null
      .._recordingWrite = null
      .._recordingStreamSubscription = null
      .._recordingStreamDone = null;
  }
}

Future<void> _deleteRecordingPath(String? path) async {
  if (path == null) return;
  final _ = await File(path).delete();
}

Future<Stream<Uint8List>> _startMacRecordingStream(
  AudioRecorder recorder,
  RandomAccessFile file,
  InputDevice? device,
) async {
  final _ = await file.writeFrom(Uint8List(_wavHeaderSize));

  return await recorder.startStream(
    .new(
      encoder: AudioEncoder.pcm16bits,
      numChannels: _macRecordingChannels,
      device: device,
    ),
  );
}

void _completeRecordingStream(
  Completer<({Object error, StackTrace stack})?> done,
  ({Object error, StackTrace stack})? result,
) {
  if (!done.isCompleted) done.complete(result);
}

Future<void> _writeRecordingChunk(
  LocalChatAttachmentServiceIo service,
  RandomAccessFile file,
  Uint8List bytes,
) async {
  _ensureAttachmentSize(
    service._recordingByteCount + bytes.length + _wavHeaderSize,
  );
  final write = _writeRecordingBytes(service, file, bytes);
  service._recordingWrite = write;
  await write;
}

Future<void> _writeRecordingBytes(
  LocalChatAttachmentServiceIo service,
  RandomAccessFile file,
  Uint8List bytes,
) async {
  final _ = await file.writeFrom(bytes);
  service._recordingByteCount += bytes.length;
}

Future<void> _waitForRecordingStream(
  LocalChatAttachmentServiceIo service,
  Completer<({Object error, StackTrace stack})?> done,
  bool save,
) async {
  ({Object error, StackTrace stack})? error;
  try {
    error = await done.future.timeout(const Duration(milliseconds: 500));
  } on TimeoutException {
    if (!service._recordingInterrupted || !save) rethrow;
    await _recoverRecordingStreamTimeout(service);
  }
  if (error == null) return;
  _handleRecordingStreamError(service, error, save);
}

void _handleRecordingStreamError(
  LocalChatAttachmentServiceIo service,
  ({Object error, StackTrace stack}) error,
  bool save,
) {
  if (!service._recordingInterrupted ||
      service._recordingByteCount == 0 ||
      !save) {
    Error.throwWithStackTrace(error.error, error.stack);
  }
  _logger.warning(
    'Voice stream ended after capturing audio',
    error.error,
    error.stack,
  );
}

Future<void> _recoverRecordingStreamTimeout(
  LocalChatAttachmentServiceIo service,
) async {
  await service._recordingStreamSubscription?.cancel();
  await service._recordingWrite;
}

Future<void> _writeRecordingHeader(
  LocalChatAttachmentServiceIo service,
  RandomAccessFile file,
) async {
  final header = _wavBytes(.new(0));
  _writeWavHeader(
    _wavHeaderRequest(header, service._recordingByteCount, (
      sampleRate: _macRecordingSampleRate,
      channels: _macRecordingChannels,
    )),
  );
  final _ = await file.setPosition(0);
  final _ = await file.writeFrom(header);
}

// ignore: unused-code, conditional export implementation used on IO platforms.
typedef LocalChatAttachmentService = LocalChatAttachmentServiceIo;

// ignore: unused-code, conditional export implementation used on IO platforms.
final localChatAttachmentServiceProvider = Provider<LocalChatAttachmentService>(
  (ref) => LocalChatAttachmentServiceIo(
    storageNamespace: ref.watch(appStorageNamespaceProvider),
  ),
);

abstract final class LocalChatAttachmentRecording {
  @visibleForTesting
  static Future<bool> waitForRecordedFile(
    File file, {
    Duration timeout = const Duration(seconds: 1),
    Duration pollInterval = const Duration(milliseconds: 50),
  }) async {
    final deadline = DateTime.now().add(timeout);
    while (DateTime.now().isBefore(deadline)) {
      if (file.existsSync() && file.lengthSync() > 0) return true;
      await Future<void>.delayed(pollInterval);
    }

    return file.existsSync() && file.lengthSync() > 0;
  }

  @visibleForTesting
  static Uint8List pcm16ToWav(
    Uint8List pcmBytes, {
    required int sampleRate,
    required int channels,
  }) {
    final format = (sampleRate: sampleRate, channels: channels);
    final bytes = _wavBytes(pcmBytes);
    _writeWavHeader(_wavHeaderRequest(bytes, pcmBytes.length, format));

    return bytes;
  }
}

typedef _WavFormat = ({int sampleRate, int channels});

const _wavDataChunkOffset = 36;
const _wavFormatChunkSize = 16;
const _pcmFormat = 1;
const _waveFormatOffset = 8;
const _waveFormatChunkOffset = 12;

Uint8List _wavBytes(Uint8List pcmBytes) {
  return Uint8List(pcmBytes.length + _wavHeaderSize)
    ..setAll(0, 'RIFF'.codeUnits)
    ..setAll(_waveFormatOffset, 'WAVE'.codeUnits)
    ..setAll(_waveFormatChunkOffset, 'fmt '.codeUnits)
    ..setAll(_wavDataChunkOffset, 'data'.codeUnits)
    ..setAll(_wavHeaderSize, pcmBytes);
}

_WavHeaderRequest _wavHeaderRequest(
  Uint8List bytes,
  int dataLength,
  _WavFormat format,
) => _WavHeaderData(bytes, dataLength, format).value;

typedef _WavHeaderRequest = ({
  ByteData data,
  int dataLength,
  int blockAlign,
  int byteRate,
  int channels,
  int sampleRate,
  int dataChunkOffset,
  int fmtChunkSize,
  int pcmFormat,
  int bitsPerSample,
});

class _WavHeaderData {
  new(Uint8List bytes, int dataLength, _WavFormat format)
    : value = (
        data: ByteData.sublistView(bytes),
        dataLength: dataLength,
        blockAlign: format.channels * _bitsPerSample ~/ _bytesPerSample,
        byteRate:
            format.sampleRate *
            format.channels *
            _bitsPerSample ~/
            _bytesPerSample,
        channels: format.channels,
        sampleRate: format.sampleRate,
        dataChunkOffset: _wavDataChunkOffset,
        fmtChunkSize: _wavFormatChunkSize,
        pcmFormat: _pcmFormat,
        bitsPerSample: _bitsPerSample,
      );

  final _WavHeaderRequest value;
}

const _bitsPerSample = 16;
const _bytesPerSample = 8;

void _writeWavHeader(_WavHeaderRequest request) {
  _writeRiffHeader(request);
  _writeFormatHeader(request);
  _writeDataHeader(request);
}

void _writeRiffHeader(_WavHeaderRequest request) => request.data.setUint32(
  4,
  request.dataLength + request.dataChunkOffset,
  .little,
);

void _writeFormatHeader(_WavHeaderRequest request) {
  request.data
    ..setUint32(_wavFormatChunkOffset, request.fmtChunkSize, .little)
    ..setUint16(20, request.pcmFormat, .little)
    ..setUint16(22, request.channels, .little)
    ..setUint32(24, request.sampleRate, .little)
    ..setUint32(28, request.byteRate, .little)
    ..setUint16(32, request.blockAlign, .little)
    ..setUint16(34, request.bitsPerSample, .little);
}

void _writeDataHeader(_WavHeaderRequest request) =>
    request.data.setUint32(40, request.dataLength, .little);
