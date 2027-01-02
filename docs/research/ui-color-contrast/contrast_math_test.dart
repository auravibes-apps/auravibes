import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'contrast_math.dart';

void close(num actual, num expected, String field) {
  if ((actual - expected).abs() > 1e-12) {
    throw StateError('$field: expected $expected, got $actual');
  }
}

void main() {
  final root = Directory('docs/research/ui-color-contrast');
  final measurements = jsonDecode(
    File('${root.path}/measurements.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  for (final shot in measurements['shots'] as List<dynamic>) {
    final patches = <String, Map<String, dynamic>>{};
    for (final value in shot['patches'] as List<dynamic>) {
      final patch = value as Map<String, dynamic>;
      patches[patch['id'] as String] = patch;
      final rgb = (patch['rgb'] as List<dynamic>).cast<int>();
      final (l, a, b) = rgbLab(rgb);
      close(l, patch['L'] as num, 'L');
      close(a, patch['a'] as num, 'a');
      close(b, patch['b'] as num, 'b');
      close(math.sqrt(a * a + b * b), patch['C'] as num, 'C');
      close(luminance(rgb), patch['Y'] as num, 'Y');
      if (patch['h'] != null) {
        close((math.atan2(b, a) * 180 / math.pi) % 360, patch['h'] as num, 'h');
      }
    }
    for (final value in shot['pairs'] as List<dynamic>) {
      final pair = value as Map<String, dynamic>;
      final foreground = patches[pair['foreground']]!;
      final background = patches[pair['background']]!;
      close(
        contrast(
          (foreground['rgb'] as List<dynamic>).cast<int>(),
          (background['rgb'] as List<dynamic>).cast<int>(),
        ),
        pair['ratio'] as num,
        'contrast',
      );
      for (final field in ['L', 'C']) {
        close(
          (foreground[field] as num) - (background[field] as num),
          pair['delta_$field'] as num,
          'delta $field',
        );
      }
      final distance = math.sqrt(
        ['L', 'a', 'b'].fold<double>(0, (sum, field) {
          final delta = (foreground[field] as num) - (background[field] as num);
          return sum + delta * delta;
        }),
      );
      close(distance, pair['delta_E'] as num, 'delta E');
    }
  }
  final examples = jsonDecode(
    File('${root.path}/computed-examples.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  for (final value in examples['equal_LC_counterexamples'] as List<dynamic>) {
    final example = value as Map<String, dynamic>;
    final h = (example['h'] as num).toDouble();
    final (r, g, b) = lchLinear(0.57, 0.08, h);
    final y = 0.2126 * r + 0.7152 * g + 0.0722 * b;
    close(y, example['Y'] as num, 'counterexample Y');
    close(
      1.05 / (y + 0.05),
      example['contrast_white'] as num,
      'white contrast',
    );
    close(cmax(0.65, h), example['Cmax_at_L_065'] as num, 'Cmax');
  }
  for (final value
      in examples['sampled_srgb_chroma_ceilings'] as List<dynamic>) {
    final example = value as Map<String, dynamic>;
    final l = (example['L'] as num).toDouble();
    var minimum = double.infinity;
    var hue = -1;
    for (var h = 0; h < 360; h++) {
      final c = cmax(l, h.toDouble());
      if (c < minimum) {
        minimum = c;
        hue = h;
      }
    }
    close(minimum, example['minimum_Cmax'] as num, 'minimum Cmax');
    if (hue != example['limiting_hue_sample']) {
      throw StateError(
        'Expected limiting hue ${example['limiting_hue_sample']}, got $hue',
      );
    }
  }
  close(contrast([0, 0, 0], [255, 255, 255]), 21, 'black/white');
  print('All recorded color math matches within 1e-12.');
}
