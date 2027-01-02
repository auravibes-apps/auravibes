import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:image/image.dart' as img;

import 'measure.dart' as measure;

void check(bool condition, String message) {
  if (!condition) throw StateError(message);
}

void main() {
  final scratch = Directory.systemTemp.createTempSync('color-contrast-test-');
  try {
    final source = Directory('${scratch.path}/images')..createSync();
    final output = '${scratch.path}/output';
    final image = img.Image(width: 4, height: 2, numChannels: 4);
    for (var y = 0; y < 2; y++) {
      for (var x = 0; x < 4; x++) {
        image.setPixelRgba(
          x,
          y,
          x < 2 ? 0 : 255,
          x < 2 ? 0 : 255,
          x < 2 ? 0 : 255,
          255,
        );
      }
    }
    final bytes = img.encodePng(image);
    File('${source.path}/sample.png').writeAsBytesSync(bytes);
    final input = File('${scratch.path}/input.json');
    final data = <String, dynamic>{
      'shots': [
        {
          'key': 'sample',
          'title': 'Sample',
          'kind': 'app',
          'displayed_likes': '1',
          'file': 'sample.png',
          'expected_sha256': sha256.convert(bytes).toString(),
          'expected_dimensions': [4, 2],
          'patches': [
            {
              'id': 'tie',
              'theme': 'light',
              'roi': [0, 0, 4, 2],
              'selection': 'all',
              'notes': 'comma, note',
            },
            {
              'id': 'light',
              'theme': 'light',
              'roi': [0, 0, 4, 2],
              'selection': 'light',
              'notes': '',
            },
          ],
          'pairs': [
            {'foreground': 'tie', 'background': 'light', 'kind': 'text'},
          ],
        },
      ],
    };
    input.writeAsStringSync(jsonEncode(data));
    final script = File.fromUri(Platform.script).parent.uri
        .resolve('measure.dart')
        .toFilePath();
    ProcessResult invoke(String root, String destination) => Process.runSync(
      Platform.resolvedExecutable,
      [script, root, input.path, destination],
    );
    final result = invoke(source.path, output);
    check(result.exitCode == 0, 'Success failed: ${result.stderr}');
    check(
      (result.stdout as String).contains('measured 2 patches and 1 pairs'),
      'Wrong totals',
    );
    final resultData = jsonDecode(
      File('$output/measurements.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final shot = (resultData['shots'] as List).first as Map<String, dynamic>;
    final patches = shot['patches'] as List;
    check(
      patches[0]['hex'] == '#000000' && patches[0]['mode_fraction'] == 0.5,
      'Tie must preserve first color',
    );
    check(
      patches[0]['top_rgb'][1]['rgb'].toString() == '[255, 255, 255]',
      'Missing second color',
    );
    check(
      patches[1]['selected_count'] == 4 && patches[1]['hex'] == '#FFFFFF',
      'Light filter failed',
    );
    check(shot['pairs'][0]['ratio'] == 21, 'Contrast failed');
    check(
      File('$output/samples.csv').readAsStringSync().contains('"comma, note"'),
      'CSV escaping failed',
    );
    check(
      File('$output/measurement-tables.md')
          .readAsStringSync()
          .contains('21.00'),
      'Table missing ratio',
    );
    check(
      File('$output/computed-examples.json').existsSync(),
      'Missing computed examples',
    );
    final swatches = img.decodePng(
      File('$output/palette-swatches.png').readAsBytesSync(),
    );
    check(
      swatches != null && swatches.width == 1260 && swatches.height == 1390,
      'Invalid swatch image',
    );
    final historical = File.fromUri(Platform.script).parent;
    final historicalFile = File('${historical.path}/measurements.json');
    final historicalHash = sha256.convert(historicalFile.readAsBytesSync());
    final protected = invoke(source.path, historical.path);
    check(
      protected.exitCode != 0 &&
          (protected.stderr as String).contains('cannot overwrite'),
      'Historical artifacts directory must be protected',
    );
    if (!Platform.isWindows) {
      final alias = Link('${scratch.path}/historical-alias')
        ..createSync(historical.absolute.path);
      final viaAlias = invoke(source.path, alias.path);
      check(
        viaAlias.exitCode != 0 &&
            (viaAlias.stderr as String).contains('cannot overwrite'),
        'Symlink alias to historical artifacts must be protected',
      );
      final maliciousOutput = Directory('${scratch.path}/malicious')
        ..createSync();
      final sentinel = File('${maliciousOutput.path}/measurements.json')
        ..writeAsStringSync('unchanged');
      Link('${maliciousOutput.path}/palette-swatches.png')
          .createSync(historicalFile.absolute.path);
      final linkedFile = invoke(source.path, maliciousOutput.path);
      check(
        linkedFile.exitCode != 0 &&
            (linkedFile.stderr as String).contains('symbolic link'),
        'Symlinked output file must be rejected',
      );
      check(
        sentinel.readAsStringSync() == 'unchanged',
        'Symlink rejection must happen before any writes',
      );
      final hardLinkOutput = historical.parent.createTempSync(
        '.color-hardlink-test-',
      );
      try {
        final hardLink = File('${hardLinkOutput.path}/measurements.json');
        final linkResult = Process.runSync('ln', [
          historicalFile.absolute.path,
          hardLink.path,
        ]);
        check(
          linkResult.exitCode == 0,
          'Creating hard link failed: ${linkResult.stderr}',
        );
        check(
          FileSystemEntity.identicalSync(historicalFile.path, hardLink.path),
          'Hard link must share the historical file',
        );
        final priorSamples = File('${hardLinkOutput.path}/samples.csv')
          ..writeAsStringSync('previous samples');
        final blocked = Directory('${hardLinkOutput.path}/palette-swatches.png')
          ..createSync();
        final failedPublication = invoke(source.path, hardLinkOutput.path);
        check(
          failedPublication.exitCode != 0 &&
              (failedPublication.stderr as String).contains('regular file'),
          'A later destination directory must fail publication',
        );
        check(
          FileSystemEntity.identicalSync(historicalFile.path, hardLink.path) &&
              sha256.convert(historicalFile.readAsBytesSync()) ==
                  historicalHash,
          'Rollback must restore the original hard link',
        );
        check(
          priorSamples.readAsStringSync() == 'previous samples' &&
              blocked.existsSync() &&
              !File('${hardLinkOutput.path}/computed-examples.json')
                  .existsSync(),
          'Rollback must restore prior outputs and leave missing outputs absent',
        );
        blocked.deleteSync();
        var installFailureObserved = false;
        try {
          measure.run(
            source.path,
            input.path,
            hardLinkOutput.path,
            beforeInstall: (name) {
              if (name != 'pairs.csv') return;
              check(
                !FileSystemEntity.identicalSync(
                      historicalFile.path,
                      hardLink.path,
                    ) &&
                    File('${hardLinkOutput.path}/computed-examples.json')
                        .existsSync(),
                'Failure must occur after earlier files are installed',
              );
              Directory('${hardLinkOutput.path}/pairs.csv').createSync();
            },
          );
        } on FileSystemException {
          installFailureObserved = true;
        }
        check(
          installFailureObserved,
          'Installation must fail at the blocked destination',
        );
        check(
          FileSystemEntity.identicalSync(historicalFile.path, hardLink.path) &&
              sha256.convert(historicalFile.readAsBytesSync()) ==
                  historicalHash &&
              priorSamples.readAsStringSync() == 'previous samples' &&
              !File('${hardLinkOutput.path}/computed-examples.json')
                  .existsSync(),
          'Failed installation must restore prior files and remove new files',
        );
        Directory('${hardLinkOutput.path}/pairs.csv').deleteSync();
        final hardLinkResult = invoke(source.path, hardLinkOutput.path);
        check(
          hardLinkResult.exitCode == 0,
          'Hard link output failed: ${hardLinkResult.stderr}',
        );
        check(
          !FileSystemEntity.identicalSync(historicalFile.path, hardLink.path),
          'Output must replace the hard link',
        );
        check(
          sha256.convert(historicalFile.readAsBytesSync()) == historicalHash,
          'Hard link output modified historical measurements',
        );
        check(
          (jsonDecode(hardLink.readAsStringSync()) as Map)['shots'] != null,
          'Hard link output missing new measurements',
        );
      } finally {
        hardLinkOutput.deleteSync(recursive: true);
      }
    }
    check(
      sha256.convert(historicalFile.readAsBytesSync()) == historicalHash,
      'Historical measurements were modified',
    );
    final shotInput = (data['shots'] as List).first as Map<String, dynamic>;
    for (final format in [img.Format.uint8, img.Format.uint16]) {
      final gray = img.Image(
        width: 4,
        height: 2,
        numChannels: 1,
        format: format,
      );
      for (var y = 0; y < 2; y++) {
        for (var x = 0; x < 4; x++) {
          gray.setPixelR(x, y, format == img.Format.uint8 ? 128 : 32896);
        }
      }
      final grayBytes = img.encodePng(gray);
      File('${source.path}/sample.png').writeAsBytesSync(grayBytes);
      shotInput['expected_sha256'] = sha256.convert(grayBytes).toString();
      (shotInput['patches'] as List)[1]['selection'] = 'all';
      input.writeAsStringSync(jsonEncode(data));
      final result = invoke(source.path, output);
      check(result.exitCode == 0, 'Grayscale failed: ${result.stderr}');
      final value = jsonDecode(
        File('$output/measurements.json').readAsStringSync(),
      );
      check(
        value['shots'][0]['patches'][0]['hex'] == '#808080',
        'Grayscale $format was not converted to RGB',
      );
    }
    final nearOpaque = img.Image(
      width: 4,
      height: 2,
      numChannels: 4,
      format: img.Format.uint16,
    );
    for (var y = 0; y < 2; y++) {
      for (var x = 0; x < 4; x++) {
        nearOpaque.setPixelRgba(x, y, 32768, 32768, 32768, 65534);
      }
    }
    final nearOpaqueBytes = img.encodePng(nearOpaque);
    File('${source.path}/sample.png').writeAsBytesSync(nearOpaqueBytes);
    shotInput['expected_sha256'] = sha256.convert(nearOpaqueBytes).toString();
    input.writeAsStringSync(jsonEncode(data));
    final nearOpaqueResult = invoke(source.path, output);
    check(
      nearOpaqueResult.exitCode == 0,
      '16-bit alpha must match Pillow RGBA conversion: ${nearOpaqueResult.stderr}',
    );
    File('${source.path}/sample.png').writeAsBytesSync(bytes);
    (shotInput['patches'] as List)[1]['selection'] = 'light';

    final missingOutput = '${scratch.path}/missing-output';
    final missing = invoke('${scratch.path}/missing', missingOutput);
    check(
      missing.exitCode != 0 &&
          (missing.stderr as String).contains('sample.png'),
      'Missing input must fail clearly',
    );
    check(!Directory(missingOutput).existsSync(), 'Failure wrote output');
    shotInput['expected_sha256'] = 'wrong';
    input.writeAsStringSync(jsonEncode(data));
    final mismatch = invoke(source.path, missingOutput);
    check(
      mismatch.exitCode != 0 &&
          (mismatch.stderr as String).contains('source bytes differ'),
      'Hash mismatch must fail clearly',
    );
    check(!Directory(missingOutput).existsSync(), 'Hash mismatch wrote output');
    shotInput['expected_sha256'] = sha256.convert(bytes).toString();
    final inputPatches = shotInput['patches'] as List;
    inputPatches[0]['selection'] = 'mid';
    input.writeAsStringSync(jsonEncode(data));
    final empty = invoke(source.path, missingOutput);
    check(
      empty.exitCode != 0 &&
          (empty.stderr as String).contains('empty foreground filter'),
      'Empty selection must fail clearly',
    );
    inputPatches[0]['selection'] = 'all';
    image.setPixelRgba(0, 0, 0, 0, 0, 0);
    final transparent = img.encodePng(image);
    File('${source.path}/sample.png').writeAsBytesSync(transparent);
    shotInput['expected_sha256'] = sha256.convert(transparent).toString();
    input.writeAsStringSync(jsonEncode(data));
    final alpha = invoke(source.path, missingOutput);
    check(
      alpha.exitCode != 0 &&
          (alpha.stderr as String).contains('must be opaque'),
      'Transparent ROI must fail clearly',
    );
    check(!Directory(missingOutput).existsSync(), 'Invalid ROI wrote output');
    print('Color measurement success and failure checks passed.');
  } finally {
    scratch.deleteSync(recursive: true);
  }
}
