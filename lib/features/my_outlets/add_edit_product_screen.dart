import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/material.dart';
import '../../core/theme/fama_theme.dart';
import '../../models/marketplace.dart';
import '../../services/marketplace_service.dart';
import '../shared/tag_multi_select.dart';

class AddEditProductScreen extends StatefulWidget {
  const AddEditProductScreen({super.key, required this.outletId, this.product});

  final int outletId;

  /// Pass an existing product to edit it; leave null to create a new one.
  final Product? product;

  @override
  State<AddEditProductScreen> createState() => _AddEditProductScreenState();
}

class _AddEditProductScreenState extends State<AddEditProductScreen> {
  final _service = MarketplaceService();
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _priceController;

  File? _pickedImage;
  Set<int> _selectedTagIds = {};
  bool _isSubmitting = false;
  String? _errorMessage;

  bool get _isEditing => widget.product != null;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.product?.name);
    _descriptionController = TextEditingController(text: widget.product?.description);
    _priceController = TextEditingController(text: widget.product?.price.toStringAsFixed(0));
    // Note: existing tags come back as names from the API (not ids), so we
    // can't pre-check them in the id-based picker without an extra lookup.
    // Good enough for now -- editing simply lets you re-pick tags fresh.
  }

  Future<void> _pickImage() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (picked != null) setState(() => _pickedImage = File(picked.path));
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });
    try {
      final price = double.parse(_priceController.text.trim());
      final Map<String, dynamic> result;
      if (_isEditing) {
        result = await _service.updateProduct(
          widget.product!.id,
          name: _nameController.text.trim(),
          description: _descriptionController.text.trim(),
          price: price,
          image: _pickedImage,
          tagIds: _selectedTagIds.isEmpty ? null : _selectedTagIds.toList(),
        );
      } else {
        result = await _service.createProduct(
          outletId: widget.outletId,
          name: _nameController.text.trim(),
          description: _descriptionController.text.trim(),
          price: price,
          image: _pickedImage,
          tagIds: _selectedTagIds.toList(),
        );
      }
      if (!mounted) return;
      final status = result['publication_status'] as String?;
      final message = result['publication_message'] as String? ??
          'Product saved. FAMA will review it before it appears in the marketplace.';
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          icon: Icon(
            status == 'rejected' ? Icons.info_outline : Icons.check_circle_outline,
            color: status == 'rejected' ? FamaColors.error : FamaColors.primary,
          ),
          title: Text(status == 'approved'
              ? 'Live in the Marketplace'
              : status == 'rejected'
                  ? 'Not Published'
                  : 'Submitted for Review'),
          content: Text(message),
          actions: [
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Done'),
            ),
          ],
        ),
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      setState(() => _errorMessage = 'Could not save this product. Please check your details and try again.');
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEditing ? 'Edit Product' : 'Add Product')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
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
                        ? Image.file(_pickedImage!, fit: BoxFit.cover, width: double.infinity)
                        : const Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.add_photo_alternate_outlined, size: 32, color: FamaColors.primary),
                                SizedBox(height: 8),
                                Text('Tap to add a photo'),
                              ],
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(labelText: 'Product name'),
                  validator: (v) => (v == null || v.isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _descriptionController,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Description'),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _priceController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Price (UGX)', prefixText: 'UGX '),
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'Required';
                    if (double.tryParse(v) == null) return 'Enter a valid number';
                    return null;
                  },
                ),
                const SizedBox(height: 20),
                Text('Product categories', style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: 4),
                Text(
                  'Pick the categories that best describe this input so farmers can find it.',
                  style: TextStyle(fontSize: 12, color: FamaColors.onBackground.withValues(alpha: 0.65)),
                ),
                const SizedBox(height: 8),
                TagMultiSelect(
                  selectedIds: _selectedTagIds,
                  onChanged: (ids) => setState(() => _selectedTagIds = ids),
                  category: 'product',
                ),
                if (_errorMessage != null) ...[
                  const SizedBox(height: 12),
                  Text(_errorMessage!, style: const TextStyle(color: FamaColors.error)),
                ],
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _isSubmitting ? null : _submit,
                  child: _isSubmitting
                      ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : Text(_isEditing ? 'Save Changes' : 'Add Product'),
                ),
                if (!_isEditing) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Clean products go live in the marketplace right away; flagged ones are reviewed by FAMA first.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: FamaColors.onBackground.withValues(alpha: 0.6), fontSize: 12),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
