import 'dart:io';
import 'package:flutter/material.dart';
import '../../core/formatters.dart';
import '../../models/expense.dart';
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
  ReceiptGuess? _guess;
  bool _busy = false;

  Future<void> _scan({required bool fromCamera}) async {
    final path = await ocrService.pickImage(fromCamera: fromCamera);
    if (path == null) return; // user cancelled

    setState(() {
      _busy = true;
      _imagePath = path;
      _text = '';
      _guess = null;
    });

    try {
      final text = await ocrService.readText(path);
      if (!mounted) return;
      setState(() {
        _text = text;
        _guess = ocrService.guess(text);
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not read receipt: $e')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Opens the Add form, already filled with what we found.
  void _useResult() {
    final g = _guess;
    final draft = Expense(
      amount: g?.total ?? 0,
      category: 'Other',
      merchant: g?.merchant ?? '',
      date: DateTime.now(),
      note: 'Scanned from receipt',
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
    final g = _guess;

    return Scaffold(
      appBar: AppBar(title: const Text('Scan Receipt')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: _busy ? null : () => _scan(fromCamera: true),
                  icon: const Icon(Icons.photo_camera),
                  label: const Text('Camera'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _busy ? null : () => _scan(fromCamera: false),
                  icon: const Icon(Icons.photo_library),
                  label: const Text('Gallery'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          if (_imagePath == null && !_busy)
            const EmptyState(
              icon: Icons.document_scanner_outlined,
              title: 'Scan a receipt',
              message:
                  'Take a photo or pick one from your gallery. The text is read on your phone with ML Kit.',
            ),

          if (_imagePath != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.file(
                File(_imagePath!),
                height: 260,
                fit: BoxFit.cover,
              ),
            ),

          if (_busy)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            ),

          if (g != null) ...[
            const SizedBox(height: 16),
            Card(
              color: colors.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('What we found', style: text.titleMedium),
                    const SizedBox(height: 8),
                    Text('Merchant: ${g.merchant.isEmpty ? '-' : g.merchant}'),
                    Text(
                      'Total: ${g.total == null ? 'Not found' : formatMoney(g.total!)}',
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: _useResult,
                      icon: const Icon(Icons.arrow_forward),
                      label: const Text('Use this'),
                    ),
                  ],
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