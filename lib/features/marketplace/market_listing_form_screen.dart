import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/theme/fama_theme.dart';
import '../../models/marketplace.dart';
import '../../models/marketplace_categories.dart';
import '../../services/marketplace_service.dart';

/// Mobile equivalent of the website's Find Market create form. The allowed
/// types passed from HomeShell enforce the same role rules as the web:
/// dealer -> agricultural input, worker -> service, farmer -> produce.
class MarketListingFormScreen extends StatefulWidget {
  const MarketListingFormScreen({
    super.key,
    required this.allowedTypes,
    this.titleKey = 'Add Listing',
  });

  final Set<String> allowedTypes;
  final String titleKey;

  @override
  State<MarketListingFormScreen> createState() => _MarketListingFormScreenState();
}

class _MarketListingFormScreenState extends State<MarketListingFormScreen> {
  final _service = MarketplaceService();
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _priceController = TextEditingController();
  final _unitController = TextEditingController();

  late String _type;
  String? _category;
  final List<File> _images = <File>[];
  bool _submitting = false;
  String? _error;
  MarketListingItem? _result;

  static const _typeLabels = {
    'product': 'Farm Produce & Goods',
    'service': 'Extension & Vet Service',
    'agricultural_input': 'Agricultural Input',
  };

  @override
  void initState() {
    super.initState();
    final types = widget.allowedTypes.toList()..sort();
    _type = types.firstWhere(
      (t) => _typeLabels.containsKey(t),
      orElse: () => 'product',
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _unitController.dispose();
    super.dispose();
  }

  Future<void> _pickImages() async {
    final picked = await ImagePicker().pickMultiImage(imageQuality: 85);
    if (picked.isEmpty) return;
    setState(() {
      for (final file in picked) {
        if (_images.length >= 5) break;
        _images.add(File(file.path));
      }
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_type == 'agricultural_input' && _category == null) {
      setState(() => _error = 'Choose the closest input category.');
      return;
    }
    if (_images.isEmpty) {
      setState(() => _error = 'Add at least one clear photo of your stock.');
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      final listing = await _service.submitMarketListing(
        type: _type,
        category: _type == 'agricultural_input' ? _category : null,
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        price: double.parse(_priceController.text.trim()),
        unit: _unitController.text.trim(),
        images: _images,
      );
      if (mounted) setState(() => _result = listing);
    } catch (e) {
      setState(() => _error = 'Could not submit the listing. Check the details and try again.');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_result != null) return _SuccessView(listing: _result!, onDone: () => Navigator.of(context).pop(true));

    final canChooseType = widget.allowedTypes.length > 1;
    final isInput = _type == 'agricultural_input';

    return Scaffold(
      appBar: AppBar(title: Text(widget.titleKey)),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('List on FAMA', style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 4),
            const Text(
              'Complete listings from verified sellers are checked automatically and go live straight away.',
              style: TextStyle(fontSize: 13, color: Colors.grey),
            ),
            const SizedBox(height: 20),
            if (canChooseType)
              DropdownButtonFormField<String>(
                initialValue: _type,
                decoration: const InputDecoration(labelText: 'Listing type'),
                items: widget.allowedTypes
                    .where((t) => _typeLabels.containsKey(t))
                    .map((t) => DropdownMenuItem(value: t, child: Text(_typeLabels[t]!)))
                    .toList(),
                onChanged: (value) => setState(() {
                  _type = value ?? _type;
                  _category = null;
                }),
              ),
            if (canChooseType) const SizedBox(height: 16),
            if (isInput) ...[
              DropdownButtonFormField<String>(
                initialValue: _category,
                decoration: const InputDecoration(
                  labelText: 'Input category',
                  hintText: 'Choose the closest category',
                ),
                items: inputCategories
                    .map((c) => DropdownMenuItem(value: c.value, child: Text(c.label)))
                    .toList(),
                validator: (value) => value == null ? 'Choose a category' : null,
                onChanged: (value) => setState(() => _category = value),
              ),
              const SizedBox(height: 6),
              const Text(
                'Related items are grouped: seeds, soil & crop nutrition, crop protection, '
                'tools & machinery, animal feed & health, irrigation, storage and greenhouse supplies.',
                style: TextStyle(fontSize: 11, color: Colors.grey),
              ),
              const SizedBox(height: 16),
            ],
            TextFormField(
              controller: _titleController,
              decoration: InputDecoration(
                labelText: isInput ? 'Product name' : 'Title',
                hintText: isInput ? 'e.g. NPK 17:17:17' : 'e.g. Maize Longe 5',
              ),
              validator: (value) => (value == null || value.trim().length < 8)
                  ? 'Use at least 8 characters'
                  : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _descriptionController,
              maxLines: 5,
              decoration: const InputDecoration(
                labelText: 'Detailed description',
                hintText: 'Include quantity, packaging, location, registration details if applicable…',
                alignLabelWithHint: true,
              ),
              validator: (value) => (value == null || value.trim().length < 30)
                  ? 'Add at least 30 characters'
                  : null,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _priceController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Price (UGX)'),
                    validator: (value) {
                      final price = double.tryParse(value?.trim() ?? '');
                      if (price == null || price < 1) return 'Enter a valid price';
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _unitController,
                    decoration: const InputDecoration(
                      labelText: 'Unit',
                      hintText: 'per bag, per litre, per visit',
                    ),
                    validator: (value) => (value == null || value.trim().isEmpty)
                        ? 'Required'
                        : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Text('Stock photos', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 6),
            const Text(
              'Upload up to 5 photos. For inputs, photograph the label showing registration and expiry.',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ..._images.asMap().entries.map((entry) {
                  final index = entry.key;
                  return Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.file(entry.value, width: 72, height: 72, fit: BoxFit.cover),
                      ),
                      Positioned(
                        top: 0,
                        right: 0,
                        child: InkWell(
                          onTap: () => setState(() => _images.removeAt(index)),
                          child: const CircleAvatar(
                            radius: 10,
                            backgroundColor: Colors.black54,
                            child: Icon(Icons.close, size: 12, color: Colors.white),
                          ),
                        ),
                      ),
                    ],
                  );
                }),
                if (_images.length < 5)
                  InkWell(
                    onTap: _pickImages,
                    child: Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: FamaColors.surfaceContainer,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: FamaColors.outlineVariant),
                      ),
                      child: const Icon(Icons.add_photo_alternate_outlined, color: FamaColors.primary),
                    ),
                  ),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: 16),
              Text(_error!, style: const TextStyle(color: Colors.red, fontSize: 13)),
            ],
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _submitting ? null : _submit,
              icon: _submitting
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.send_outlined),
              label: Text(_submitting ? 'Submitting…' : 'Submit for Quality Review'),
            ),
          ],
        ),
      ),
    );
  }
}

class _SuccessView extends StatelessWidget {
  const _SuccessView({required this.listing, required this.onDone});

  final MarketListingItem listing;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final rejected = listing.status == 'rejected';
    return Scaffold(
      appBar: AppBar(title: const Text('Listing submitted')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                rejected ? Icons.error_outline : Icons.check_circle_outline,
                size: 56,
                color: rejected ? Colors.amber.shade800 : FamaColors.primary,
              ),
              const SizedBox(height: 16),
              Text(
                rejected ? 'This listing needs changes' : 'Your listing was submitted',
                style: Theme.of(context).textTheme.headlineMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                rejected
                    ? (listing.reviewSummary ?? 'Check the details and submit again.')
                    : 'Status: ${listing.statusLabel}. You can track it under your listings.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 24),
              FilledButton(onPressed: onDone, child: const Text('Done')),
            ],
          ),
        ),
      ),
    );
  }
}
