import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/theme/fama_theme.dart';
import '../../models/ad.dart';
import '../../services/ad_service.dart';

class SubmitAdScreen extends StatefulWidget {
  const SubmitAdScreen({super.key, this.titleKey = 'Create New Ad'});
  final String titleKey;

  @override
  State<SubmitAdScreen> createState() => _SubmitAdScreenState();
}

class _SubmitAdScreenState extends State<SubmitAdScreen> {
  final _service = AdService();
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();

  File? _pickedImage;
  AdQuote? _quote;
  AdSubmitResult? _result;
  bool _isSubmitting = false;
  bool _isCheckingPayment = false;
  String? _errorMessage;

  static final _phonePattern =
      RegExp(r'(?:\+?256[\s\-]?7\d{8}|(?<!\d)07\d{8})');
  static final _urlPattern = RegExp(
      r'https?:\/\/|www\.|\b[\w-]+\.(?:com|ug|co|org)\b',
      caseSensitive: false);

  @override
  void initState() {
    super.initState();
    _loadQuote();
  }

  Future<void> _loadQuote() async {
    try {
      final quote = await _service.fetchQuote();
      if (mounted) setState(() => _quote = quote);
    } catch (_) {
      // Defaults below still show the system-managed campaign clearly.
    }
  }

  Future<void> _pickImage() async {
    final picked = await ImagePicker()
        .pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (picked != null) setState(() => _pickedImage = File(picked.path));
  }

  String? _validateNoContact(String? value, {required String label}) {
    final text = (value ?? '').trim();
    if (_phonePattern.hasMatch(text)) {
      return '$label must not include phone/WhatsApp numbers.';
    }
    if (_urlPattern.hasMatch(text)) {
      return '$label must not include links.';
    }
    return null;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_pickedImage == null) {
      setState(() => _errorMessage = 'Please add a poster image for your ad.');
      return;
    }
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });
    try {
      final result = await _service.submitAd(
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        image: _pickedImage!,
      );
      if (!mounted) return;
      setState(() => _result = result);
    } catch (_) {
      setState(() => _errorMessage =
          'Could not submit your ad. Please check the details and try again.');
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _checkPayment() async {
    final result = _result;
    if (result == null) return;
    setState(() => _isCheckingPayment = true);
    try {
      final updated = await _service.checkPayment(result.ad.id);
      if (!mounted) return;
      setState(() => _result = AdSubmitResult(
            ad: updated.ad,
            message: updated.message,
            status: result.status,
            paymentRequired: !updated.ad.isPaymentSettled,
          ));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content:
                Text('Could not check payment right now. Try again shortly.')),
      );
    } finally {
      if (mounted) setState(() => _isCheckingPayment = false);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;
    if (result != null) {
      return _buildResultScreen(result);
    }

    final quote = _quote;
    final isWorker = quote?.isWorkerCampaign ?? false;

    return Scaffold(
      appBar: AppBar(title: Text(widget.titleKey)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  isWorker
                      ? 'Promote your extension and vet services through FAMA service requests.'
                      : 'Promote your inputs, stock and depot to farmers across FAMA.',
                  style: TextStyle(
                      color: FamaColors.onBackground.withValues(alpha: 0.7),
                      fontSize: 12),
                ),
                const SizedBox(height: 16),
                if (quote != null) ...[
                  _buildSystemCampaignCard(quote),
                  const SizedBox(height: 14),
                  _buildPaymentNotice(quote),
                  const SizedBox(height: 16),
                ],
                TextFormField(
                  controller: _titleController,
                  maxLength: 120,
                  decoration: InputDecoration(
                    labelText: 'Advert title',
                    hintText: isWorker
                        ? 'e.g. Certified crop spraying & vet services in Masaka'
                        : 'e.g. Certified maize seed at Nyendo depot',
                  ),
                  validator: (v) {
                    final text = (v ?? '').trim();
                    if (text.length < 5) {
                      return 'Title must be at least 5 characters.';
                    }
                    return _validateNoContact(v, label: 'Title');
                  },
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _descriptionController,
                  maxLines: 4,
                  maxLength: 255,
                  decoration: const InputDecoration(
                    labelText: 'Ad description',
                    hintText: 'What are you promoting?',
                    alignLabelWithHint: true,
                  ),
                  validator: (v) {
                    final text = (v ?? '').trim();
                    if (text.length < 15) {
                      return 'Description must be at least 15 characters.';
                    }
                    return _validateNoContact(v, label: 'Description');
                  },
                ),
                const SizedBox(height: 16),
                Text('Ad poster image',
                    style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 8),
                GestureDetector(
                  onTap: _pickImage,
                  child: Container(
                    height: 190,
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
                                Text('Tap to add a poster image (required)'),
                                SizedBox(height: 4),
                                Text('JPG/PNG/WebP, max 4MB',
                                    style: TextStyle(
                                        fontSize: 11,
                                        color: FamaColors.outline)),
                              ],
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 6),
                const Text('Images are shown fully (not cropped).',
                    style: TextStyle(fontSize: 11, color: FamaColors.outline)),
                if (_errorMessage != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: FamaColors.error.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(_errorMessage!,
                        style: const TextStyle(color: FamaColors.error)),
                  ),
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
                      : Text(quote == null
                          ? 'Submit Ad'
                          : '${quote.paymentBypass ? 'Submit Ad (Test Mode)' : 'Submit & Pay'} ${quote.priceLabel}'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSystemCampaignCard(AdQuote quote) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: FamaColors.primary.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: FamaColors.primary.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.settings_suggest_outlined,
                  size: 16, color: FamaColors.primary),
              const SizedBox(width: 6),
              Expanded(
                child: Text('${quote.roleLabel} · Set by FAMA',
                    style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: FamaColors.primary)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _systemRow('Button text', quote.ctaText),
          const SizedBox(height: 6),
          _systemRow('Duration', quote.durationLabel),
          const SizedBox(height: 6),
          _systemRow('Opens on FAMA', quote.destinationLabel),
          const SizedBox(height: 6),
          _systemRow('Where it appears', quote.placementLabel),
          const SizedBox(height: 10),
          const Text(
            'Button text, duration, destination link and placement are managed by FAMA and cannot be edited.',
            style: TextStyle(fontSize: 10, color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _systemRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
            width: 110,
            child: Text(label,
                style: const TextStyle(fontSize: 11, color: Colors.grey))),
        Expanded(
            child: Text(value,
                style: const TextStyle(
                    fontSize: 11, fontWeight: FontWeight.w700))),
      ],
    );
  }

  Widget _buildPaymentNotice(AdQuote quote) {
    if (quote.paymentBypass) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF8E1),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFFFE082)),
        ),
        child: const Text(
          'Testing mode: payment is waived and recorded as a test bypass until a payment provider is connected.',
          style: TextStyle(fontSize: 11, color: Color(0xFF78350F)),
        ),
      );
    }
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF3E0),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFFFCC80)),
      ),
      child: Text(
        '${quote.priceLabel} / ${quote.durationLabel} upfront. ${quote.momoConfigured ? 'An ${quote.paymentProviderLabel} prompt will be sent when you submit. Your advert goes live after payment and moderation.' : 'Online payment is not connected yet. A FAMA admin will confirm your payment before the advert goes live.'} Paid campaigns are non-refundable, but you can delete your advert anytime.',
        style: const TextStyle(
            fontSize: 11, color: Color(0xFF92400E), height: 1.4),
      ),
    );
  }

  Widget _buildResultScreen(AdSubmitResult result) {
    final settled = result.ad.isPaymentSettled;
    final bypassed = result.ad.paymentStatus == 'bypassed';

    return Scaffold(
      appBar: AppBar(
          title: Text(settled ? 'Advert Submitted' : 'Complete Payment')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                settled ? Icons.check_circle_outline : Icons.payments_outlined,
                color: settled ? FamaColors.primary : const Color(0xFFD97706),
                size: 56,
              ),
              const SizedBox(height: 16),
              Text(
                settled
                    ? (bypassed
                        ? 'Advert submitted (test mode)'
                        : 'Advert submitted')
                    : result.ad.paymentStatusLabel,
                style: Theme.of(context).textTheme.headlineMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              Text(result.message, textAlign: TextAlign.center),
              if (!settled) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: FamaColors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      Text('Fee: ${result.ad.formattedPrice} · 30 days',
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 6),
                      const Text(
                        'Your advert is saved and will enter moderation once payment is confirmed. You can delete it anytime from My Advertisements (no refund).',
                        style: TextStyle(fontSize: 11, color: Colors.grey),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: _isCheckingPayment ? null : _checkPayment,
                  icon: _isCheckingPayment
                      ? const SizedBox(
                          height: 16,
                          width: 16,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.refresh),
                  label: const Text('Check payment status'),
                ),
              ],
              const SizedBox(height: 24),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('Done'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
