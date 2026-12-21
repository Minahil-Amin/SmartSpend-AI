import 'dart:io';
import 'package:flutter/material.dart';
import '../../core/formatters.dart';
import '../../models/expense.dart';
import '../../services/api_service.dart';
import '../../services/ocr_service.dart';
import '../../widgets/empty_state.dart';
import '../add_expense/add_expense_screen.dart';

class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  String? _imagePath;
  String _text = '';
  ReceiptGuess? _ruleGuess; // simple rules (works offline)
  ReceiptResult? _aiResult; // Gemini (smarter)
  String? _aiError;
  bool _reading = false; // ML Kit is reading the image
  bool _aiThinking = false; // Gemini is thinking

  Future<void> _scan({required bool fromCamera}) async {
    final path = await ocrService.pickImage(fromCamera: fromCamera);
    if (path == null) return; // user cancelled

    setState(() {
      _reading = true;
      _imagePath = path;
      _text = '';
      _ruleGuess = null;
      _aiResult = null;
      _aiError = null;
    });

    // 1) On-device ML Kit: image -> text
    try {
      final text = await ocrService.readText(path);
      if (!mounted) return;
      setState(() {
        _text = text;
        _ruleGuess = ocrService.guess(text);
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not read receipt: $e')),
      );
      return;
    } finally {
      if (mounted) setState(() => _reading = false);
    }

    // 2) Gemini: messy text -> clean fields
    if (_text.trim().isEmpty) return;
    setState(() => _aiThinking = true);
    try {
      final result = await apiService.parseReceipt(_text);
      if (!mounted) return;
      setState(() => _aiResult = result);
    } catch (e) {
      if (!mounted) return;
      setState(() => _aiError = e.toString());
    } finally {
      if (mounted) setState(() => _aiThinking = false);
    }
  }

  /// Opens the Add form, filled with the best result we have.
  void _useResult() {
    final ai = _aiResult;
    final rule = _ruleGuess;
    final draft = Expense(
      amount: ai?.total ?? rule?.total ?? 0,
      category: ai?.category ?? 'Other',
      merchant: ai?.merchant ?? rule?.merchant ?? '',
      date: ai?.date ?? DateTime.now(),
      note: ai != null ? 'Scanned receipt (read by Gemini)' : 'Scanned receipt',
      source: 'receipt',
    );
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => AddExpenseScreen(existing: draft)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final ai = _aiResult;
    final rule = _ruleGuess;

    return Scaffold(
      appBar: AppBar(title: const Text('Scan Receipt')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: _reading ? null : () => _scan(fromCamera: true),
                  icon: const Icon(Icons.photo_camera),
                  label: const Text('Camera'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _reading ? null : () => _scan(fromCamera: false),
                  icon: const Icon(Icons.photo_library),
                  label: const Text('Gallery'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          if (_imagePath == null && !_reading)
            const EmptyState(
              icon: Icons.document_scanner_outlined,
              title: 'Scan a receipt',
              message:
                  'Take a photo or pick one from your gallery. ML Kit reads the text, then Gemini understands it.',
            ),

          if (_imagePath != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.file(
                File(_imagePath!),
                height: 220,
                fit: BoxFit.cover,
              ),
            ),

          if (_reading)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            ),

          if (rule != null) ...[
            const SizedBox(height: 16),

            // Gemini result card
            Card(
              color: colors.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.auto_awesome, color: colors.primary),
                        const SizedBox(width: 8),
                        Text('Gemini found', style: text.titleMedium),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (_aiThinking)
                      const Row(
                        children: [
                          SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                          SizedBox(width: 8),
                          Text('Gemini is reading the receipt...'),
                        ],
                      )
                    else if (ai != null) ...[
                      Text('Merchant: ${ai.merchant}'),
                      Text('Total: ${formatMoney(ai.total)}'),
                      Text('Category: ${ai.category}'),
                      if (ai.date != null) Text('Date: ${formatDate(ai.date!)}'),
                    ] else
                      Text(
                        _aiError ?? 'Gemini could not read this receipt.',
                        style: TextStyle(color: colors.error),
                      ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: _aiThinking ? null : _useResult,
                      icon: const Icon(Icons.arrow_forward),
                      label: const Text('Use this'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),

            // Simple rules result (backup)
            Card(
              child: ListTile(
                leading: const Icon(Icons.rule),
                title: const Text('Simple rules (backup)'),
                subtitle: Text(
                  'Merchant: ${rule.merchant.isEmpty ? '-' : rule.merchant}\n'
                  'Total: ${rule.total == null ? 'Not found' : formatMoney(rule.total!)}',
                ),
              ),
            ),
            const SizedBox(height: 16),

            Text('Raw text (read by ML Kit)', style: text.titleSmall),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colors.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
              ),
              child: SelectableText(
                _text.isEmpty ? 'No text found in this image.' : _text,
                style: text.bodySmall,
              ),
            ),
          ],
        ],
      ),
    );
  }
}