import 'package:flutter/material.dart';
import '../../core/theme/fama_theme.dart';
import 'about_screen.dart';
import 'change_password_screen.dart';
import 'delete_account_screen.dart';
import 'edit_profile_screen.dart';
import 'notification_settings_screen.dart';
import 'settings_language_screen.dart';
import 'settings_theme_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const _SectionLabel('Account'),
          _SettingsTile(
            icon: Icons.person_outline,
            title: 'Edit profile',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const EditProfileScreen()),
            ),
          ),
          _SettingsTile(
            icon: Icons.lock_outline,
            title: 'Change password',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const ChangePasswordScreen()),
            ),
          ),
          _SettingsTile(
            icon: Icons.notifications_none,
            title: 'Notifications',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const NotificationSettingsScreen()),
            ),
          ),
          const SizedBox(height: 20),
          const _SectionLabel('Preferences'),
          _SettingsTile(
            icon: Icons.dark_mode_outlined,
            title: 'Dark mode',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const SettingsThemeScreen()),
            ),
          ),
          _SettingsTile(
            icon: Icons.language_outlined,
            title: 'Language',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const SettingsLanguageScreen()),
            ),
          ),
          const SizedBox(height: 20),
          const _SectionLabel('About'),
          _SettingsTile(
            icon: Icons.info_outline,
            title: 'About FAMA',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const AboutScreen()),
            ),
          ),
          const SizedBox(height: 20),
          const _SectionLabel('Danger zone'),
          _SettingsTile(
            icon: Icons.delete_outline,
            title: 'Delete account',
            titleColor: FamaColors.error,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const DeleteAccountScreen()),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label);
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, left: 4),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: FamaColors.onBackground.withValues(alpha: 0.5),
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.titleColor,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final Color? titleColor;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: FamaColors.surfaceContainerLow,
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: Icon(icon, color: titleColor ?? FamaColors.primary),
        title: Text(title, style: TextStyle(fontWeight: FontWeight.w500, color: titleColor)),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
