import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme/fama_theme.dart';

/// PRIVACY_POLICY_URL and TERMS_URL are placeholders -- replace with your
/// real hosted pages before release. Both app stores require these for
/// apps that collect any personal data, which FAMA does (location, phone,
/// farmer/worker profiles).
const _privacyPolicyUrl = 'https://example.com/fama/privacy';
const _termsUrl = 'https://example.com/fama/terms';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  Future<void> _open(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('About FAMA')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const _AppVersionCard(),
          const SizedBox(height: 20),
          Card(
            elevation: 0,
            color: FamaColors.surfaceContainerLow,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.privacy_tip_outlined, color: FamaColors.primary),
                  title: const Text('Privacy Policy'),
                  trailing: const Icon(Icons.open_in_new, size: 18),
                  onTap: () => _open(_privacyPolicyUrl),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.description_outlined, color: FamaColors.primary),
                  title: const Text('Terms of Service'),
                  trailing: const Icon(Icons.open_in_new, size: 18),
                  onTap: () => _open(_termsUrl),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AppVersionCard extends StatelessWidget {
  const _AppVersionCard();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<PackageInfo>(
      future: PackageInfo.fromPlatform(),
      builder: (context, snapshot) {
        final info = snapshot.data;
        return Card(
          elevation: 0,
          color: FamaColors.surfaceContainerLow,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: ListTile(
            leading: const CircleAvatar(
              backgroundColor: FamaColors.primary,
              child: Icon(Icons.eco, color: FamaColors.onPrimary),
            ),
            title: const Text('FAMA', style: TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text(
              info == null ? 'Loading version...' : 'Version ${info.version} (${info.buildNumber})',
            ),
          ),
        );
      },
    );
  }
}
