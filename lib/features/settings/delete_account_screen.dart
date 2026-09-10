import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/fama_theme.dart';
import '../../features/auth/auth_provider.dart';
import '../../services/account_api_service.dart';
import '../auth/landing_screen.dart';

class DeleteAccountScreen extends StatefulWidget {
  const DeleteAccountScreen({super.key});

  @override
  State<DeleteAccountScreen> createState() => _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends State<DeleteAccountScreen> {
  final _service = AccountApiService();
  final _passwordController = TextEditingController();
  final _confirmTextController = TextEditingController();
  bool _deleting = false;
  String? _error;

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmTextController.dispose();
    super.dispose();
  }

  Future<void> _delete(bool hasUsablePassword) async {
    if (_confirmTextController.text.trim().toUpperCase() != 'DELETE') {
      setState(() => _error = 'Type DELETE to confirm.');
      return;
    }
    if (hasUsablePassword && _passwordController.text.isEmpty) {
      setState(() => _error = 'Enter your password to confirm.');
      return;
    }

    setState(() {
      _deleting = true;
      _error = null;
    });

    try {
      await _service.deleteAccount(
        password: hasUsablePassword ? _passwordController.text : null,
      );
      if (!mounted) return;
      await context.read<AuthProvider>().logoutLocally();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LandingScreen()),
        (route) => false,
      );
    } catch (e) {
      setState(() => _error = 'Password is incorrect, or something went wrong. Please try again.');
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasUsablePassword = context.watch<AuthProvider>().user?.hasUsablePassword ?? true;

    return Scaffold(
      appBar: AppBar(title: const Text('Delete account')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: FamaColors.error.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: FamaColors.error.withValues(alpha: 0.3)),
              ),
              child: const Text(
                'This permanently deletes your FAMA account, including your profile, '
                'requests, and listings. This cannot be undone.',
                style: TextStyle(color: FamaColors.error),
              ),
            ),
            const SizedBox(height: 24),
            if (hasUsablePassword) ...[
              TextField(
                controller: _passwordController,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Confirm your password'),
              ),
              const SizedBox(height: 16),
            ],
            Text('Type DELETE to confirm', style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 8),
            TextField(
              controller: _confirmTextController,
              decoration: const InputDecoration(hintText: 'DELETE'),
            ),
            if (_error != null) ...[
              const SizedBox(height: 16),
              Text(_error!, style: const TextStyle(color: FamaColors.error)),
            ],
            const SizedBox(height: 28),
            FilledButton(
              onPressed: _deleting ? null : () => _delete(hasUsablePassword),
              style: FilledButton.styleFrom(backgroundColor: FamaColors.error),
              child: _deleting
                  ? const SizedBox(
                      height: 20, width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Text('Permanently delete my account'),
            ),
          ],
        ),
      ),
    );
  }
}
