import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:crypto/crypto.dart';
import 'package:image/image.dart' as img;

import 'contrast_math.dart';

typedef Data = Map<String, dynamic>;

const outputNames = [
  'measurements.json',
  'computed-examples.json',
  'samples.csv',
  'pairs.csv',
  'measurement-tables.md',
  'palette-swatches.png',
];

List<Data> records(dynamic value) => (value as List).cast<Data>();
List<int> integers(dynamic value) => (value as List).cast<int>();
String fixed(num value, int places) => value.toStringAsFixed(places);
String signed(num value) => '${value < 0 ? '' : '+'}${fixed(value, 4)}';

bool selected(List<int> rgb, String method) {
  final min = rgb.reduce(math.min);
  final max = rgb.reduce(math.max);
  return switch (method) {
    'all' => true,
    'dark' => max < 140,
    'light' => min >= 150,
    'mid' => min >= 70 && max < 220,
    _ => throw FormatException('Unknown selection: $method'),
  };
}

Data colorRecord(List<int> rgb) {
  final (l, a, b) = rgbLab(rgb);
  final c = math.sqrt(a * a + b * b);
  return {
    'rgb': rgb,
    'hex':
        '#${rgb.map((v) => v.toRadixString(16).padLeft(2, '0').toUpperCase()).join()}',
    'L': l,
    'C': c,
    'h': c < 0.001 ? null : (math.atan2(b, a) * 180 / math.pi) % 360,
    'a': a,
    'b': b,
    'Y': luminance(rgb),
  };
}

Data examples() {
  if (contrast([0, 0, 0], [255, 255, 255]) != 21 ||
      (rgbLab([255, 0, 0]).$1 - 0.627955).abs() >= 0.000001) {
    throw StateError('Color math identity failed');
  }
  for (final rgb in [
    [0, 0, 0],
    [255, 255, 255],
    [128, 128, 128],
    [255, 0, 0],
    [0, 255, 0],
    [0, 0, 255],
  ]) {
    final (l, a, b) = rgbLab(rgb);
    final (r, g, blue) = labLinear(l, a, b);
    final channels = [r, g, blue];
    for (var i = 0; i < 3; i++) {
      if ((channels[i] - linearize(rgb[i] / 255)).abs() >= 0.000001) {
        throw StateError('Color math inverse failed');
      }
    }
  }
  final counterexamples = <Data>[];
  for (final h in [30, 90, 140, 200, 270, 330]) {
    final (r, g, b) = lchLinear(0.57, 0.08, h.toDouble());
    if ([r, g, b].any((v) => v < 0 || v > 1))
      throw StateError('Color outside gamut');
    final y = 0.2126 * r + 0.7152 * g + 0.0722 * b;
    counterexamples.add({
      'h': h,
      'Y': y,
      'contrast_white': 1.05 / (y + 0.05),
      'Cmax_at_L_065': cmax(0.65, h.toDouble()),
    });
  }
  final ceilings = <Data>[];
  for (final l in [0.4, 0.5, 0.6, 0.65, 0.78, 0.85, 0.9, 0.95]) {
    var minimum = double.infinity;
    var hue = 0;
    for (var h = 0; h < 360; h++) {
      final c = cmax(l, h.toDouble());
      if (c < minimum) {
        minimum = c;
        hue = h;
      }
    }
    ceilings.add({'L': l, 'minimum_Cmax': minimum, 'limiting_hue_sample': hue});
  }
  return {
    'equal_LC_counterexamples': counterexamples,
    'hue_grid_step_degrees': 1,
    'sampled_srgb_chroma_ceilings': ceilings,
  };
}

String csvValue(dynamic value) {
  final text = value == null ? '' : value.toString();
  return text.contains(RegExp('[,\"\r\n]'))
      ? '"${text.replaceAll('"', '""')}"'
      : text;
}

String csv(List<String> fields, List<Data> rows) =>
    '${fields.join(',')}\n${rows.map((row) => fields.map((key) => csvValue(row[key])).join(',')).join('\n')}\n';

String tables(List<Data> shots) {
  final lines = <String>[];
  for (final shot in shots) {
    lines.addAll([
      '## ${shot['title']}',
      '',
      '| Role | Theme | RGB | L | C | h |',
      '| --- | --- | --- | ---: | ---: | ---: |',
    ]);
    for (final p in records(shot['patches'])) {
      final hue = p['h'] == null ? '—' : fixed(p['h'] as num, 1);
      lines.add(
        '| ${p['id']} | ${p['theme']} | `${p['hex']}` | ${fixed(p['L'] as num, 4)} | ${fixed(p['C'] as num, 4)} | $hue |',
      );
    }
    lines.addAll([
      '',
      '| Pair: first relative to second | Kind | WCAG ratio | ΔL | ΔC | ΔEOK |',
      '| --- | --- | ---: | ---: | ---: | ---: |',
    ]);
    for (final p in records(shot['pairs'])) {
      lines.add(
        '| ${p['foreground']} / ${p['background']} | ${p['kind']} | ${fixed(p['ratio'] as num, 2)} | ${signed(p['delta_L'] as num)} | ${signed(p['delta_C'] as num)} | ${fixed(p['delta_E'] as num, 4)} |',
      );
    }
    lines.add('');
  }
  return lines.join('\n');
}

List<int> swatches(List<Data> shots) {
  final canvas = img.Image(width: 1260, height: 1390, numChannels: 3);
  final background = img.ColorRgb8(250, 250, 250);
  final ink = img.ColorRgb8(32, 37, 48);
  img.fill(canvas, color: background);
  void text(int x, int y, String value, img.BitmapFont font) =>
      img.drawString(canvas, value, x: x, y: y, font: font, color: ink);
  text(
    36,
    20,
    'Popular UI palettes: measured screenshot interiors',
    img.arial24,
  );
  text(
    36,
    56,
    'OKLCH L/C. Role samples; likes do not establish preference. Observed 2026-10-08.',
    img.arial14,
  );
  for (var i = 0; i < shots.length; i++) {
    final shot = shots[i];
    final x = 36 + (i % 2) * 620;
    final y = 100 + (i ~/ 2) * 250;
    final popularity = shot['kind'] == 'alternate'
        ? 'same shot'
        : "${shot['displayed_likes']} likes";
    text(
      x,
      y - 18,
      '${shot['key']} / $popularity / ${shot['kind']}',
      img.arial14,
    );
    final patches = records(shot['patches'])
        .where((p) => p['selection'] == 'all')
        .take(8)
        .toList();
    for (var j = 0; j < patches.length; j++) {
      final p = patches[j];
      final sx = x + (j % 4) * 145;
      final sy = y + 15 + (j ~/ 4) * 100;
      final rgb = integers(p['rgb']);
      img.fillRect(
        canvas,
        x1: sx,
        y1: sy,
        x2: sx + 132,
        y2: sy + 46,
        radius: 6,
        color: img.ColorRgb8(rgb[0], rgb[1], rgb[2]),
      );
      img.drawRect(
        canvas,
        x1: sx,
        y1: sy,
        x2: sx + 132,
        y2: sy + 46,
        radius: 6,
        color: img.ColorRgb8(170, 170, 170),
      );
      text(sx, sy + 53, p['id'] as String, img.arial14);
      text(
        sx,
        sy + 71,
        "L ${fixed(p['L'] as num, 3)} / C ${fixed(p['C'] as num, 3)}",
        img.arial14,
      );
    }
  }
  return img.encodePng(canvas);
}

void run(
  String root,
  String input,
  String output, {
  void Function(String name)? beforeInstall,
}) {
  final outputDirectory = Directory(output);
  final historicalDirectory = File.fromUri(Platform.script).parent;
  if (outputDirectory.existsSync() &&
      outputDirectory.resolveSymbolicLinksSync() ==
          historicalDirectory.resolveSymbolicLinksSync()) {
    throw StateError(
      'Output cannot overwrite the historical research artifacts',
    );
  }
  for (final name in outputNames) {
    final path = '${outputDirectory.path}/$name';
    if (FileSystemEntity.typeSync(path, followLinks: false) ==
        FileSystemEntityType.link) {
      throw StateError('Output file must not be a symbolic link: $path');
    }
  }
  final source = jsonDecode(File(input).readAsStringSync()) as Data;
  final shots = records(source['shots']);
  source['method'] = 'Mode of opaque RGB pixels in recorded ROI, filtered for glyph core where specified. Untagged source assumed sRGB.';
  final rows = <Data>[];
  final pairs = <Data>[];
  final computed = examples();
  for (final shot in shots) {
    final path = '$root/${shot['file']}';
    final bytes = File(path).readAsBytesSync();
    final hash = sha256.convert(bytes).toString();
    if (hash != shot['expected_sha256'])
      throw StateError('$path: source bytes differ from recorded observation');
    final decoded = img.decodeImage(bytes);
    if (decoded == null)
      throw FormatException('$path: unsupported or corrupt image');
    if (decoded.iccProfile != null)
      throw StateError('$path: ICC source requires explicit conversion');
    final image = decoded.convert(format: img.Format.uint8, numChannels: 4);
    if (image.width != shot['expected_dimensions'][0] ||
        image.height != shot['expected_dimensions'][1])
      throw StateError('$path: unexpected dimensions');
    shot['sha256'] = hash;
    shot['dimensions'] = [image.width, image.height];
    for (final patch in records(shot['patches'])) {
      final roi = integers(patch['roi']);
      if (roi.length != 4 ||
          roi[0] < 0 ||
          roi[1] < 0 ||
          roi[2] > image.width ||
          roi[3] > image.height ||
          roi[0] >= roi[2] ||
          roi[1] >= roi[3])
        throw StateError('$path: invalid ROI ${patch['id']}');
      final counts = <int, int>{};
      var low = double.infinity;
      var high = double.negativeInfinity;
      var count = 0;
      for (var y = roi[1]; y < roi[3]; y++) {
        for (var x = roi[0]; x < roi[2]; x++) {
          final pixel = image.getPixel(x, y);
          if (pixel.a != 255)
            throw StateError('$path: ROI ${patch['id']} must be opaque');
          final rgb = [pixel.r.toInt(), pixel.g.toInt(), pixel.b.toInt()];
          if (!selected(rgb, patch['selection'] as String)) continue;
          final key = rgb[0] << 16 | rgb[1] << 8 | rgb[2];
          counts[key] = (counts[key] ?? 0) + 1;
          final l = rgbLab(rgb).$1;
          low = math.min(low, l);
          high = math.max(high, l);
          count++;
        }
      }
      if (count == 0)
        throw StateError('$path: ${patch['id']} empty foreground filter');
      // Preserve the first-seen order for equal-frequency colors.
      final entries = counts.entries.toList();
      final top = <MapEntry<int, int>>[];
      while (entries.isNotEmpty && top.length < 3) {
        var best = 0;
        for (var i = 1; i < entries.length; i++) {
          if (entries[i].value > entries[best].value) best = i;
        }
        top.add(entries.removeAt(best));
      }
      List<int> unpack(int key) => [key >> 16, (key >> 8) & 255, key & 255];
      patch.addAll(colorRecord(unpack(top.first.key)));
      patch.addAll({
        'pixel_count': (roi[2] - roi[0]) * (roi[3] - roi[1]),
        'selected_count': count,
        'mode_fraction': top.first.value / count,
        'L_range': [low, high],
        'top_rgb': top
            .map((e) => {'rgb': unpack(e.key), 'count': e.value})
            .toList(),
      });
      rows.add({'shot': shot['key'], 'role': patch['id'], ...patch});
    }
    final lookup = {for (final p in records(shot['patches'])) p['id']: p};
    for (final pair in records(shot['pairs'])) {
      final fg = lookup[pair['foreground']]!;
      final bg = lookup[pair['background']]!;
      final deltaE = ['L', 'a', 'b'].fold<double>(0, (sum, key) {
        final d = (fg[key] as num) - (bg[key] as num);
        return sum + d * d;
      });
      pair.addAll({
        'ratio': contrast(integers(fg['rgb']), integers(bg['rgb'])),
        'delta_L': fg['L'] - bg['L'],
        'delta_C': fg['C'] - bg['C'],
        'delta_E': math.sqrt(deltaE),
      });
      pairs.add({'shot': shot['key'], ...pair});
    }
  }
  final swatchBytes = swatches(shots);
  final directory = Directory(output)..createSync(recursive: true);
  final staging = directory.createTempSync('.color-contrast-');
  var preserveStaging = false;
  try {
    void write(String name, String data) =>
        File('${staging.path}/$name').writeAsStringSync(data);
    const encoder = JsonEncoder.withIndent('  ');
    write('measurements.json', '${encoder.convert(source)}\n');
    write('computed-examples.json', '${encoder.convert(computed)}\n');
    write(
      'samples.csv',
      csv([
        'shot',
        'role',
        'theme',
        'hex',
        'L',
        'C',
        'h',
        'Y',
        'roi',
        'mode_fraction',
        'L_range',
        'notes',
      ], rows),
    );
    write(
      'pairs.csv',
      csv([
        'shot',
        'foreground',
        'background',
        'kind',
        'ratio',
        'delta_L',
        'delta_C',
        'delta_E',
      ], pairs),
    );
    write('measurement-tables.md', tables(shots));
    File('${staging.path}/palette-swatches.png').writeAsBytesSync(swatchBytes);
    final backups = <String>[];
    final installed = <String>[];
    try {
      for (final name in outputNames) {
        final path = '${directory.path}/$name';
        final type = FileSystemEntity.typeSync(path, followLinks: false);
        if (type == FileSystemEntityType.notFound) continue;
        if (type != FileSystemEntityType.file) {
          throw StateError('Output path must be a regular file: $path');
        }
        File(path).renameSync('${staging.path}/backup-$name');
        backups.add(name);
      }
      for (final name in outputNames) {
        beforeInstall?.call(name);
        File('${staging.path}/$name').renameSync('${directory.path}/$name');
        installed.add(name);
      }
    } catch (error) {
      final failures = <String>[];
      for (final name in installed.reversed) {
        try {
          File('${directory.path}/$name').deleteSync();
        } catch (rollbackError) {
          failures.add('$name: $rollbackError');
        }
      }
      for (final name in backups.reversed) {
        try {
          File('${staging.path}/backup-$name')
              .renameSync('${directory.path}/$name');
        } catch (rollbackError) {
          failures.add('$name: $rollbackError');
        }
      }
      if (failures.isNotEmpty) {
        preserveStaging = true;
        throw StateError(
          'Publication failed: $error; rollback failed: ${failures.join('; ')}. Remaining backups: ${staging.path}',
        );
      }
      rethrow;
    }
  } finally {
    if (!preserveStaging) staging.deleteSync(recursive: true);
  }
  print(
    'Math identities checked; measured ${rows.length} patches and ${pairs.length} pairs.',
  );
  for (final p in rows) {
    print(
      '${(p['shot'] as String).padRight(8)} ${(p['role'] as String).padRight(24)} ${p['hex']} L=${fixed(p['L'] as num, 4)} C=${fixed(p['C'] as num, 4)} mode=${fixed(p['mode_fraction'] as num, 2)}',
    );
  }
}

void main(List<String> args) {
  final here = File.fromUri(Platform.script).parent.path;
  if (args.length != 1 && args.length != 3) {
    stderr.writeln(
      'Usage: dart measure.dart <image-directory> [<input-json> <output-directory>]',
    );
    exitCode = 64;
    return;
  }
  try {
    stderr.writeln(
      'Note: Dart image decoding and font rendering differ from the historical Pillow output.',
    );
    run(
      args[0],
      args.length == 3 ? args[1] : '$here/samples-input.json',
      args.length == 3 ? args[2] : 'build/color_research/dart-output',
    );
  } catch (error) {
    stderr.writeln('Measurement failed: $error');
    exitCode = 1;
  }
}
