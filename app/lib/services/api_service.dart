import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/constants.dart';

/// One shared instance used by the whole app.
final apiService = ApiService();

/// A friendly error we can show directly to the user.
class ApiException implements Exception {
  final String message;
  ApiException(this.message);

  @override
  String toString() => message;
}

class CategoryResult {
  final String category;
  final double confidence; // 0.0 to 1.0
  const CategoryResult(this.category, this.confidence);
}

class ReceiptResult {
  final String merchant;
  final double total;
  final DateTime? date;
  final String category;

  const ReceiptResult({
    required this.merchant,
    required this.total,
    required this.date,
    required this.category,
  });
}

/// Talks to the SmartSpend backend (FastAPI).
class ApiService {
  // Gemini (and sleeping free servers) can be slow, so we wait up to 60s.
  static const _timeout = Duration(seconds: 60);

  Future<Map<String, dynamic>> _post(
    String path,
    Map<String, dynamic> body,
  ) async {
    final uri = Uri.parse('${AppConstants.apiBaseUrl}$path');
    try {
      final res = await http
          .post(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(body),
          )
          .timeout(_timeout);

      final data = jsonDecode(utf8.decode(res.bodyBytes));

      if (res.statusCode == 200) return data as Map<String, dynamic>;

      if (res.statusCode == 503) {
        throw ApiException('AI is busy right now. Please try again.');
      }
      final detail = (data is Map && data['detail'] != null)
          ? data['detail'].toString()
          : 'Server error (${res.statusCode})';
      throw ApiException(detail);
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw ApiException('The server took too long. Please try again.');
    } catch (_) {
      throw ApiException('Cannot reach the SmartSpend server. Is it running?');
    }
  }

  /// Our ML model: "Careem ride" -> Transport (0.85)
  Future<CategoryResult> categorize(String text) async {
    final d = await _post('/categorize', {'text': text});
    return CategoryResult(
      d['category'] as String,
      (d['confidence'] as num).toDouble(),
    );
  }

  /// Our ML model: predicted total for the whole month.
  Future<double> forecast(List<double> dailyTotals, int year, int month) async {
    final d = await _post('/forecast', {
      'daily_totals': dailyTotals,
      'year': year,
      'month': month,
    });
    return (d['predicted_total'] as num).toDouble();
  }

  /// Gemini: messy receipt text -> clean fields.
  Future<ReceiptResult> parseReceipt(String ocrText) async {
    final d = await _post('/parse-receipt', {'ocr_text': ocrText});
    return ReceiptResult(
      merchant: d['merchant'] as String? ?? '',
      total: (d['total'] as num?)?.toDouble() ?? 0,
      date: DateTime.tryParse(d['date'] as String? ?? ''),
      category: d['category'] as String? ?? 'Other',
    );
  }

  /// Gemini: AI money coach.
  Future<String> coach(String question, Map<String, dynamic> summary) async {
    final d = await _post('/coach', {
      'question': question,
      'summary': summary,
    });
    return d['answer'] as String? ?? '';
  }
}