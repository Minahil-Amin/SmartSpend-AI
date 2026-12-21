import 'dart:async';

import 'package:flutter/material.dart';
import '../../core/constants.dart';
import '../../core/formatters.dart';
import '../../models/expense.dart';
import '../../services/api_service.dart';
import '../../services/expense_service.dart';
import '../scan/scan_screen.dart';

class AddExpenseScreen extends StatefulWidget {
  /// null            -> empty form (Add tab)
  /// with an id      -> edit an existing expense
  /// without an id   -> new expense pre-filled (e.g. from the scanner)
  final Expense? existing;

  const AddExpenseScreen({super.key, this.existing});

  @override
  State<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends State<AddExpenseScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountCtrl = TextEditingController();
  final _merchantCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();

  String _category = kCategories.first.name;
  DateTime _date = DateTime.now();
  bool _saving = false;

  // AI auto-category
  Timer? _debounce;
  String? _aiHint; // e.g. "AI suggests Transport (85% sure)"
  bool _aiLoading = false;
  bool _userPickedCategory = false; // if true, AI won't change the category

  bool get _isEdit => widget.existing?.id != null;
  bool get _isPrefilled => widget.existing != null && !_isEdit;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    if (e != null) {
      if (e.amount > 0) {
        _amountCtrl.text = e.amount.toStringAsFixed(e.amount % 1 == 0 ? 0 : 2);
      }
      _merchantCtrl.text = e.merchant;
      _noteCtrl.text = e.note;
      _category = e.category;
      _date = e.date;
      _userPickedCategory = true; // keep the category we were given
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _amountCtrl.dispose();
    _merchantCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  void _showMessage(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  // ---------- AI auto-category ----------

  /// Waits until the user stops typing for 0.7s, then asks the ML model.
  void _onMerchantChanged(String text) {
    _debounce?.cancel();
    if (_userPickedCategory || text.trim().length < 3) return;
    _debounce = Timer(
      const Duration(milliseconds: 700),
      () => _suggestCategory(text.trim()),
    );
  }

  Future<void> _suggestCategory(String text) async {
    setState(() => _aiLoading = true);
    try {
      final result = await apiService.categorize(text);
      if (!mounted || _userPickedCategory) return;
      setState(() {
        if (result.confidence >= 0.4) _category = result.category;
        _aiHint =
            'AI suggests ${result.category} (${(result.confidence * 100).round()}% sure)';
      });
    } catch (_) {
      // If the server is off, stay quiet and let the user pick manually.
      if (mounted) setState(() => _aiHint = null);
    } finally {
      if (mounted) setState(() => _aiLoading = false);
    }
  }

  // ---------- Actions ----------

  void _openScanner() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ScanScreen()),
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null) setState(() => _date = picked);
  }

  void _resetForm() {
    _amountCtrl.clear();
    _merchantCtrl.clear();
    _noteCtrl.clear();
    setState(() {
      _category = kCategories.first.name;
      _date = DateTime.now();
      _aiHint = null;
      _userPickedCategory = false;
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus(); // hide keyboard
    setState(() => _saving = true);

    final expense = Expense(
      id: widget.existing?.id,
      amount: double.parse(_amountCtrl.text.trim()),
      category: _category,
      merchant: _merchantCtrl.text.trim(),
      date: _date,
      note: _noteCtrl.text.trim(),
      source: widget.existing?.source ?? 'manual',
    );

    try {
      if (_isEdit) {
        await expenseService.update(expense);
        if (!mounted) return;
        Navigator.pop(context);
      } else {
        await expenseService.add(expense);
        if (!mounted) return;
        _showMessage('Expense saved ✅');
        if (_isPrefilled) {
          Navigator.pop(context); // go back after saving a scanned receipt
        } else {
          _resetForm();
        }
      }
    } catch (e) {
      if (!mounted) return;
      _showMessage('Could not save: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete expense?'),
        content: const Text('This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await expenseService.delete(widget.existing!.id!);
    if (!mounted) return;
    Navigator.pop(context);
  }

  // ---------- UI ----------

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit
            ? 'Edit Expense'
            : _isPrefilled
                ? 'Check & Save'
                : 'Add Expense'),
        actions: [
          if (_isEdit)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: 'Delete',
              onPressed: _saving ? null : _delete,
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Scan button (only on the plain Add tab)
            if (widget.existing == null) ...[
              OutlinedButton.icon(
                onPressed: _openScanner,
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                icon: const Icon(Icons.document_scanner_outlined),
                label: const Text('Scan a receipt'),
              ),
              const SizedBox(height: 16),
            ],

            // Amount
            TextFormField(
              controller: _amountCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              style: text.headlineSmall,
              decoration: const InputDecoration(
                labelText: 'Amount',
                prefixText: '${AppConstants.currency} ',
                border: OutlineInputBorder(),
              ),
              validator: (v) {
                final n = double.tryParse(v?.trim() ?? '');
                if (n == null || n <= 0) return 'Enter a valid amount';
                return null;
              },
            ),
            const SizedBox(height: 16),

            // Merchant (typing here triggers the AI)
            TextFormField(
              controller: _merchantCtrl,
              textCapitalization: TextCapitalization.words,
              onChanged: _onMerchantChanged,
              decoration: const InputDecoration(
                labelText: 'Where? (e.g. KFC, Careem, Daraz)',
                prefixIcon: Icon(Icons.store_outlined),
                border: OutlineInputBorder(),
              ),
            ),

            // AI hint
            if (_aiLoading || _aiHint != null)
              Padding(
                padding: const EdgeInsets.only(top: 8, left: 4),
                child: Row(
                  children: [
                    _aiLoading
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Icon(Icons.auto_awesome,
                            size: 16, color: colors.primary),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        _aiLoading ? 'AI is thinking...' : _aiHint!,
                        style: text.bodySmall?.copyWith(color: colors.primary),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 20),

            // Category
            Text('Category', style: text.titleMedium),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: kCategories
                  .map((c) => ChoiceChip(
                        showCheckmark: false,
                        avatar: Icon(c.icon, size: 18, color: c.color),
                        label: Text(c.name),
                        selected: _category == c.name,
                        onSelected: (_) => setState(() {
                          _category = c.name;
                          _userPickedCategory = true;
                        }),
                      ))
                  .toList(),
            ),
            const SizedBox(height: 12),

            // Date
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.calendar_today_outlined),
              title: const Text('Date'),
              subtitle: Text(formatDate(_date)),
              trailing: TextButton(
                onPressed: _pickDate,
                child: const Text('Change'),
              ),
            ),
            const SizedBox(height: 8),

            // Note
            TextFormField(
              controller: _noteCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Note (optional)',
                prefixIcon: Icon(Icons.notes),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 24),

            // Save button
            FilledButton.icon(
              onPressed: _saving ? null : _save,
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              icon: _saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.check),
              label: Text(_isEdit ? 'Update Expense' : 'Save Expense'),
            ),
          ],
        ),
      ),
    );
  }
}