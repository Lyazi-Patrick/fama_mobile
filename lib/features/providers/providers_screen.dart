import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/fama_theme.dart';
import '../../models/provider.dart';
import '../../services/provider_service.dart';
import '../assistant/assistant_chat_screen.dart';
import '../service_requests/service_request_form_screen.dart';
import '../shared/notification_bell.dart';
import 'provider_profile_screen.dart';

/// Aligned with the website "Find Specialists" page: verified-specialist
/// header, specialty search, service dropdown, radius slider, category pills,
/// location notice, specialist cards with distance/availability/fee, empty
/// state and the Ask AI banner.
///
/// The website's map grouping and outlet cards are deliberately left out:
/// this tab is for finding specialists, while nearby outlets are handled by
/// the marketplace screens.
class ProvidersScreen extends StatefulWidget {
  const ProvidersScreen({super.key, this.titleKey = 'Find Specialists'});

  final String titleKey;

  @override
  State<ProvidersScreen> createState() => _ProvidersScreenState();
}

class _SpecialistCategory {
  const _SpecialistCategory(this.value, this.label, this.icon, this.keywords);

  final String value;
  final String label;
  final IconData icon;
  final List<String> keywords;

  bool matches(String text) {
    final lower = text.toLowerCase();
    return keywords.any(lower.contains);
  }
}

class _ProvidersScreenState extends State<ProvidersScreen> {
  final _providerService = ProviderService();
  final _searchController = TextEditingController();

  late Future<List<ProviderItem>> _providersFuture;
  Future<List<String>>? _specializationsFuture;

  Position? _myPosition;
  String _locationNote = 'Detecting your location…';
  String _selectedService = '';
  String _selectedCategory = 'all';
  double _radiusKm = 10;

  static const _categories = [
    _SpecialistCategory('all', 'All Specialists', Icons.groups_outlined, []),
    _SpecialistCategory('crop', 'Crop Agronomists', Icons.agriculture_outlined,
        ['crop', 'agron', 'plant']),
    _SpecialistCategory('veterinary', 'Veterinary Doctors', Icons.pets_outlined,
        ['vet', 'animal', 'livestock']),
    _SpecialistCategory('soil', 'Soil Technicians', Icons.compost_outlined,
        ['soil', 'nutrient', 'compost']),
  ];

  @override
  void initState() {
    super.initState();
    _specializationsFuture = _providerService.fetchExtensionServiceNames();
    _providersFuture = _loadProviders();
    _resolveLocation();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _resolveLocation() async {
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (mounted) {
          setState(() => _locationNote =
              'Location not set – showing all available specialists.');
        }
        return;
      }
      final position = await Geolocator.getCurrentPosition();
      if (!mounted) return;
      setState(() {
        _myPosition = position;
        _locationNote =
            'Showing specialists within ${_radiusKm.round()} km of your farm.';
      });
    } catch (_) {
      if (mounted) {
        setState(() => _locationNote =
            'Location not set – showing all available specialists.');
      }
    }
  }

  Future<List<ProviderItem>> _loadProviders() {
    return _providerService.fetchProviders(
      search: _searchController.text.trim(),
      extensionService: _selectedService.isEmpty ? null : _selectedService,
    );
  }

  void _search() => setState(() => _providersFuture = _loadProviders());

  void _selectService(String? value) {
    setState(() {
      _selectedService = value ?? '';
      _providersFuture = _loadProviders();
    });
  }

  void _selectCategory(String value) =>
      setState(() => _selectedCategory = value);

  void _changeRadius(double value) {
    setState(() {
      _radiusKm = value;
      if (_myPosition != null) {
        _locationNote =
            'Showing specialists within ${_radiusKm.round()} km of your farm.';
      }
    });
  }

  double? _distanceKm(ProviderItem provider) {
    if (_myPosition == null ||
        provider.latitude == null ||
        provider.longitude == null) {
      return null;
    }
    return Geolocator.distanceBetween(
          _myPosition!.latitude,
          _myPosition!.longitude,
          provider.latitude!,
          provider.longitude!,
        ) /
        1000;
  }

  List<ProviderItem> _filteredProviders(List<ProviderItem> providers) {
    final category = _categories.firstWhere(
      (c) => c.value == _selectedCategory,
      orElse: () => _categories.first,
    );

    return providers.where((p) {
      if (category.keywords.isNotEmpty) {
        final haystack = [p.extensionService ?? '', ...p.tags].join(' ');
        if (!category.matches(haystack)) return false;
      }
      final distance = _distanceKm(p);
      if (_myPosition != null && distance != null && distance > _radiusKm) {
        return false;
      }
      return true;
    }).toList();
  }

  Future<void> _openAssistant(BuildContext context) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const AssistantChatScreen()),
    );
  }

  Future<void> _requestVisit(
      BuildContext context, ProviderItem provider) async {
    final contextNote = 'I was looking at ${provider.name}\'s profile'
        '${provider.extensionService != null ? ' (${provider.extensionService})' : ''}.';
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ServiceRequestFormScreen(suggestedContext: contextNote),
      ),
    );
  }

  void _showProxyNotice(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
            'Proxy calls open after FAMA assigns a specialist. Request a visit first.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(AppStrings.tr(context, widget.titleKey)),
        actions: const [NotificationBellAction()],
      ),
      body: RefreshIndicator(
        onRefresh: () async => _search(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            _buildHeader(),
            const SizedBox(height: 14),
            _buildFilters(),
            const SizedBox(height: 14),
            FutureBuilder<List<ProviderItem>>(
              future: _providersFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 48),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                if (snapshot.hasError) {
                  return Padding(
                    padding: const EdgeInsets.all(24),
                    child: Center(
                        child: Text(
                            'Could not load specialists: ${snapshot.error}')),
                  );
                }
                final providers =
                    _filteredProviders(snapshot.data ?? const <ProviderItem>[]);
                if (providers.isEmpty) {
                  return _EmptySpecialists(
                      onAskAi: () => _openAssistant(context));
                }

                return Column(
                  children: [
                    ...providers.map(
                      (p) => _SpecialistCard(
                        provider: p,
                        distanceKm: _distanceKm(p),
                        onRequestVisit: () => _requestVisit(context, p),
                        onCallProxy: () => _showProxyNotice(context),
                        onOpenProfile: () => Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) =>
                                  ProviderProfileScreen(providerId: p.id)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    _AskAiBanner(onAskAi: () => _openAssistant(context)),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(
                  color: FamaColors.primary,
                  borderRadius: BorderRadius.circular(999)),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.verified, size: 12, color: Colors.white),
                  SizedBox(width: 4),
                  Text('MAAIF Regulated',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w700)),
                ],
              ),
            ),
            Text(
              'UGANDA REGISTRY',
              style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: FamaColors.onBackground.withValues(alpha: 0.45)),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text('Verified Specialists Near You',
            style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 4),
        Text(
          'MAAIF-certified crop agronomists, veterinary doctors, and soil analysts. '
          'All visits are escrow-secured with masked calling.',
          style: TextStyle(
              fontSize: 13,
              color: FamaColors.onBackground.withValues(alpha: 0.65),
              height: 1.4),
        ),
      ],
    );
  }

  Widget _buildFilters() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: FamaColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border:
            Border.all(color: FamaColors.outlineVariant.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          TextField(
            controller: _searchController,
            onSubmitted: (_) => _search(),
            decoration: InputDecoration(
              hintText: 'Specialty, crop type, or animal…',
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none),
            ),
          ),
          const SizedBox(height: 10),
          FutureBuilder<List<String>>(
            future: _specializationsFuture,
            builder: (context, snapshot) {
              final services = ['', ...(snapshot.data ?? const <String>[])];
              return DropdownButtonFormField<String>(
                initialValue:
                    _selectedService.isEmpty ? null : _selectedService,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.medical_services_outlined,
                      color: FamaColors.primary),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none),
                ),
                hint: const Text('All Services'),
                items: [
                  const DropdownMenuItem(
                      value: '', child: Text('All Services')),
                  ...services
                      .where((s) => s.isNotEmpty)
                      .map((s) => DropdownMenuItem(value: s, child: Text(s))),
                ],
                onChanged: _selectService,
              );
            },
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(Icons.radar_outlined, size: 18, color: Colors.grey),
              const SizedBox(width: 6),
              Text('RADIUS',
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: FamaColors.onBackground.withValues(alpha: 0.55))),
              Expanded(
                child: Slider(
                  value: _radiusKm,
                  min: 5,
                  max: 50,
                  divisions: 9,
                  onChanged: _changeRadius,
                ),
              ),
              Text('${_radiusKm.round()} km',
                  style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: FamaColors.primary)),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 38,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _categories.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final category = _categories[index];
                final selected = category.value == _selectedCategory;
                return ChoiceChip(
                  label: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(category.icon, size: 14),
                      const SizedBox(width: 5),
                      Text(category.label),
                    ],
                  ),
                  selected: selected,
                  onSelected: (_) => _selectCategory(category.value),
                  selectedColor: FamaColors.primary,
                  backgroundColor: Colors.white,
                  labelStyle: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: selected ? Colors.white : FamaColors.onBackground),
                  side: BorderSide(
                      color: selected
                          ? FamaColors.primary
                          : FamaColors.outlineVariant),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(Icons.location_on_outlined,
                  size: 13,
                  color: FamaColors.onBackground.withValues(alpha: 0.45)),
              const SizedBox(width: 6),
              Expanded(
                child: Text(_locationNote,
                    style: TextStyle(
                        fontSize: 11,
                        color: FamaColors.onBackground.withValues(alpha: 0.5))),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SpecialistCard extends StatelessWidget {
  const _SpecialistCard({
    required this.provider,
    required this.distanceKm,
    required this.onRequestVisit,
    required this.onCallProxy,
    required this.onOpenProfile,
  });

  final ProviderItem provider;
  final double? distanceKm;
  final VoidCallback onRequestVisit;
  final VoidCallback onCallProxy;
  final VoidCallback onOpenProfile;

  @override
  Widget build(BuildContext context) {
    final verified = provider.status == 'approved';
    final initials = _initials(provider.name);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: FamaColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border:
            Border.all(color: FamaColors.outlineVariant.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            onTap: onOpenProfile,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Stack(
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: const BoxDecoration(
                            color: FamaColors.primary, shape: BoxShape.circle),
                        child: Center(
                          child: Text(initials,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700)),
                        ),
                      ),
                      if (verified)
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: Container(
                            width: 18,
                            height: 18,
                            decoration: BoxDecoration(
                              color: FamaColors.primary,
                              shape: BoxShape.circle,
                              border: Border.all(
                                  color: FamaColors.surfaceContainerLow,
                                  width: 2),
                            ),
                            child: const Icon(Icons.check,
                                size: 10, color: Colors.white),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(provider.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 14, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 2),
                        Text(
                          provider.extensionService ??
                              'Agricultural Specialist',
                          style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: FamaColors.primary),
                        ),
                        if (provider.district != null &&
                            provider.district!.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(provider.district!.toUpperCase(),
                                style: TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w700,
                                    color: FamaColors.onBackground
                                        .withValues(alpha: 0.45))),
                          ),
                      ],
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.green.shade200),
                    ),
                    child: Text('Available',
                        style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: Colors.green.shade800)),
                  ),
                ],
              ),
            ),
          ),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 14),
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(12)),
            child: Row(
              children: [
                _Metric(
                    label: 'Distance',
                    value: distanceKm != null
                        ? '${distanceKm!.toStringAsFixed(1)} km'
                        : '—'),
                const _Metric(label: 'Response', value: 'Fast'),
                const _Metric(label: 'Rating', value: '—'),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
            child: Column(
              children: [
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('On-farm visit fee',
                            style: TextStyle(fontSize: 10, color: Colors.grey)),
                        Text('Negotiable',
                            style: TextStyle(
                                fontSize: 13, fontWeight: FontWeight.w700)),
                      ],
                    ),
                    Row(
                      children: [
                        Icon(Icons.lock_outline,
                            size: 12, color: FamaColors.primary),
                        SizedBox(width: 4),
                        Text('Escrow protected',
                            style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: FamaColors.primary)),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: onRequestVisit,
                        icon:
                            const Icon(Icons.calendar_month_outlined, size: 14),
                        label: const Text('Request Visit',
                            style: TextStyle(fontSize: 11)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: onCallProxy,
                        icon: Icon(Icons.phone_in_talk_outlined,
                            size: 14, color: Colors.amber.shade700),
                        label: const Text('Call via FAMA',
                            style: TextStyle(fontSize: 11)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

String _initials(String name) {
  final parts = name.trim().split(RegExp(r'\s+'));
  if (parts.length == 1) {
    final word = parts.first;
    return word.substring(0, word.length > 1 ? 2 : 1).toUpperCase();
  }
  return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(label, style: const TextStyle(fontSize: 10, color: Colors.grey)),
          const SizedBox(height: 2),
          Text(value,
              style:
                  const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

class _EmptySpecialists extends StatelessWidget {
  const _EmptySpecialists({required this.onAskAi});

  final VoidCallback onAskAi;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
      decoration: BoxDecoration(
        color: FamaColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border:
            Border.all(color: FamaColors.outlineVariant.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
                color: Colors.grey.shade100, shape: BoxShape.circle),
            child: const Icon(Icons.person_search_outlined,
                size: 28, color: Colors.grey),
          ),
          const SizedBox(height: 14),
          const Text('No specialists found',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          const Text(
            'Try expanding the radius or ask FAMA AI to match you with the right specialist.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: onAskAi,
            icon: const Icon(Icons.psychology_alt, size: 18),
            label: const Text('Ask FAMA AI'),
          ),
        ],
      ),
    );
  }
}

class _AskAiBanner extends StatelessWidget {
  const _AskAiBanner({required this.onAskAi});

  final VoidCallback onAskAi;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: FamaColors.primary.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: FamaColors.primary.withValues(alpha: 0.15)),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
                color: FamaColors.primary,
                borderRadius: BorderRadius.circular(12)),
            child:
                const Icon(Icons.psychology_alt, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Not sure who you need?',
                    style:
                        TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                SizedBox(height: 2),
                Text(
                  'Describe your farm problem and FAMA AI will find the right specialist for you.',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            ),
          ),
          TextButton(onPressed: onAskAi, child: const Text('Ask AI')),
        ],
      ),
    );
  }
}
