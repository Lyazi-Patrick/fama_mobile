import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme/fama_theme.dart';
import '../../core/widgets/fama_toast.dart';
import '../../models/payment_status.dart';
import '../../models/service_request.dart';
import '../../services/service_request_api_service.dart';
import '../auth/auth_provider.dart';

/// Full lifecycle for one service request: worker sets a price (quote) ->
/// farmer pays into escrow -> either party can call the other through the
/// masked FAMA number -> farmer confirms completion, which releases the
/// held payment to the worker.
///
/// Deliberate design choice, worth flagging to stakeholders: completion
/// is farmer-confirmed, not worker-self-declared, since the farmer is the
/// one whose money is being released.
class ServiceRequestDetailScreen extends StatefulWidget {
  const ServiceRequestDetailScreen({super.key, required this.request});

  final ServiceRequestItem request;

  @override
  State<ServiceRequestDetailScreen> createState() =>
      _ServiceRequestDetailScreenState();
}

class _ServiceRequestDetailScreenState
    extends State<ServiceRequestDetailScreen> {
  final _service = ServiceRequestApiService();
  late ServiceRequestItem _request;
  PaymentStatus? _payment;
  bool _loadingPayment = true;
  bool _acting = false;

  @override
  void initState() {
    super.initState();
    _request = widget.request;
    _loadPayment();
  }

  Future<void> _loadPayment() async {
    setState(() => _loadingPayment = true);
    try {
      final payment = await _service.fetchPaymentStatus(_request.id);
      if (mounted) setState(() => _payment = payment);
    } catch (_) {
      // No payment yet is a normal state, not an error worth surfacing.
    } finally {
      if (mounted) setState(() => _loadingPayment = false);
    }
  }

  Future<void> _quote() async {
    final amount = await showDialog<double>(
      context: context,
      builder: (_) => const _QuoteDialog(),
    );
    if (amount == null) return;

    setState(() => _acting = true);
    try {
      final updated =
          await _service.quote(requestId: _request.id, amount: amount);
      setState(() => _request = updated);
    } catch (e) {
      _showError("Couldn't save your quote. Please try again.");
    } finally {
      if (mounted) setState(() => _acting = false);
    }
  }

  Future<void> _pay() async {
    setState(() => _acting = true);
    try {
      final payment = await _service.pay(_request.id);
      setState(() => _payment = payment);
      _showInfo('Payment request sent -- check your phone to authorize it.');
    } catch (e) {
      final message = e.toString().contains('phone number')
          ? 'Add a phone number in Settings before paying.'
          : "Couldn't start payment. Please try again.";
      _showError(message);
    } finally {
      if (mounted) setState(() => _acting = false);
    }
  }

  Future<void> _refreshPayment() => _loadPayment();

  Future<void> _complete() async {
    setState(() => _acting = true);
    try {
      final updated = await _service.complete(_request.id);
      setState(() => _request = updated);
      await _loadPayment();
      _showInfo('Marked complete -- payment has been released.');
    } catch (e) {
      _showError("Couldn't complete this request. Please try again.");
    } finally {
      if (mounted) setState(() => _acting = false);
    }
  }

  Future<void> _decline() async {
    final reason = await showDialog<String>(
      context: context,
      builder: (_) => const _DeclineDialog(),
    );
    if (reason == null || !mounted) return;

    setState(() => _acting = true);
    try {
      final result = await _service.decline(
        requestId: _request.id,
        reason: reason,
      );
      if (!mounted) return;
      // Once reassigned this request no longer belongs to this worker.
      Navigator.of(context).pop();
      if (context.mounted) showFamaToast(context, result.message);
    } catch (e) {
      if (!mounted) return;
      showFamaToast(
        context,
        "Couldn't decline this request. Please try again.",
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _acting = false);
    }
  }

  Future<void> _call() async {
    try {
      final callInfo = await _service.fetchCallInfo(_request.id);
      if (!callInfo.active || callInfo.virtualNumber == null) {
        _showError('This connection is no longer active.');
        return;
      }
      final uri = Uri(scheme: 'tel', path: callInfo.virtualNumber);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      }
    } catch (e) {
      _showError("Couldn't get calling info. Please try again.");
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: FamaColors.error));
  }

  void _showInfo(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final isFarmer = user?.id == _request.farmerId;
    final isWorker = user?.id == _request.extensionWorkerId;

    return Scaffold(
      appBar: AppBar(title: const Text('Request details')),
      body: RefreshIndicator(
        onRefresh: _refreshPayment,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _InfoCard(request: _request),
            const SizedBox(height: 16),
            if (_loadingPayment)
              const Center(
                  child: Padding(
                      padding: EdgeInsets.all(16),
                      child: CircularProgressIndicator()))
            else if (_payment != null)
              _PaymentCard(payment: _payment!),
            const SizedBox(height: 20),
            if (isWorker && _request.status == 'pending')
              FilledButton(
                onPressed: _acting ? null : _quote,
                child: const Text('Set your price'),
              ),
            if (isWorker &&
                (_request.status == 'pending' ||
                    _request.status == 'interested') &&
                _payment?.status != 'held') ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _acting ? null : _decline,
                icon: const Icon(Icons.cancel_outlined, color: FamaColors.error),
                label: const Text('Decline & reassign',
                    style: TextStyle(color: FamaColors.error)),
              ),
            ],
            if (isFarmer && _request.status == 'interested' && _payment == null)
              FilledButton(
                onPressed: _acting ? null : _pay,
                child: Text(
                    'Pay UGX ${_request.agreedAmount?.toStringAsFixed(0) ?? '-'} via Mobile Money'),
              ),
            if (_payment?.status == 'pending')
              OutlinedButton.icon(
                onPressed: _refreshPayment,
                icon: const Icon(Icons.refresh),
                label: const Text('Check payment status'),
              ),
            if ((isFarmer || isWorker) && _request.status != 'completed') ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _call,
                icon: const Icon(Icons.call_outlined),
                label: const Text('Call via FAMA'),
              ),
            ],
            if (isFarmer &&
                _payment?.status == 'held' &&
                _request.status != 'completed') ...[
              const SizedBox(height: 8),
              FilledButton.icon(
                onPressed: _acting ? null : _complete,
                icon: const Icon(Icons.check_circle_outline),
                label: const Text('Confirm completed & release payment'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.request});
  final ServiceRequestItem request;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: FamaColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
        border:
            Border.all(color: FamaColors.outlineVariant.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(request.description, style: const TextStyle(fontSize: 15)),
          const SizedBox(height: 12),
          Text(
              'Status: ${request.status == 'declined' ? 'FAMA is reassigning' : request.status}',
              style: const TextStyle(fontWeight: FontWeight.w600)),
          if (request.agreedAmount != null)
            Text('Quoted: UGX ${request.agreedAmount!.toStringAsFixed(0)}'),
        ],
      ),
    );
  }
}

class _PaymentCard extends StatelessWidget {
  const _PaymentCard({required this.payment});
  final PaymentStatus payment;

  String get _label {
    switch (payment.status) {
      case 'pending':
        return 'Payment pending -- check your phone to authorize';
      case 'held':
        return 'Payment held in escrow';
      case 'released':
        return 'Payment released to the worker';
      case 'refunded':
        return 'Payment refunded';
      default:
        return 'Payment failed';
    }
  }

  Color get _color {
    switch (payment.status) {
      case 'held':
      case 'released':
        return FamaColors.primary;
      case 'failed':
        return FamaColors.error;
      default:
        return FamaColors.secondary;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(Icons.payments_outlined, color: _color),
          const SizedBox(width: 10),
          Expanded(
              child: Text(_label,
                  style:
                      TextStyle(color: _color, fontWeight: FontWeight.w600))),
        ],
      ),
    );
  }
}

class _DeclineDialog extends StatefulWidget {
  const _DeclineDialog();

  @override
  State<_DeclineDialog> createState() => _DeclineDialogState();
}

class _DeclineDialogState extends State<_DeclineDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Decline this request?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Tell FAMA why you cannot take this visit. We will immediately '
            'assign it to another qualified specialist.',
            style: TextStyle(fontSize: 13),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _controller,
            maxLines: 3,
            maxLength: 500,
            decoration: const InputDecoration(
              labelText: 'Reason',
              hintText: 'e.g. Outside my service area',
              border: OutlineInputBorder(),
            ),
            autofocus: true,
          ),
        ],
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel')),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: FamaColors.error),
          onPressed: () {
            final reason = _controller.text.trim();
            if (reason.length >= 5) Navigator.of(context).pop(reason);
          },
          child: const Text('Decline & reassign'),
        ),
      ],
    );
  }
}

class _QuoteDialog extends StatefulWidget {
  const _QuoteDialog();

  @override
  State<_QuoteDialog> createState() => _QuoteDialogState();
}

class _QuoteDialogState extends State<_QuoteDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Set your price'),
      content: TextField(
        controller: _controller,
        keyboardType: TextInputType.number,
        decoration: const InputDecoration(
            labelText: 'Amount (UGX)', prefixText: 'UGX '),
        autofocus: true,
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel')),
        FilledButton(
          onPressed: () {
            final amount = double.tryParse(_controller.text.trim());
            if (amount != null && amount > 0) Navigator.of(context).pop(amount);
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}
