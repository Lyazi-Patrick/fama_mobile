import 'package:flutter/material.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/fama_theme.dart';
import '../shared/language_switcher_button.dart';
import 'login_screen.dart';
import 'register_screen.dart';

/// Public landing screen aligned with the FAMA Uganda web landing page.
class LandingScreen extends StatelessWidget {
  const LandingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: FamaColors.background,
      body: Column(
        children: [
          // Top hero gradient section (matches marketplace.blade.php hero)
          Expanded(
            flex: 6,
            child: Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [FamaColors.primaryContainer, FamaColors.primary],
                ),
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
              ),
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Brand bar + Language Switcher
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: Image.asset(
                                  'assets/icon/icon.png',
                                  width: 38,
                                  height: 38,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => const CircleAvatar(
                                    backgroundColor: Colors.white24,
                                    child: Icon(Icons.eco, color: Colors.white),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              const Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'FAMA',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 19,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -0.3,
                                    ),
                                  ),
                                  Text(
                                    'Uganda',
                                    style: TextStyle(
                                      color: Colors.white70,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const LanguageSwitcherButton(lightOnDark: true),
                        ],
                      ),

                      const Spacer(),

                      // Badge
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.eco, size: 14, color: FamaColors.secondary),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                AppStrings.tr(context, "Uganda's #1 Digital Agri-Marketplace"),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 14),

                      Text(
                        AppStrings.tr(context, 'Farming Made Smarter & Simpler'),
                        style: textTheme.headlineLarge?.copyWith(
                          color: Colors.white,
                          fontSize: 28,
                          height: 1.18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),

                      const SizedBox(height: 10),

                      Text(
                        AppStrings.tr(
                          context,
                          'Connect with verified extension workers, licensed agro-dealers, and quality farm inputs',
                        ),
                        style: textTheme.bodyMedium?.copyWith(
                          color: Colors.white.withValues(alpha: 0.85),
                          fontSize: 14,
                          height: 1.4,
                        ),
                      ),

                      const SizedBox(height: 18),

                      // Role pills
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _HeroChip(icon: Icons.agriculture, label: AppStrings.tr(context, 'Farmers')),
                          _HeroChip(icon: Icons.science_outlined, label: AppStrings.tr(context, 'Extension Workers')),
                          _HeroChip(icon: Icons.storefront, label: AppStrings.tr(context, 'Agro-Dealers')),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Bottom action & trust area
          Expanded(
            flex: 4,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(22, 20, 22, 20),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Trust badges row
                    const Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 14,
                      runSpacing: 6,
                      children: [
                        _TrustItem(icon: Icons.verified_user_outlined, label: 'MAAIF Compliant'),
                        _TrustItem(icon: Icons.phone_android, label: 'MTN & Airtel MoMo'),
                        _TrustItem(icon: Icons.location_on_outlined, label: 'All Districts'),
                      ],
                    ),
                    const Spacer(),
                    FilledButton.icon(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const RegisterScreen()),
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: FamaColors.secondary,
                        foregroundColor: Colors.white,
                      ),
                      icon: const Icon(Icons.agriculture),
                      label: Text(AppStrings.tr(context, 'Register as a Farmer')),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const LoginScreen()),
                      ),
                      icon: const Icon(Icons.login),
                      label: Text(AppStrings.tr(context, 'Already a Member? Log In')),
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroChip extends StatelessWidget {
  const _HeroChip({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: FamaColors.secondary),
          const SizedBox(width: 5),
          Text(label, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _TrustItem extends StatelessWidget {
  const _TrustItem({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: FamaColors.primary),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: FamaColors.onBackground.withValues(alpha: 0.72),
          ),
        ),
      ],
    );
  }
}
