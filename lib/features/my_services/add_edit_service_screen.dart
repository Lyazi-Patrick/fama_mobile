import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/material.dart';
import '../../core/theme/fama_theme.dart';
import '../../models/service.dart';
import '../../models/tag.dart';
import '../../models/worker_service_options.dart';
import '../../services/service_api_service.dart';

/// Catalog-bound create/edit form for an extension worker's agricultural
/// service. Mirrors Laravel's `livewire/worker-service-form.blade.php`:
/// canonical service name, cascading specializations, service area, coverage
/// radius, pricing model, availability and an optional full-image photo.
/// Free-text names and descriptions are intentionally absent.
class AddEditServiceScreen extends StatefulWidget {
  const AddEditServiceScreen({super.key, this.service, this.options});

  final ServiceItem? service;
  final WorkerServiceOptions? options;

  @override
  State<AddEditServiceScreen> createState() => _AddEditServiceScreenState();
}

class _AddEditServiceScreenState extends State<AddEditServiceScreen> {
  final _service = ServiceApiService();
  final _formKey = GlobalKey<FormState>();
  late final Future<WorkerServiceOptions> _optionsFuture;

  int? _extensionServiceId;
  Set<int> _selectedTagIds = {};
  String _serviceArea = '';
  int? _coverageRadiusKm;
  String _pricingModel = '';
  String _availability = '';
  File? _pickedImage;
  bool _isSubmitting = false;
  String? _areaError;
  String? _errorMessage;

  bool get _isEditing => widget.service != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.service;
    _extensionServiceId = existing?.extensionServiceId;
    _selectedTagIds = Set<int>.from(existing?.tagIds ?? const []);
    _serviceArea = existing?.serviceArea ?? '';
    _coverageRadiusKm = existing?.coverageRadiusKm;
    _pricingModel = existing?.pricingModel ?? '';
    _availability = existing?.availability ?? '';
    _optionsFuture = widget.options != null
        ? Future.value(widget.options)
        : _service.fetchWorkerServiceOptions();
  }

  Future<void> _pickImage() async {
    final picked = await ImagePicker()
        .pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (picked != null) setState(() => _pickedImage = File(picked.path));
  }

  Future<void> _submit() async {
    setState(() =>
        _areaError = _serviceArea.isEmpty ? 'Select a service area' : null);
    if (!_formKey.currentState!.validate() || _areaError != null) return;
    if (_extensionServiceId == null) return;

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      final isNationwide = _serviceArea == (await _optionsFuture).nationwide;
      final coverageRadiusKm = isNationwide ? null : _coverageRadiusKm;

      if (_isEditing) {
        await _service.updateService(
          widget.service!.id,
          extensionServiceId: _extensionServiceId!,
          tagIds: _selectedTagIds.toList(),
          serviceArea: _serviceArea.trim(),
          coverageRadiusKm: coverageRadiusKm,
          pricingModel: _pricingModel,
          availability: _availability,
          image: _pickedImage,
        );
      } else {
        await _service.createService(
          extensionServiceId: _extensionServiceId!,
          tagIds: _selectedTagIds.toList(),
          serviceArea: _serviceArea.trim(),
          coverageRadiusKm: coverageRadiusKm,
          pricingModel: _pricingModel,
          availability: _availability,
          image: _pickedImage,
        );
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      setState(() => _errorMessage =
          'Could not save this service. Please check your details and try again.');
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<WorkerServiceOptions>(
      future: _optionsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Scaffold(
            appBar: AppBar(
                title: Text(_isEditing ? 'Edit Service' : 'Add Service')),
            body: const Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError || snapshot.data == null) {
          return Scaffold(
            appBar: AppBar(
                title: Text(_isEditing ? 'Edit Service' : 'Add Service')),
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Could not load the FAMA service catalog.'),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Close'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        final options = snapshot.data!;
        final selectedService =
            options.services.cast<CatalogServiceOption?>().firstWhere(
                  (s) => s?.id == _extensionServiceId,
                  orElse: () => null,
                );
        final specializations =
            selectedService?.specializations ?? const <Tag>[];
        final isNationwide = _serviceArea == options.nationwide;
        final areaLabels = <String, String>{
          options.nationwide: options.nationwide,
          for (final entry in options.districtGroups.entries)
            for (final district in entry.value)
              district: '$district (${entry.key} Region)',
        };
        final areaChoices = <String>[
          options.nationwide,
          ...options.districts,
          if (_serviceArea.isNotEmpty && !areaLabels.containsKey(_serviceArea))
            _serviceArea,
        ];

        return Scaffold(
          appBar:
              AppBar(title: Text(_isEditing ? 'Edit Service' : 'Add Service')),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Choose an official service name so farmers find your work consistently.',
                      style: TextStyle(
                          fontSize: 13,
                          color:
                              FamaColors.onBackground.withValues(alpha: 0.7)),
                    ),
                    const SizedBox(height: 16),

                    // 1. Canonical service name
                    DropdownButtonFormField<int>(
                      initialValue: _extensionServiceId,
                      decoration:
                          const InputDecoration(labelText: 'Service name'),
                      items: options.services
                          .map((s) => DropdownMenuItem<int>(
                                value: s.id,
                                child: Text(s.name),
                              ))
                          .toList(),
                      onChanged: (value) => setState(() {
                        _extensionServiceId = value;
                        _selectedTagIds = {};
                      }),
                      validator: (v) =>
                          v == null ? 'Select a service from the list' : null,
                    ),
                    const SizedBox(height: 20),

                    // 2. Cascading specializations
                    Text('Specializations',
                        style: Theme.of(context).textTheme.headlineMedium),
                    const SizedBox(height: 8),
                    if (specializations.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: FamaColors.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          'Select a service name to see its specializations.',
                          style: TextStyle(fontSize: 13, color: Colors.grey),
                        ),
                      )
                    else
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: specializations.map((tag) {
                          final selected = _selectedTagIds.contains(tag.id);
                          return FilterChip(
                            label: Text(tag.name),
                            selected: selected,
                            onSelected: (value) => setState(() {
                              if (value) {
                                _selectedTagIds.add(tag.id);
                              } else {
                                _selectedTagIds.remove(tag.id);
                              }
                            }),
                          );
                        }).toList(),
                      ),
                    if (_selectedTagIds.isEmpty)
                      const Padding(
                        padding: EdgeInsets.only(top: 6),
                        child: Text('Select at least one specialization.',
                            style: TextStyle(
                                fontSize: 12, color: FamaColors.error)),
                      ),
                    const SizedBox(height: 20),

                    // 3. Service area + coverage radius (searchable official
                    // Uganda districts/cities with their region shown)
                    DropdownMenu<String>(
                      width: double.infinity,
                      menuHeight: 320,
                      enableFilter: true,
                      enableSearch: false,
                      initialSelection:
                          _serviceArea.isEmpty ? null : _serviceArea,
                      label: const Text('Service area'),
                      hintText: 'Search district or region',
                      errorText: _areaError,
                      dropdownMenuEntries: [
                        for (final area in areaChoices)
                          DropdownMenuEntry<String>(
                            value: area,
                            label: areaLabels[area] ?? area,
                          ),
                      ],
                      onSelected: (value) => setState(() {
                        _serviceArea = value ?? '';
                        _areaError = null;
                        if (_serviceArea == options.nationwide) {
                          _coverageRadiusKm = null;
                        }
                      }),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        'Choose from Uganda\'s official districts and cities, or type to search.',
                        style: TextStyle(
                          fontSize: 11,
                          color:
                              FamaColors.onBackground.withValues(alpha: 0.55),
                        ),
                      ),
                    ),
                    if (!isNationwide) ...[
                      const SizedBox(height: 16),
                      DropdownButtonFormField<int?>(
                        initialValue: _coverageRadiusKm,
                        decoration:
                            const InputDecoration(labelText: 'Coverage radius'),
                        items: [
                          const DropdownMenuItem<int?>(
                            value: null,
                            child: Text('Within district only'),
                          ),
                          for (final radius in options.coverageRadiiKm)
                            DropdownMenuItem<int?>(
                              value: radius,
                              child: Text('$radius km radius'),
                            ),
                        ],
                        onChanged: (value) =>
                            setState(() => _coverageRadiusKm = value),
                      ),
                    ],
                    const SizedBox(height: 16),

                    // 4. Pricing model
                    DropdownButtonFormField<String>(
                      initialValue:
                          _pricingModel.isEmpty ? null : _pricingModel,
                      decoration:
                          const InputDecoration(labelText: 'Pricing model'),
                      items: options.pricingModels
                          .map((m) => DropdownMenuItem<String>(
                                value: m.value,
                                child: Text(m.label),
                              ))
                          .toList(),
                      onChanged: (value) =>
                          setState(() => _pricingModel = value ?? ''),
                      validator: (v) => v == null || v.isEmpty
                          ? 'Select a pricing model'
                          : null,
                    ),
                    const SizedBox(height: 16),

                    // 5. Availability
                    DropdownButtonFormField<String>(
                      initialValue:
                          _availability.isEmpty ? null : _availability,
                      decoration:
                          const InputDecoration(labelText: 'Availability'),
                      items: options.availabilityOptions
                          .map((o) => DropdownMenuItem<String>(
                                value: o.value,
                                child: Text(o.label),
                              ))
                          .toList(),
                      onChanged: (value) =>
                          setState(() => _availability = value ?? ''),
                      validator: (v) =>
                          v == null || v.isEmpty ? 'Select availability' : null,
                    ),
                    const SizedBox(height: 20),

                    // 6. Optional photo, shown in full without cropping
                    GestureDetector(
                      onTap: _pickImage,
                      child: Container(
                        height: 160,
                        decoration: BoxDecoration(
                          color: FamaColors.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: FamaColors.outlineVariant),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: _pickedImage != null
                            ? Image.file(_pickedImage!,
                                fit: BoxFit.contain, width: double.infinity)
                            : const Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.add_photo_alternate_outlined,
                                        size: 32, color: FamaColors.primary),
                                    SizedBox(height: 8),
                                    Text('Tap to add a photo (optional)'),
                                  ],
                                ),
                              ),
                      ),
                    ),
                    if (_errorMessage != null) ...[
                      const SizedBox(height: 12),
                      Text(_errorMessage!,
                          style: const TextStyle(color: FamaColors.error)),
                    ],
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: _isSubmitting ? null : _submit,
                      child: _isSubmitting
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white))
                          : Text(_isEditing ? 'Save Changes' : 'Save Service'),
                    ),
                    if (!_isEditing) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Your specialist profile is kept in sync so farmers can find you.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: FamaColors.onBackground.withValues(alpha: 0.6),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
