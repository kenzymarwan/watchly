import 'dart:io';
import 'dart:ui' show Rect;

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

/// One recognised line of text and where it sits in the image.
class ScanLine {
  const ScanLine(this.text, this.box);
  final String text;
  final Rect box;

  double get height => box.height;
}

/// On-device OCR (Google ML Kit) that turns a movie poster photo into a
/// search query. No network is used for the recognition itself.
class PosterScannerService {
  PosterScannerService({TextRecognizer? recognizer})
      : _recognizer = recognizer ?? TextRecognizer(script: TextRecognitionScript.latin);

  final TextRecognizer _recognizer;

  /// Runs ML Kit on the image file and returns the guessed title, or null
  /// when no usable text was found.
  Future<String?> scanTitle(File image) async {
    final result = await _recognizer.processImage(InputImage.fromFile(image));
    final lines = <ScanLine>[
      for (final block in result.blocks)
        for (final line in block.lines)
          ScanLine(line.text, line.boundingBox),
    ];
    return pickTitle(lines);
  }

  /// The title is normally the largest text on a poster. We take the tallest
  /// line, plus neighbouring lines of similar height (multi-line titles),
  /// read top to bottom. Pure function so it can be unit tested.
  static String? pickTitle(List<ScanLine> lines) {
    final usable = lines.where(_looksLikeWords).toList();
    if (usable.isEmpty) return null;

    final tallest = usable.map((l) => l.height).reduce((a, b) => a > b ? a : b);
    final titleLines = usable.where((l) => l.height >= tallest * 0.8).toList()
      ..sort((a, b) => a.box.top.compareTo(b.box.top));

    final words = titleLines
        .map((l) => l.text.replaceAll(RegExp(r"[^\p{L}\p{N}\s:\-&']", unicode: true), ' '))
        .join(' ')
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .take(6)
        .toList();
    return words.isEmpty ? null : words.join(' ');
  }

  /// Rejects tiny fragments and lines that are mostly digits (dates, codes).
  static bool _looksLikeWords(ScanLine l) {
    final t = l.text.trim();
    if (t.length < 3) return false;
    final letters = RegExp(r'\p{L}', unicode: true).allMatches(t).length;
    return letters >= 3 && letters / t.length >= 0.5;
  }

  Future<void> dispose() => _recognizer.close();
}
