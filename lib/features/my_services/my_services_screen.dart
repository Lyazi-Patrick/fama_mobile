import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/network/asset_url.dart';
import '../../core/theme/fama_theme.dart';
import '../../models/service.dart';
import '../../models/worker_service_options.dart';
import '../../services/service_api_service.dart';
import '../auth/auth_provider.dart';
import '../shared/section_page_header.dart';
import 'add_edit_service_screen.dart';
import 'my_worker_profile_screen.dart';

String _serviceStatusLabel(String status) {
  switch (status) {
    case 'approved':
      return 'Approved & Active';
    case 'pending':
      return 'Pending Review';
    default:
      return status.isEmpty
          ? 'Rejected'
          : status[0].toUpperCase() + status.substring(1);
  }
}

class _ServiceDetailItem {
  const _ServiceDetailItem(this.icon, this.label);

  final IconData icon;
  final String label;
}

List<_ServiceDetailItem> _detailItems(
  ServiceItem service,
  WorkerServiceOptions? options,
) {
  return [
    if (service.serviceAreaLabel != null)
      _ServiceDetailItem(Icons.location_on_outlined, service.serviceAreaLabel!),
    if (options?.pricingLabel(service.pricingModel) case final label?)
      _ServiceDetailItem(Icons.payments_outlined, label),
    if (options?.availabilityLabel(service.availability) case final label?)
      _ServiceDetailItem(Icons.schedule_outlined, label),
  ];
}

/// Mobile mirror of worker/services/index.blade.php ("My Agricultural
/// Services"): specialist header, three summary cards, service cards with
/// status/tags/admin feedback and View/Edit/Delete actions, plus the same
/// empty-state call to action.
class MyServicesScreen extends StatefulWidget {
  const MyServicesScreen({super.key, this.titleKey = 'My Services'});

  final String titleKey;

  @override
  State<MyServicesScreen> createState() => _MyServicesScreenState();
}

class _MyServicesScreenState extends State<MyServicesScreen> {
  final _service = ServiceApiService();
  late Future<List<ServiceItem>> _future;
  late Future<WorkerServiceOptions> _optionsFuture;

  @override
  void initState() {
    super.initState();
    _future = _service.fetchMyServices();
    _optionsFuture = _service.fetchWorkerServiceOptions();
  }

  void _reload() => setState(() {
        _future = _service.fetchMyServices();
        _optionsFuture = _service.fetchWorkerServiceOptions();
      });

  Future<void> _openForm({ServiceItem? service}) async {
    final options = await _optionsFuture;
    if (!mounted) return;
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            AddEditServiceScreen(service: service, options: options),
      ),
    );
    if (changed == true) _reload();
  }

  Future<void> _openDetail(
      ServiceItem service, WorkerServiceOptions options) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _ServiceDetailSheet(
        service: service,
        options: options,
        onEdit: () => _openForm(service: service),
        onDelete: () => _confirmDelete(service),
      ),
    );
  }

  Future<void> _confirmDelete(ServiceItem service) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this service?'),
        content: Text('"${service.name}" will be removed permanently.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child:
                const Text('Delete', style: TextStyle(color: FamaColors.error)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await _service.deleteService(service.id);
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    final district = Provider.of<AuthProvider>(context, listen: false)
        .user
        ?.district
        ?.trim();
    final regionLabel = (district == null || district.isEmpty)
        ? 'Uganda Region'
        : '$district Region';

    return Scaffold(
      appBar: AppBar(title: Text(AppStrings.tr(context, widget.titleKey))),
      body: RefreshIndicator(
        onRefresh: () async => _reload(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 48),
          children: [
            _HeaderCard(regionLabel: regionLabel, onAdd: () => _openForm()),
            const SizedBox(height: 14),
            FutureBuilder<WorkerServiceOptions>(
              future: _optionsFuture,
              builder: (context, optionsSnapshot) {
                final options = optionsSnapshot.data;
                return FutureBuilder<List<ServiceItem>>(
                  future: _future,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Padding(
                        padding: EdgeInsets.all(48),
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }
                    if (snapshot.hasError) {
                      return Padding(
                        padding: const EdgeInsets.all(24),
                        child: Center(
                          child: Column(
                            children: [
                              Text(
                                  'Could not load your services: ${snapshot.error}'),
                              const SizedBox(height: 12),
                              FilledButton(
                                onPressed: _reload,
                                child: const Text('Try again'),
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    final services = snapshot.data ?? [];
                    final approved =
                        services.where((s) => s.status == 'approved').length;
                    final pending =
                        services.where((s) => s.status == 'pending').length;

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _MetricsStrip(
                          total: services.length,
                          approved: approved,
                          pending: pending,
                        ),
                        const SizedBox(height: 14),
                        _ProviderProfileCard(
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const MyWorkerProfileScreen(),
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          'Service Catalog',
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                        const SizedBox(height: 10),
                        if (services.isEmpty)
                          _EmptyServices(onAdd: () => _openForm())
                        else
                          ...services.map(
                            (service) => _ServiceCard(
                              service: service,
                              options: options,
                              onView: () {
                                if (options != null) {
                                  _openDetail(service, options);
                                }
                              },
                              onEdit: () => _openForm(service: service),
                              onDelete: () => _confirmDelete(service),
                            ),
                          ),
                      ],
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _HeaderCard extends StatelessWidget {
  const _HeaderCard({required this.regionLabel, required this.onAdd});

  final String regionLabel;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionPageHeader(
          eyebrow: 'Dashboard • Specialist Catalog',
          icon: Icons.medical_services_outlined,
          title: 'My Agricultural Services',
          subtitle:
              'Manage the clinical, agronomic, and veterinary services visible to farmers in your coverage area ($regionLabel).',
          actionLabel: 'Add New Service',
          onAction: onAdd,
        ),
      ],
    );
  }
}

class _MetricsStrip extends StatelessWidget {
  const _MetricsStrip({
    required this.total,
    required this.approved,
    required this.pending,
  });

  final int total;
  final int approved;
  final int pending;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _MetricCard(
            label: 'Total Services',
            value: total,
            caption: 'Listed in your profile',
            icon: Icons.list_alt,
            background: FamaColors.surfaceContainer,
            foreground: FamaColors.onBackground,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _MetricCard(
            label: 'Active & Approved',
            value: approved,
            caption: 'Visible to farmers',
            icon: Icons.verified_outlined,
            background: const Color(0xFFECFDF5),
            foreground: FamaColors.primary,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _MetricCard(
            label: 'Pending Review',
            value: pending,
            caption: 'Awaiting verification',
            icon: Icons.schedule,
            background: const Color(0xFFFFF7ED),
            foreground: const Color(0xFFD97706),
          ),
        ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    required this.caption,
    required this.icon,
    required this.background,
    required this.foreground,
  });

  final String label;
  final int value;
  final String caption;
  final IconData icon;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
            color: FamaColors.outlineVariant.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: foreground),
          const SizedBox(height: 8),
          Text(
            value.toString(),
            style: TextStyle(
                fontSize: 22, fontWeight: FontWeight.w800, color: foreground),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
                fontSize: 10, fontWeight: FontWeight.w700, color: Colors.grey),
          ),
          const SizedBox(height: 2),
          Text(caption,
              style: const TextStyle(fontSize: 9, color: Colors.grey)),
        ],
      ),
    );
  }
}

class _ProviderProfileCard extends StatelessWidget {
  const _ProviderProfileCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: FamaColors.surfaceContainerLow,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: ListTile(
        leading: const CircleAvatar(
          backgroundColor: FamaColors.primary,
          child: Icon(Icons.person, color: Colors.white),
        ),
        title: const Text(
          'My Provider Profile',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: const Text('Bio, specializations, WhatsApp, photo'),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}

class _ServiceCard extends StatelessWidget {
  const _ServiceCard({
    required this.service,
    this.options,
    required this.onView,
    required this.onEdit,
    required this.onDelete,
  });

  final ServiceItem service;
  final WorkerServiceOptions? options;
  final VoidCallback onView;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final imageUrl = storageUrl(service.imagePath);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border:
            Border.all(color: FamaColors.outlineVariant.withValues(alpha: 0.4)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: FamaColors.primaryContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: imageUrl != null
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: CachedNetworkImage(
                                imageUrl: imageUrl,
                                fit: BoxFit.contain,
                                errorWidget: (_, __, ___) => const Icon(
                                  Icons.medical_services_outlined,
                                  color: Colors.white,
                                ),
                              ),
                            )
                          : const Icon(
                              Icons.medical_services_outlined,
                              color: Colors.white,
                              size: 26,
                            ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        service.name,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    _StatusPill(status: service.status),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: _detailItems(service, options)
                      .map((item) => Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: FamaColors.primary.withValues(alpha: 0.07),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(item.icon,
                                    size: 12, color: FamaColors.primary),
                                const SizedBox(width: 4),
                                Text(
                                  item.label,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: FamaColors.onBackground,
                                  ),
                                ),
                              ],
                            ),
                          ))
                      .toList(),
                ),
                if (service.tags.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: service.tags
                        .map(
                          (tag) => Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: FamaColors.surfaceContainer,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              '#$tag',
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: Colors.grey,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ],
                if (service.adminComments?.trim().isNotEmpty == true) ...[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF7ED),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFFDE68A)),
                    ),
                    child: Text(
                      'Admin note: ${service.adminComments}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF92400E),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: FamaColors.surfaceContainerLow.withValues(alpha: 0.7),
              border: Border(
                  top: BorderSide(
                      color: FamaColors.outlineVariant.withValues(alpha: 0.3))),
            ),
            child: Row(
              children: [
                TextButton.icon(
                  onPressed: onView,
                  icon: const Icon(Icons.visibility_outlined, size: 16),
                  label: const Text('View'),
                ),
                TextButton.icon(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined, size: 16),
                  label: const Text('Edit'),
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline,
                      size: 16, color: FamaColors.error),
                  label: const Text('Delete',
                      style: TextStyle(color: FamaColors.error)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final approved = status == 'approved';
    final pending = status == 'pending';
    final color = approved
        ? FamaColors.primary
        : pending
            ? const Color(0xFFD97706)
            : FamaColors.error;
    final background = approved
        ? const Color(0xFFECFDF5)
        : pending
            ? const Color(0xFFFFF7ED)
            : const Color(0xFFFEF2F2);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        _serviceStatusLabel(status),
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

class _EmptyServices extends StatelessWidget {
  const _EmptyServices({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
            color: FamaColors.outlineVariant.withValues(alpha: 0.35)),
      ),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: FamaColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(
              Icons.medical_services_outlined,
              size: 32,
              color: FamaColors.primary,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'No Services Published Yet',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          const Text(
            'Choose from the official FAMA service catalog, add your specializations and service area, and farmers in your district can find and book you.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: Colors.grey, height: 1.5),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.add_circle_outline, size: 18),
            label: const Text('Publish Your First Service'),
          ),
        ],
      ),
    );
  }
}

class _ServiceDetailSheet extends StatelessWidget {
  const _ServiceDetailSheet({
    required this.service,
    required this.options,
    required this.onEdit,
    required this.onDelete,
  });

  final ServiceItem service;
  final WorkerServiceOptions options;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final imageUrl = storageUrl(service.imagePath);
    final created = service.createdAt == null
        ? null
        : DateFormat('MMM d, y').format(service.createdAt!);

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: FamaColors.outlineVariant,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                _StatusPill(status: service.status),
                const Spacer(),
                if (created != null)
                  Text('Created $created',
                      style: const TextStyle(fontSize: 11, color: Colors.grey)),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              service.name,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            if (imageUrl != null) ...[
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: SizedBox(
                  height: 200,
                  width: double.infinity,
                  child: CachedNetworkImage(
                    imageUrl: imageUrl,
                    fit: BoxFit.contain,
                    errorWidget: (_, __, ___) => Container(
                      color: FamaColors.surfaceContainer,
                      child: const Icon(Icons.image_not_supported_outlined),
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 18),
            const Text(
              'SERVICE DETAILS',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: Colors.grey,
                letterSpacing: 1,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _detailItems(service, options)
                  .map((item) => Container(
                        width: (MediaQuery.of(context).size.width - 56) / 2,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: FamaColors.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Icon(item.icon,
                                size: 16, color: FamaColors.primary),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(item.label,
                                  style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600)),
                            ),
                          ],
                        ),
                      ))
                  .toList(),
            ),
            if (service.description?.trim().isNotEmpty == true) ...[
              const SizedBox(height: 10),
              Text('Legacy note: ${service.description}',
                  style: const TextStyle(fontSize: 12, color: Colors.grey)),
            ],
            if (service.tags.isNotEmpty) ...[
              const SizedBox(height: 18),
              const Text(
                'SPECIALIZATION TAGS',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: Colors.grey,
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: service.tags
                    .map(
                      (tag) => Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: FamaColors.surfaceContainer,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child:
                            Text('#$tag', style: const TextStyle(fontSize: 11)),
                      ),
                    )
                    .toList(),
              ),
            ],
            if (service.adminComments?.trim().isNotEmpty == true) ...[
              const SizedBox(height: 18),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF7ED),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFFDE68A)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'ADMIN FEEDBACK',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF92400E),
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      service.adminComments!,
                      style: const TextStyle(
                          fontSize: 12, color: Color(0xFF92400E)),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onEdit,
                    icon: const Icon(Icons.edit_outlined, size: 16),
                    label: const Text('Edit'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: onDelete,
                    style: FilledButton.styleFrom(
                        backgroundColor: FamaColors.error),
                    icon: const Icon(Icons.delete_outline, size: 16),
                    label: const Text('Delete'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
