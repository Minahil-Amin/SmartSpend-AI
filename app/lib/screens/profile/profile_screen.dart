import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../services/auth_service.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _confirmLogout(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text('You can log back in anytime.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Log out'),
          ),
        ],
      ),
    );
    if (ok == true) await authService.signOut();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: StreamBuilder<User?>(
        stream: authService.userChanges,
        builder: (context, snapshot) {
          final user = snapshot.data ?? authService.currentUser;
          final name = (user?.displayName?.isNotEmpty ?? false)
              ? user!.displayName!
              : 'SmartSpend user';
          final email = user?.email ?? '';

          return ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Center(
                child: CircleAvatar(
                  radius: 44,
                  backgroundColor: colors.primaryContainer,
                  child: Text(
                    name[0].toUpperCase(),
                    style: text.headlineMedium?.copyWith(color: colors.primary),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(name, textAlign: TextAlign.center, style: text.titleLarge),
              Text(
                email,
                textAlign: TextAlign.center,
                style: text.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
              ),
              const SizedBox(height: 32),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.logout),
                  title: const Text('Log out'),
                  onTap: () => _confirmLogout(context),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}