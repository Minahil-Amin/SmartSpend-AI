import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';

final ocrService = OcrService();

/// What we could guess from a receipt.
class ReceiptGuess {
  final String merchant;
  final double? total;
  const ReceiptGuess({required this.merchant, this.total});
}

class OcrService {
  final _picker = ImagePicker();

  /// Opens the camera or gallery. Returns the image path, or null if cancelled.
  Future<String?> pickImage({required bool fromCamera}) async {
    final file = await _picker.pickImage(
      source: fromCamera ? ImageSource.camera : ImageSource.gallery,
      imageQuality: 85,
    );
    return file?.path;
  }

  /// On-device ML: reads all text from the image.
  Future<String> readText(String imagePath) async {
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final result =
          await recognizer.processImage(InputImage.fromFilePath(imagePath));
      return result.text;
    } finally {
      await recognizer.close();
    }
  }

  /// Simple rule-based guess. Gemini will do this much better on Day 3.
  ReceiptGuess guess(String text) {
    final lines = text
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();

    // The shop name is usually the first line of a receipt
    final merchant = lines.isNotEmpty ? lines.first : '';

    // Matches numbers like 450, 3,450 or 3450.50
    final numberRegex = RegExp(r'(\d{1,3}(?:,\d{3})+|\d+)(?:\.\d{1,2})?');
    double? total;

    // Rule 1: look for a line that says "total" (but not "subtotal")
    for (final line in lines.reversed) {
      final lower = line.toLowerCase();
      if (lower.contains('total') && !lower.contains('sub')) {
        final matches = numberRegex.allMatches(line).toList();
        if (matches.isNotEmpty) {
          total = _toDouble(matches.last.group(0)!);
          break;
        }
      }
    }

    // Rule 2: otherwise take the biggest sensible number
    if (total == null) {
      for (final m in numberRegex.allMatches(text)) {
        final v = _toDouble(m.group(0)!);
        if (v != null && v < 1000000 && (total == null || v > total)) {
          total = v;
        }
      }
    }

    return ReceiptGuess(merchant: merchant, total: total);
  }

  double? _toDouble(String s) => double.tryParse(s.replaceAll(',', ''));
}