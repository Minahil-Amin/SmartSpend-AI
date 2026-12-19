import 'package:flutter/material.dart';
import '../../widgets/empty_state.dart';

class CoachScreen extends StatelessWidget {
  const CoachScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('AI Coach')),
      body: const EmptyState(
        icon: Icons.auto_awesome,
        title: 'Your AI Money Coach',
        message: 'Smart, personalised money tips will appear here.',
      ),
    );
  }
}