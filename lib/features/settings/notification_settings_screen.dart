import 'package:flutter/material.dart';
import '../../services/account_api_service.dart';

class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  State<NotificationSettingsScreen> createState() => _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState extends State<NotificationSettingsScreen> {
  final _service = AccountApiService();
  bool? _pushEnabled;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final enabled = await _service.fetchPushEnabled();
      if (mounted) setState(() => _pushEnabled = enabled);
    } catch (e) {
      if (mounted) setState(() => _error = "Couldn't load your notification settings.");
    }
  }

  Future<void> _toggle(bool value) async {
    setState(() {
      _pushEnabled = value;
      _saving = true;
    });
    try {
      await _service.updatePushEnabled(value);
    } catch (e) {
      // revert on failure
      if (mounted) setState(() => _pushEnabled = !value);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: _pushEnabled == null && _error == null
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text(_error!))
              : ListView(
                  children: [
                    SwitchListTile(
                      title: const Text('Push notifications'),
                      subtitle: const Text(
                        'Get notified about service request updates, role approvals, and other FAMA activity.',
                      ),
                      value: _pushEnabled!,
                      onChanged: _saving ? null : _toggle,
                    ),
                  ],
                ),
    );
  }
}
