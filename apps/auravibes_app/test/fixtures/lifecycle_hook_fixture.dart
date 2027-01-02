import 'dart:async';
import 'dart:io';

Future<void> main(List<String> args) async {
  switch (args[0]) {
    case 'stderr-secret':
      stdout.writeln('{"decision":"allow"}');
      stderr.write('token=private-stderr-secret');
      await stdout.flush();
      await stderr.flush();
      exit(int.parse(args[1]));
    case 'boundary':
      stdout.write('x' * 4096);
      stderr.write('y' * int.parse(args[1]));
    case 'utf8':
      stdout.write('😀' * 2049);
    case 'invalid-utf8':
      stdout.add([255]);
    case 'marker':
      await File(args[1]).writeAsString('executed');
      stdout.writeln('{"decision":"allow"}');
    case 'output-on-termination':
      ProcessSignal.sigterm.watch().listen((_) async {
        stdout.write('x' * 9000);
        await stdout.flush();
        exit(0);
      });
      await File(args[1]).writeAsString('ready');
      await Future<void>.delayed(const Duration(seconds: 10));
    case 'child-pipe':
      final child = await Process.start(Platform.resolvedExecutable, [
        Platform.script.toFilePath(),
        'wait',
      ], mode: ProcessStartMode.inheritStdio);
      await File(args[1]).writeAsString('${child.pid}');
      stdout.writeln('{"decision":"allow"}');
      await stdout.flush();
      exit(0);
    case 'stderr-limit':
      stderr.write('x' * 9000);
    case 'ignore-termination':
      ProcessSignal.sigterm.watch().listen((_) {});
      await File(args[1]).writeAsString('ready');
      await Future<void>.delayed(const Duration(seconds: 10));
    case 'wait':
      await Future<void>.delayed(const Duration(seconds: 10));
    default:
      throw ArgumentError('Unknown fixture: ${args[0]}');
  }
}
