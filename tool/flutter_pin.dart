import 'dart:convert';
import 'dart:io';

void main() {
  try {
    final config = jsonDecode(File('.fvmrc').readAsStringSync());
    final pin = config is Map ? config['flutter'] : null;
    if (pin is! String || pin.trim().isEmpty) {
      throw const FormatException('.fvmrc is missing a valid flutter version');
    }
    stdout.writeln(pin.trim());
  } on FileSystemException catch (error) {
    stderr.writeln('Could not read .fvmrc: ${error.message}');
    exitCode = 1;
  } on FormatException catch (error) {
    stderr.writeln('Invalid .fvmrc: ${error.message}');
    exitCode = 1;
  }
}
