import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme/fama_theme.dart';
import '../../core/widgets/fama_toast.dart';
import '../../models/payment_status.dart';
import '../../models/service_request.dart';
import '../../services/service_request_api_service.dart';
import '../auth/auth_provider.dart';

/// Full lifecycle for one service request:
/// routed -> worker accepts (optionally with visit time) / quotes a price ->
/// visit scheduled or rescheduled (farmer notified every time) -> optional
/// mobile-money escrow -> masked FAMA call -> completion.
///
/// Every lifecycle step writes a timeline event and notifies the farmer on
/// their bell icon, so the farmer can follow progress here or on the web.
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
    _refreshDetail();
  }

  Future<void> _refreshDetail() async {
    try {
      final fresh = await _service.fetchDetail(_request.id);
      if (mounted) setState(() => _request = fresh);
    } catch (_) {
      // Keep showing the last known copy if refresh fails offline.
    }
  }

  Future<void> _loadPayment() async {
    if (mounted) setState(() => _loadingPayment = true);
    try {
      final payment = await _service.fetchPaymentStatus(_request.id);
      if (mounted) setState(() => _payment = payment);
    } catch (_) {
      // No payment yet is a normal state, not an error worth surfacing.
    } finally {
      if (mounted) setState(() => _loadingPayment = false);
    }
  }

  Future<void> _refreshAll() async {
    await Future.wait([_refreshDetail(), _loadPayment()]);
  }

  Future<void> _accept() async {
    final picked = await showDialog<({DateTime? date, String? note})>(
      context: context,
      builder: (_) => const _ScheduleDialog(
        title: 'Accept request',
        allowWithoutDate: true,
        confirmLabel: 'Accept & notify farmer',
        intro:
            'The farmer is notified immediately. You can set a visit time now or add it later.',
      ),
    );
    if (picked == null) return;

    setState(() => _acting = true);
    try {
      final updated = await _service.accept(
        requestId: _request.id,
        scheduledAt: picked.date,
        scheduleNote: picked.note,
      );
      if (!mounted) return;
      setState(() => _request = updated);
      showFamaToast(context, 'Request accepted. The farmer has been notified.');
    } catch (e) {
      _showError("Couldn't accept this request. It may already be handled.");
    } finally {
      if (mounted) setState(() => _acting = false);
    }
  }

  Future<void> _scheduleVisit() async {
    final hasSchedule = _request.scheduledAt != null;
    final picked = await showDialog<({DateTime? date, String? note})>(
      context: context,
      builder: (_) => _ScheduleDialog(
        title: hasSchedule ? 'Reschedule visit' : 'Schedule visit',
        initialDate: _request.scheduledAt,
        initialNote: _request.scheduleNote,
        confirmLabel: hasSchedule ? 'Save new time' : 'Save visit time',
        intro: hasSchedule
            ? 'The farmer gets a bell notification showing the old and new visit times.'
            : 'Pick a date and time for the farm visit. The farmer gets a bell notification right away.',
      ),
    );
    if (picked == null || picked.date == null || !mounted) return;

    setState(() => _acting = true);
    try {
      final result = await _service.schedule(
        requestId: _request.id,
        scheduledAt: picked.date!,
        scheduleNote: picked.note,
      );
      if (!mounted) return;
      setState(() => _request = result.request);
      await _refreshDetail();
      if (!mounted) return;
      showFamaToast(context, result.message);
    } catch (e) {
      _showError("Couldn't save the visit time. Please try again.");
    } finally {
      if (mounted) setState(() => _acting = false);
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
      if (!mounted) return;
      setState(() => _request = updated);
      showFamaToast(
          context, 'Quote sent — the farmer has been notified of your price.');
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
      if (!mounted) return;
      setState(() => _request = updated);
      await _loadPayment();
      if (!mounted) return;
      showFamaToast(context, 'Marked complete — payment released.');
    } catch (e) {
      _showError("Couldn't complete this request. Please try again.");
    } finally {
      if (mounted) setState(() => _acting = false);
    }
  }

  Future<void> _markCompletedByWorker() async {
    setState(() => _acting = true);
    try {
      final updated = await _service.respond(
          requestId: _request.id, action: 'complete');
      if (!mounted) return;
      setState(() => _request = updated);
      showFamaToast(
          context, 'Visit marked completed. The farmer has been notified.');
    } catch (e) {
      _showError(
          "Couldn't mark completed. If payment is held, the farmer confirms it.");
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
      showFamaToast(context, result.message);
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

  Future<void> _dismiss() async {
    final message = switch (_request.status) {
      'pending' =>
        'Delete this request from your list? Because you have not accepted it yet, FAMA will also pass it to another specialist so the farmer is not left waiting.',
      'interested' =>
        'Delete this request from your list? This only removes it from your view — the farmer\'s request stays active. Use Decline & reassign if you cannot do the visit.',
      _ =>
        'Delete this request from your list? This only removes it from your view — the farmer\'s record is not deleted.',
    };

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete from my list?'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: FamaColors.error),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _acting = true);
    try {
      final result = await _service.dismiss(requestId: _request.id);
      if (!mounted) return;
      Navigator.of(context).pop(result);
      showFamaToast(context, result);
    } catch (e) {
      _showError("Couldn't delete this request. Please try again.");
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
    final hasWorker = _request.extensionWorkerId > 0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Request details'),
        actions: [
          if (isWorker)
            IconButton(
              onPressed: _acting ? null : _dismiss,
              tooltip: 'Delete from my list',
              icon: const Icon(Icons.delete_outline),
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refreshAll,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _InfoCard(
              request: _request,
              hasWorker: hasWorker,
              isFarmer: isFarmer,
            ),
            const SizedBox(height: 12),
            if (isFarmer &&
                _request.status == 'pending' &&
                _request.extensionWorkerName != null)
              _NoticeBox(
                color: FamaColors.primary,
                icon: Icons.hourglass_top_outlined,
                text:
                    'Waiting for ${_request.extensionWorkerName} to accept. You will get a bell notification as soon as they respond — no need to keep checking.',
              ),
            if (isFarmer &&
                _request.status == 'interested' &&
                _request.agreedAmount == null)
              _NoticeBox(
                color: Colors.blue.shade700,
                icon: Icons.verified_user_outlined,
                text: _request.scheduledAt != null
                    ? 'Your visit is scheduled. You will be notified on the bell icon if ${_request.extensionWorkerName ?? 'your specialist'} changes the time.'
                    : '${_request.extensionWorkerName ?? 'Your specialist'} accepted your request. They will propose a visit time here, and you can also use Call via FAMA.',
              ),
            const SizedBox(height: 4),
            if (_loadingPayment)
              const Center(
                  child: Padding(
                      padding: EdgeInsets.all(16),
                      child: CircularProgressIndicator()))
            else if (_payment != null)
              _PaymentCard(payment: _payment!),
            const SizedBox(height: 12),
            _TimelineCard(events: _request.events),
            const SizedBox(height: 20),
            if (isWorker && _request.status == 'pending') ...[
              FilledButton.icon(
                onPressed: _acting ? null : _accept,
                icon: const Icon(Icons.check_circle_outline, size: 20),
                label: const Text('Accept Request'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _acting ? null : _quote,
                icon: const Icon(Icons.sell_outlined, size: 18),
                label: const Text('Set price & accept'),
              ),
            ],
            if (isWorker &&
                (_request.status == 'pending' ||
                    _request.status == 'interested') &&
                _payment?.status != 'held') ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _acting ? null : _scheduleVisit,
                icon: const Icon(Icons.event_repeat_outlined, size: 18),
                label: Text(_request.scheduledAt != null
                    ? 'Reschedule visit'
                    : 'Schedule visit'),
              ),
            ],
            if (isWorker && _request.status == 'interested') ...[
              const SizedBox(height: 8),
              if (_payment?.status != 'held')
                OutlinedButton.icon(
                  onPressed: _acting ? null : _markCompletedByWorker,
                  icon: const Icon(Icons.task_alt_outlined, size: 18),
                  label: const Text('Mark visit completed'),
                ),
            ],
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
            if (isFarmer &&
                _request.status == 'interested' &&
                _payment == null &&
                _request.agreedAmount != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: FilledButton(
                  onPressed: _acting ? null : _pay,
                  child: Text(
                      'Pay UGX ${_request.agreedAmount!.toStringAsFixed(0)} via Mobile Money'),
                ),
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
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _NoticeBox extends StatelessWidget {
  const _NoticeBox({
    required this.color,
    required this.icon,
    required this.text,
  });

  final Color color;
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text,
                style: TextStyle(fontSize: 12.5, height: 1.4, color: color)),
          ),
        ],
      ),
    );
  }
}

String _statusLabel(ServiceRequestItem request) {
  final hasWorker = request.extensionWorkerId > 0;
  if (request.status == 'pending' && hasWorker) return 'Sent to specialist';
  if (request.status == 'interested' && request.scheduledAt != null) {
    return 'Visit scheduled';
  }
  return switch (request.status) {
    'interested' => 'Accepted',
    'declined' => 'FAMA is reassigning',
    'completed' => 'Done',
    _ => 'Finding specialist',
  };
}

String _formatDateTime(DateTime? dt) {
  if (dt == null) return '';
  final local = dt.toLocal();
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
  ];
  final hour12 = local.hour % 12 == 0 ? 12 : local.hour % 12;
  final minute = local.minute.toString().padLeft(2, '0');
  final ampm = local.hour >= 12 ? 'PM' : 'AM';
  return '${months[local.month - 1]} ${local.day}, ${local.year} · $hour12:$minute $ampm';
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.request,
    required this.hasWorker,
    required this.isFarmer,
  });

  final ServiceRequestItem request;
  final bool hasWorker;
  final bool isFarmer;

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
          Row(
            children: [
              Expanded(
                child: Text(
                  _statusLabel(request),
                  style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                      color: FamaColors.primary),
                ),
              ),
              if (request.createdAt != null)
                Text(_formatDateTime(request.createdAt).split(' · ').first,
                    style: const TextStyle(fontSize: 12, color: Colors.grey)),
            ],
          ),
          const SizedBox(height: 10),
          Text(request.description, style: const TextStyle(fontSize: 15)),
          if (hasWorker &&
              (isFarmer || request.farmerName != null)) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(Icons.person_outline, size: 17, color: Colors.grey),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    isFarmer
                        ? 'Specialist: ${request.extensionWorkerName ?? 'Assigned specialist'}'
                        : 'Farmer: ${request.farmerName ?? 'Farmer'}',
                    style: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ],
          if (request.agreedAmount != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text('Quoted: UGX ${request.agreedAmount!.toStringAsFixed(0)}',
                  style: const TextStyle(fontSize: 13)),
            ),
          if (request.scheduledAt != null &&
              request.status != 'completed') ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.blue.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.schedule,
                          size: 18, color: Colors.blue.shade800),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Visit time: ${_formatDateTime(request.scheduledAt)}',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: Colors.blue.shade900,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (request.scheduleNote != null &&
                      request.scheduleNote!.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(request.scheduleNote!,
                        style: TextStyle(
                            fontSize: 12, color: Colors.blue.shade900)),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _TimelineCard extends StatelessWidget {
  const _TimelineCard({required this.events});

  final List<ServiceRequestEventItem> events;

  @override
  Widget build(BuildContext context) {
    final orderedEvents = events.reversed.toList();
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
          Row(
            children: [
              const Icon(Icons.timeline_outlined,
                  size: 20, color: FamaColors.primary),
              const SizedBox(width: 8),
              Text('Updates (${events.length})',
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 14)),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            events.isEmpty
                ? 'Every step — assignment, acceptance, visit time and completion — will appear here.'
                : 'Newest updates first. You also get a bell notification for every change.',
            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
          ),
          if (events.isNotEmpty) ...[
            const SizedBox(height: 12),
            ...List.generate(events.length, (index) {
              final event = orderedEvents[index];
              final isLast = index == orderedEvents.length - 1;
              return IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Column(
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: index == 0
                                ? FamaColors.primary
                                : FamaColors.primary.withValues(alpha: 0.35),
                            shape: BoxShape.circle,
                          ),
                        ),
                        if (!isLast)
                          Expanded(
                            child: Container(
                              width: 2,
                              color:
                                  FamaColors.primary.withValues(alpha: 0.15),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(bottom: isLast ? 0 : 14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(event.message,
                                style: const TextStyle(
                                    fontSize: 12.5, height: 1.35)),
                            const SizedBox(height: 3),
                            Text(_formatDateTime(event.createdAt),
                                style: const TextStyle(
                                    fontSize: 11, color: Colors.grey)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}

class _ScheduleDialog extends StatefulWidget {
  const _ScheduleDialog({
    required this.title,
    required this.confirmLabel,
    required this.intro,
    this.initialDate,
    this.initialNote,
    this.allowWithoutDate = false,
  });

  final String title;
  final String confirmLabel;
  final String intro;
  final DateTime? initialDate;
  final String? initialNote;
  final bool allowWithoutDate;

  @override
  State<_ScheduleDialog> createState() => _ScheduleDialogState();
}

class _ScheduleDialogState extends State<_ScheduleDialog> {
  late final TextEditingController _noteController;
  DateTime? _selected;

  @override
  void initState() {
    super.initState();
    _noteController = TextEditingController(text: widget.initialNote ?? '');
    _selected = widget.initialDate;
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickDateTime() async {
    final now = DateTime.now();
    final base = _selected ?? now.add(const Duration(hours: 2));
    final date = await showDatePicker(
      context: context,
      initialDate: base.isBefore(now) ? now : base,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 365)),
    );
    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(base),
    );
    if (time == null) return;

    setState(() {
      _selected =
          DateTime(date.year, date.month, date.day, time.hour, time.minute);
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(widget.intro, style: const TextStyle(fontSize: 13)),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: _pickDateTime,
              icon: const Icon(Icons.calendar_month_outlined, size: 20),
              label: Text(_selected == null
                  ? 'Choose date & time'
                  : _formatDateTime(_selected)),
            ),
            if (_selected != null) ...[
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton(
                    onPressed: () => setState(() => _selected = null),
                    child: const Text('Clear time'),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 8),
            TextField(
              controller: _noteController,
              maxLines: 2,
              maxLength: 500,
              decoration: const InputDecoration(
                labelText: 'Note for farmer (optional)',
                hintText: 'e.g. Come with a sample of the affected leaves',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: (!widget.allowWithoutDate && _selected == null)
              ? null
              : () {
                  final note = _noteController.text.trim();
                  Navigator.of(context).pop((
                    date: _selected,
                    note: note.isEmpty ? null : note,
                  ));
                },
          child: Text(widget.confirmLabel),
        ),
      ],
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
