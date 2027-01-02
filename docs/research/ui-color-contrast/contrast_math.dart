import 'dart:math' as math;

typedef ColorTriple = (double, double, double);

double linearize(double value) => value <= 0.04045
    ? value / 12.92
    : math.pow((value + 0.055) / 1.055, 2.4).toDouble();

ColorTriple rgbLab(List<int> rgb) {
  final r = linearize(rgb[0] / 255);
  final g = linearize(rgb[1] / 255);
  final b = linearize(rgb[2] / 255);
  final l = math.pow(
    0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b,
    1 / 3,
  );
  final m = math.pow(
    0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b,
    1 / 3,
  );
  final s = math.pow(
    0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b,
    1 / 3,
  );
  return (
    0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s,
    1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s,
    0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s,
  );
}

ColorTriple labLinear(double l, double a, double b) {
  final x = math.pow(l + 0.3963377774 * a + 0.2158037573 * b, 3);
  final y = math.pow(l - 0.1055613458 * a - 0.0638541728 * b, 3);
  final z = math.pow(l - 0.0894841775 * a - 1.2914855480 * b, 3);
  return (
    4.0767416621 * x - 3.3077115913 * y + 0.2309699292 * z,
    -1.2684380046 * x + 2.6097574011 * y - 0.3413193965 * z,
    -0.0041960863 * x - 0.7034186147 * y + 1.7076147010 * z,
  );
}

ColorTriple lchLinear(double l, double c, double h) {
  final radians = h * math.pi / 180;
  return labLinear(l, c * math.cos(radians), c * math.sin(radians));
}

double luminance(List<int> rgb) =>
    0.2126 * linearize(rgb[0] / 255) +
    0.7152 * linearize(rgb[1] / 255) +
    0.0722 * linearize(rgb[2] / 255);

double contrast(List<int> a, List<int> b) {
  final first = luminance(a);
  final second = luminance(b);
  return (math.max(first, second) + 0.05) / (math.min(first, second) + 0.05);
}

double cmax(double l, double h) {
  var low = 0.0;
  var high = 0.5;
  for (var i = 0; i < 60; i++) {
    final mid = (low + high) / 2;
    final (r, g, b) = lchLinear(l, mid, h);
    if ([r, g, b].every((v) => v >= 0 && v <= 1)) {
      low = mid;
    } else {
      high = mid;
    }
  }
  return low;
}
