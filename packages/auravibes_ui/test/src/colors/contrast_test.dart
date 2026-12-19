import 'package:auravibes_ui/src/colors/color_contrast.dart';
// Retain Material; ponytail: Remove after UI decoupling.
// ignore: deprecated_member_use, migrate_design_widgets
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ColorContrast.apcaLc', () {
    test('matches pinned apca-w3 0.1.9 colored and gray reference pairs', () {
      // Generated with APCAcontrast(sRGBtoY(foreground), sRGBtoY(background)).
      // Source SHA256:
      // 7980633564cc5749aad608f163ad1a015af57f573729af2ea081034458ab79fe.
      const references = [
        (
          foreground: Color(0xFF777777),
          background: Color(0xFFFFFFFF),
          lc: 71.111103,
        ),
        (
          foreground: Color(0xFFFFFFFF),
          background: Color(0xFF777777),
          lc: -76.581946,
        ),
        (
          foreground: Color(0xFF0F766E),
          background: Color(0xFFFFFFFF),
          lc: 76.877951,
        ),
        (
          foreground: Color(0xFFFFFFFF),
          background: Color(0xFF0F766E),
          lc: -82.203236,
        ),
        (
          foreground: Color(0xFFFF0000),
          background: Color(0xFFFFFFFF),
          lc: 64.126215,
        ),
        (
          foreground: Color(0xFF000000),
          background: Color(0xFFFF0000),
          lc: 39.95039,
        ),
      ];
      for (final reference in references) {
        expect(
          ColorContrast.apcaLc(
            foreground: reference.foreground,
            background: reference.background,
          ),
          closeTo(reference.lc, 1e-5),
        );
      }
    });

    test('clips low contrast to zero in both polarities', () {
      const gray = Color(0xFFF8F8F8);
      const white = Color(0xFFFFFFFF);
      expect(ColorContrast.apcaLc(foreground: gray, background: white), 0);
      expect(ColorContrast.apcaLc(foreground: white, background: gray), 0);
    });

    test('positive for dark foreground on light background', () {
      const black = Color(0xFF000000);
      const white = Color(0xFFFFFFFF);
      expect(
        ColorContrast.apcaLc(foreground: black, background: white),
        greaterThan(90),
      );
      expect(
        ColorContrast.apcaLc(foreground: black, background: white),
        isPositive,
      );
    });

    test('matches APCA black soft clamp reference values', () {
      const black = Color(0xFF000000);
      const white = Color(0xFFFFFFFF);

      expect(
        ColorContrast.apcaLc(foreground: black, background: white),
        closeTo(106.04, 0.01),
      );
      expect(
        ColorContrast.apcaLc(foreground: white, background: black),
        closeTo(-107.88, 0.01),
      );
    });

    test('negative for light foreground on dark background', () {
      const black = Color(0xFF000000);
      const white = Color(0xFFFFFFFF);
      // APCA black soft clamp yields a stronger reverse-polarity value.
      // Exact reference values are covered above.
      expect(
        ColorContrast.apcaLc(foreground: white, background: black),
        lessThan(-90),
      );
      expect(
        ColorContrast.apcaLc(foreground: white, background: black),
        isNegative,
      );
    });

    test('near zero when foreground equals background', () {
      const gray = Color(0xFF808080);
      expect(
        ColorContrast.apcaLc(foreground: gray, background: gray).abs(),
        lessThan(1),
      );
    });

    test('magnitude increases with contrast', () {
      const black = Color(0xFF000000);
      const white = Color(0xFFFFFFFF);
      const midGray = Color(0xFF777777);
      final high = ColorContrast.apcaLc(
        foreground: black,
        background: white,
      ).abs();
      final low = ColorContrast.apcaLc(
        foreground: midGray,
        background: white,
      ).abs();
      expect(high, greaterThan(low));
    });
  });

  group('ColorContrast.wcagContrastRatio', () {
    test('black/white equals 21', () {
      const black = Color(0xFF000000);
      const white = Color(0xFFFFFFFF);
      expect(ColorContrast.wcagContrastRatio(black, white), closeTo(21, 0.5));
    });

    test('identical colors equals 1', () {
      const gray = Color(0xFF808080);
      expect(ColorContrast.wcagContrastRatio(gray, gray), closeTo(1, 1e-9));
    });

    test('symmetric: order-independent', () {
      const black = Color(0xFF000000);
      const white = Color(0xFFFFFFFF);
      expect(
        ColorContrast.wcagContrastRatio(black, white),
        ColorContrast.wcagContrastRatio(white, black),
      );
    });

    test('AA 4.5 threshold for teal vs white', () {
      // Aura primary base teal, expects ~4.5+ against white.
      const teal = Color(0xFF0F766E);
      expect(
        ColorContrast.wcagContrastRatio(teal, const Color(0xFFFFFFFF)),
        greaterThan(4.5),
      );
    });
  });
}
