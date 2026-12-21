import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/expense.dart';
import '../../services/api_service.dart';
import '../../services/expense_service.dart';

class _ChatMessage {
  final String text;
  final bool isUser;
  final bool isError;
  const _ChatMessage(this.text, {required this.isUser, this.isError = false});
}

class CoachScreen extends StatefulWidget {
  const CoachScreen({super.key});

  @override
  State<CoachScreen> createState() => _CoachScreenState();
}

class _CoachScreenState extends State<CoachScreen> {
  final _inputCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  final _messages = <_ChatMessage>[];
  StreamSubscription<List<Expense>>? _sub;
  List<Expense> _expenses = [];
  bool _thinking = false;

  static const _suggestions = [
    'Where am I spending the most?',
    'Mera paisa kahan ja raha hai?',
    'How can I save Rs. 5,000 this month?',
    'Is my food spending okay?',
  ];

  @override
  void initState() {
    super.initState();
    // Keep the latest expenses so the coach always knows the real numbers
    _sub = expenseService.watchExpenses().listen((list) => _expenses = list);
  }

  @override
  void dispose() {
    _sub?.cancel();
    _inputCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  /// This month's spending, sent to Gemini as context.
  Map<String, dynamic> _buildSummary() {
    final now = DateTime.now();
    final thisMonth = _expenses
        .where((e) => e.date.year == now.year && e.date.month == now.month)
        .toList();

    final total = thisMonth.fold<double>(0, (sum, e) => sum + e.amount);
    final byCategory = <String, double>{};
    for (final e in thisMonth) {
      byCategory[e.category] = (byCategory[e.category] ?? 0) + e.amount;
    }

    final biggest = [...thisMonth]..sort((a, b) => b.amount.compareTo(a.amount));

    return {
      'month': DateFormat('MMMM yyyy').format(now),
      'days_passed': now.day,
      'total_spent': total,
      'transactions': thisMonth.length,
      'by_category': byCategory,
      'biggest_expenses': biggest
          .take(5)
          .map((e) => {
                'merchant': e.merchant,
                'category': e.category,
                'amount': e.amount,
              })
          .toList(),
    };
  }

  /// Turns Gemini's markdown bullets ("* ", "**bold**") into clean text.
  String _clean(String s) {
    return s
        .replaceAll('**', '')
        .replaceAllMapped(RegExp(r'^\s*[\*\-]\s+', multiLine: true), (_) => '• ')
        .trim();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _send([String? preset]) async {
    final question = (preset ?? _inputCtrl.text).trim();
    if (question.isEmpty || _thinking) return;

    _inputCtrl.clear();
    setState(() {
      _messages.add(_ChatMessage(question, isUser: true));
      _thinking = true;
    });
    _scrollToBottom();

    try {
      final answer = await apiService.coach(question, _buildSummary());
      if (!mounted) return;
      setState(() => _messages.add(_ChatMessage(_clean(answer), isUser: false)));
    } catch (e) {
      if (!mounted) return;
      setState(() => _messages.add(
            _ChatMessage(e.toString(), isUser: false, isError: true),
          ));
    } finally {
      if (mounted) setState(() => _thinking = false);
      _scrollToBottom();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('AI Coach')),
      body: Column(
        children: [
          Expanded(
            child: _messages.isEmpty
                ? _Welcome(onPick: _send, suggestions: _suggestions)
                : ListView.builder(
                    controller: _scrollCtrl,
                    padding: const EdgeInsets.all(16),
                    itemCount: _messages.length + (_thinking ? 1 : 0),
                    itemBuilder: (context, i) {
                      if (i == _messages.length) {
                        return const _Bubble(
                          text: 'Thinking...',
                          isUser: false,
                          isTyping: true,
                        );
                      }
                      final m = _messages[i];
                      return _Bubble(
                        text: m.text,
                        isUser: m.isUser,
                        isError: m.isError,
                      );
                    },
                  ),
          ),

          // Input bar
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _inputCtrl,
                      enabled: !_thinking,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      decoration: InputDecoration(
                        hintText: 'Ask about your money...',
                        filled: true,
                        fillColor: colors.surfaceContainerHighest,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: _thinking ? null : () => _send(),
                    icon: const Icon(Icons.send),
                    tooltip: 'Send',
                  ),
                ],
              ),
            ),
          ),
          if (_messages.isEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                'The coach reads your spending this month. No investment advice.',
                style: text.bodySmall?.copyWith(color: colors.onSurfaceVariant),
              ),
            ),
        ],
      ),
    );
  }
}

/// First screen: a greeting and tap-to-ask suggestions.
class _Welcome extends StatelessWidget {
  final void Function(String) onPick;
  final List<String> suggestions;

  const _Welcome({required this.onPick, required this.suggestions});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const SizedBox(height: 24),
        Center(
          child: CircleAvatar(
            radius: 40,
            backgroundColor: colors.primaryContainer,
            child: Icon(Icons.auto_awesome, size: 40, color: colors.primary),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Your AI Money Coach',
          textAlign: TextAlign.center,
          style: text.titleLarge,
        ),
        const SizedBox(height: 8),
        Text(
          'Ask in English or Roman Urdu. I can see your spending this month.',
          textAlign: TextAlign.center,
          style: text.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
        ),
        const SizedBox(height: 24),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: suggestions
              .map((s) => ActionChip(
                    avatar: const Icon(Icons.chat_bubble_outline, size: 16),
                    label: Text(s),
                    onPressed: () => onPick(s),
                  ))
              .toList(),
        ),
      ],
    );
  }
}

/// One chat bubble.
class _Bubble extends StatelessWidget {
  final String text;
  final bool isUser;
  final bool isError;
  final bool isTyping;

  const _Bubble({
    required this.text,
    required this.isUser,
    this.isError = false,
    this.isTyping = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    final bg = isUser
        ? colors.primary
        : isError
            ? colors.errorContainer
            : colors.surfaceContainerHighest;
    final fg = isUser
        ? colors.onPrimary
        : isError
            ? colors.onErrorContainer
            : colors.onSurface;

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.8,
        ),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(isUser ? 18 : 4),
            bottomRight: Radius.circular(isUser ? 4 : 18),
          ),
        ),
        child: isTyping
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2, color: fg),
                  ),
                  const SizedBox(width: 8),
                  Text(text, style: TextStyle(color: fg)),
                ],
              )
            : Text(text, style: TextStyle(color: fg, height: 1.35)),
      ),
    );
  }
}