import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';

class ReceiptData {
  final double amount;
  final String? merchant;
  final String description;
  final DateTime date;

  const ReceiptData({
    required this.amount,
    this.merchant,
    required this.description,
    required this.date,
  });
}

class ReceiptService {
  final _recognizer = TextRecognizer(script: TextRecognitionScript.latin);
  final _picker = ImagePicker();

  Future<XFile?> pickFromCamera() =>
      _picker.pickImage(source: ImageSource.camera, imageQuality: 85);

  Future<XFile?> pickFromGallery() =>
      _picker.pickImage(source: ImageSource.gallery, imageQuality: 85);

  Future<ReceiptData?> scanFile(XFile file) async {
    final inputImage = InputImage.fromFilePath(file.path);
    final recognized = await _recognizer.processImage(inputImage);
    return _parse(recognized.text);
  }

  void dispose() => _recognizer.close();

  // ── Parser ──────────────────────────────────────────────────────────────────

  static ReceiptData? _parse(String text) {
    final amount = _extractAmount(text);
    if (amount == null || amount <= 0) return null;
    final merchant = _extractMerchant(text);
    final date = _extractDate(text) ?? DateTime.now();
    return ReceiptData(
      amount: amount,
      merchant: merchant,
      description: merchant ?? 'Receipt',
      date: date,
    );
  }

  static double? _extractAmount(String text) {
    // Priority: look for "total" / "amount" labels first
    final labelPatterns = [
      RegExp(
          r'(?:grand\s+total|total\s+amount|net\s+payable|amount\s+due|total|amount)[:\s₹Rs.]*([0-9,]+(?:\.[0-9]{1,2})?)',
          caseSensitive: false),
    ];
    for (final p in labelPatterns) {
      final m = p.firstMatch(text);
      if (m != null) {
        final v = double.tryParse(m.group(1)!.replaceAll(',', ''));
        if (v != null && v > 0) return v;
      }
    }
    // Fallback: largest currency-prefixed number
    final currencyPattern =
        RegExp(r'(?:₹|Rs\.?|INR)\s*([0-9,]+(?:\.[0-9]{1,2})?)', caseSensitive: false);
    double? largest;
    for (final m in currencyPattern.allMatches(text)) {
      final v = double.tryParse(m.group(1)!.replaceAll(',', ''));
      if (v != null && (largest == null || v > largest)) largest = v;
    }
    return largest;
  }

  static String? _extractMerchant(String text) {
    final lines = text
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty && l.length > 2)
        .toList();
    if (lines.isEmpty) return null;
    // First line that is mostly letters (not numbers)
    for (final line in lines.take(5)) {
      final letters = line.replaceAll(RegExp(r'[^a-zA-Z\s]'), '').trim();
      if (letters.length >= 3) {
        return line.substring(0, line.length.clamp(0, 60));
      }
    }
    return lines.first.substring(0, lines.first.length.clamp(0, 60));
  }

  static DateTime? _extractDate(String text) {
    // DD/MM/YYYY or DD-MM-YYYY
    final dmy = RegExp(r'(\d{1,2})[/\-\.](\d{1,2})[/\-\.](\d{2,4})');
    final m = dmy.firstMatch(text);
    if (m != null) {
      try {
        final d = int.parse(m.group(1)!);
        final mo = int.parse(m.group(2)!);
        var y = int.parse(m.group(3)!);
        if (y < 100) y += 2000;
        final dt = DateTime(y, mo, d);
        if (dt.isBefore(DateTime.now().add(const Duration(days: 1)))) return dt;
      } catch (_) {}
    }
    return null;
  }
}
