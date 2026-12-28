import 'package:flutter/material.dart';
import '../../core/theme/fama_theme.dart';
import '../../services/service_request_api_service.dart';

/// Stakeholder decision: farmers no longer request a specific extension
/// worker directly (to protect FAMA's role in the relationship / farmer
/// retention). This form submits to FAMA's dispatch queue instead --
/// FAMA matches and assigns a specialist afterward. [contextNote] is only
/// displayed as a non-editable note about what the farmer was browsing;
/// the description always contains the farmer's own plain-words problem.
class ServiceRequestFormScreen extends StatefulWidget {
  const ServiceRequestFormScreen({super.key, this.contextNote});

  final String? contextNote;

  @override
  State<ServiceRequestFormScreen> createState() =>
      _ServiceRequestFormScreenState();
}

class _ServiceRequestFormScreenState extends State<ServiceRequestFormScreen> {
  final _service = ServiceRequestApiService();
  final _descriptionController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isSubmitting = false;
  String? _errorMessage;
  bool _submitted = false;

  @override
  void dispose() {
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });
    try {
      await _service.create(description: _descriptionController.text.trim());
      setState(() => _submitted = true);
    } catch (e) {
      setState(() =>
          _errorMessage = 'Could not send your request. Please try again.');
    } finally {
      setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_submitted) {
      return Scaffold(
        appBar: AppBar(title: const Text('Request Sent')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.check_circle_outline,
                    color: FamaColors.primary, size: 56),
                const SizedBox(height: 16),
                Text('Request sent to FAMA',
                    style: Theme.of(context).textTheme.headlineMedium,
                    textAlign: TextAlign.center),
                const SizedBox(height: 8),
                const Text(
                  "Our team will review your request and assign the right specialist. You'll see it under My Requests once someone is assigned.",
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: () =>
                      Navigator.of(context).popUntil((route) => route.isFirst),
                  child: const Text('Done'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Request a Specialist')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Describe what you need help with',
                    style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: 8),
                Text(
                  'Be specific -- crop type, symptoms, timing. FAMA will assign a qualified specialist to reach out to you.',
                  style: TextStyle(
                      color: FamaColors.onBackground.withValues(alpha: 0.6)),
                ),
                if (widget.contextNote != null) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: FamaColors.primary.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                          color: FamaColors.primary.withValues(alpha: 0.18)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.person_search_outlined,
                            size: 18, color: FamaColors.primary),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${widget.contextNote}\nFAMA will review your problem and assign the best available specialist.',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                TextFormField(
                  controller: _descriptionController,
                  maxLines: 6,
                  decoration: const InputDecoration(
                    hintText:
                        'e.g. My tomato plants have yellowing leaves and I\'m not sure if it\'s a nutrient deficiency or disease...',
                    alignLabelWithHint: true,
                  ),
                  validator: (v) => (v == null || v.trim().length < 10)
                      ? 'Please add a bit more detail'
                      : null,
                ),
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
                      : const Text('Send Request'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
