import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:watchly/services/poster_scanner_service.dart';

ScanLine line(String text, double top, double height) =>
    ScanLine(text, Rect.fromLTWH(0, top, 300, height));

void main() {
  group('PosterScannerService.pickTitle', () {
    test('picks the tallest line as the title', () {
      final title = PosterScannerService.pickTitle([
        line('A FILM BY SOMEONE', 10, 20),
        line('INTERSTELLAR', 100, 80),
        line('IN THEATRES NOVEMBER', 300, 25),
      ]);
      expect(title, 'INTERSTELLAR');
    });

    test('joins multi-line titles top to bottom', () {
      final title = PosterScannerService.pickTitle([
        line('RINGS', 200, 70),
        line('THE LORD OF THE', 100, 72),
        line('Peter Jackson', 400, 20),
      ]);
      expect(title, 'THE LORD OF THE RINGS');
    });

    test('ignores digits-only and tiny fragments', () {
      final title = PosterScannerService.pickTitle([
        line('2024', 10, 120),
        line('PG', 20, 100),
        line('Inception', 200, 60),
      ]);
      expect(title, 'Inception');
    });

    test('returns null when nothing readable', () {
      expect(PosterScannerService.pickTitle([]), isNull);
      expect(PosterScannerService.pickTitle([line('12', 0, 50)]), isNull);
    });
  });
}
