import 'package:flutter/material.dart';
import '../../core/theme/fama_theme.dart';
import '../../services/service_request_api_service.dart';
import 'service_requests_screen.dart';

/// Plain-words service request form. When opened from a specialist card or
/// profile, [targetWorkerId] routes the request directly to that worker and
/// the copy makes that clear; otherwise FAMA dispatches the best available
/// specialist. In both cases the farmer gets bell notifications and a live
/// tracking timeline under My Requests.
class ServiceRequestFormScreen extends StatefulWidget {
  const ServiceRequestFormScreen({
    super.key,
    this.targetWorkerId,
    this.targetWorkerName,
    this.targetWorkerService,
  });

  final int? targetWorkerId;
  final String? targetWorkerName;
  final String? targetWorkerService;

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

  bool get _isTargeted => widget.targetWorkerId != null;

  String get _targetLabel => widget.targetWorkerName ?? 'Selected specialist';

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
      await _service.create(
        description: _descriptionController.text.trim(),
        extensionWorkerId: widget.targetWorkerId,
      );
      setState(() => _submitted = true);
    } catch (e) {
      setState(() => _errorMessage = _isTargeted
          ? "Couldn't send your request to $_targetLabel. They may no longer be available — please try again."
          : 'Could not send your request. Please try again.');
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
                Text(
                    _isTargeted
                        ? 'Sent to $_targetLabel'
                        : 'Request sent to FAMA',
                    style: Theme.of(context).textTheme.headlineMedium,
                    textAlign: TextAlign.center),
                const SizedBox(height: 8),
                Text(
                  _isTargeted
                      ? '$_targetLabel now has your request. You will get a bell notification when they accept or set a visit time, and every update is saved under My Requests.'
                      : "FAMA is matching your request to a verified specialist. You'll get a bell notification as soon as someone is assigned, and every update is saved under My Requests.",
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                        builder: (_) =>
                            const ServiceRequestsScreen(titleKey: 'My Requests')),
                  ),
                  child: const Text('Track in My Requests'),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => Navigator.of(context)
                      .popUntil((route) => route.isFirst),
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
                  _isTargeted
                      ? 'Be specific -- crop or animal, symptoms, timing -- so $_targetLabel knows what to prepare for.'
                      : 'Be specific -- crop type, symptoms, timing. FAMA will assign a qualified specialist to reach out to you.',
                  style: TextStyle(
                      color: FamaColors.onBackground.withValues(alpha: 0.6)),
                ),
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
                      Icon(
                          _isTargeted
                              ? Icons.assignment_ind_outlined
                              : Icons.person_search_outlined,
                          size: 18,
                          color: FamaColors.primary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _isTargeted
                            ? Text.rich(
                                TextSpan(
                                  text: 'Your request will be sent to ',
                                  children: [
                                    TextSpan(
                                      text:
                                          '$_targetLabel${widget.targetWorkerService != null && widget.targetWorkerService!.isNotEmpty ? ' (${widget.targetWorkerService})' : ''}',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w700),
                                    ),
                                    const TextSpan(
                                        text:
                                            '. You will be notified here as soon as they accept or propose a visit time — no direct contact is shared.'),
                                  ],
                                ),
                                style: const TextStyle(fontSize: 12),
                              )
                            : const Text(
                                'FAMA will route your request to a qualified specialist and notify you once they accept or schedule a visit — no direct contact is shared.',
                                style: TextStyle(fontSize: 12),
                              ),
                      ),
                    ],
                  ),
                ),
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
                      : Text(_isTargeted
                          ? 'Send to $_targetLabel'
                          : 'Send Request'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
