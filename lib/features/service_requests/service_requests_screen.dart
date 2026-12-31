import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme/fama_theme.dart';
import '../../core/widgets/fama_toast.dart';
import '../../models/service_request.dart';
import '../../services/service_request_api_service.dart';
import '../assistant/assistant_chat_screen.dart';
import '../auth/auth_provider.dart';
import '../shared/notification_bell.dart';
import 'service_request_detail_screen.dart';

/// Mirrors the website's farmer "My Requests" page:
/// page subtitle, status-first cards, assigned specialist, agreed fee,
/// escrow notice and the "Ask FAMA AI" CTA. Extension workers keep the
/// additional "Incoming" tab because they still need to quote and complete
/// requests assigned to them; with [assignedOnly] the screen becomes the
/// dedicated worker "Assigned Requests" page.
class ServiceRequestsScreen extends StatelessWidget {
  const ServiceRequestsScreen({
    super.key,
    this.titleKey = 'My Requests',
    this.assignedOnly = false,
  });

  final String titleKey;
  final bool assignedOnly;

  @override
  Widget build(BuildContext context) {
    final isExtensionWorker =
        context.watch<AuthProvider>().user?.isExtensionWorker ?? false;

    if (assignedOnly) {
      return Scaffold(
        appBar: AppBar(
          title: Text(titleKey),
          actions: const [NotificationBellAction()],
        ),
        body: const _IncomingRequestsTab(showIntro: true),
      );
    }

    if (!isExtensionWorker) {
      return Scaffold(
        appBar: AppBar(
          title: Text(titleKey),
          actions: const [NotificationBellAction()],
        ),
        body: const _MyRequestsTab(),
      );
    }

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(titleKey),
          actions: const [NotificationBellAction()],
          bottom: const TabBar(tabs: [
            Tab(text: 'My Requests'),
            Tab(text: 'Incoming'),
          ]),
        ),
        body: const TabBarView(children: [
          _MyRequestsTab(),
          _IncomingRequestsTab(),
        ]),
      ),
    );
  }
}

class _StatusStyle {
  const _StatusStyle(this.label, this.color);

  final String label;
  final Color color;
}

_StatusStyle _statusStyle(String status,
    {bool hasWorker = false, bool hasSchedule = false}) {
  if (status == 'pending' && hasWorker) {
    return const _StatusStyle('Sent to Specialist', FamaColors.primary);
  }
  if (status == 'interested' && hasSchedule) {
    return _StatusStyle('Visit Scheduled', Colors.blue.shade700);
  }
  return switch (status) {
    'interested' => _StatusStyle('Accepted', Colors.blue.shade700),
    'declined' => _StatusStyle('Reassigning', Colors.orange.shade800),
    'completed' => _StatusStyle('Done', Colors.green.shade700),
    _ => _StatusStyle('Finding Specialist', Colors.amber.shade800),
  };
}

String _formatDateTime(DateTime? date) {
  if (date == null) return '';
  final local = date.toLocal();
  final hour12 = local.hour % 12 == 0 ? 12 : local.hour % 12;
  final minute = local.minute.toString().padLeft(2, '0');
  final ampm = local.hour >= 12 ? 'PM' : 'AM';
  return '${_formatDate(local)} · $hour12:$minute $ampm';
}

String _initials(String? name) {
  final parts = (name ?? 'S').trim().split(RegExp(r'\s+'));
  if (parts.length == 1) {
    return parts.first
        .substring(0, parts.first.length > 1 ? 2 : 1)
        .toUpperCase();
  }
  return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
}

String _formatDate(DateTime? date) {
  if (date == null) return '';
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec'
  ];
  return '${months[date.month - 1]} ${date.day}, ${date.year}';
}

String _money(double amount) {
  final rounded = amount.round();
  final digits = rounded.toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
    buffer.write(digits[i]);
  }
  return buffer.toString();
}

Future<void> _openAssistant(BuildContext context) {
  return Navigator.of(context).push(
    MaterialPageRoute(builder: (_) => const AssistantChatScreen()),
  );
}

class _PageIntro extends StatelessWidget {
  const _PageIntro();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(
        'Track the status of your service requests and specialist assignments.',
        style: TextStyle(fontSize: 13, color: Colors.grey),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({
    required this.status,
    this.hasWorker = false,
    this.hasSchedule = false,
  });

  final String status;
  final bool hasWorker;
  final bool hasSchedule;

  @override
  Widget build(BuildContext context) {
    final style =
        _statusStyle(status, hasWorker: hasWorker, hasSchedule: hasSchedule);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: style.color.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: style.color.withValues(alpha: 0.22)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
              width: 6,
              height: 6,
              decoration:
                  BoxDecoration(color: style.color, shape: BoxShape.circle)),
          const SizedBox(width: 6),
          Text(style.label,
              style: TextStyle(
                  color: style.color,
                  fontSize: 11,
                  fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

class _AiBanner extends StatelessWidget {
  const _AiBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 20, 16, 24),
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
                Text('Need more help?',
                    style:
                        TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                SizedBox(height: 2),
                Text(
                  'Ask FAMA AI to match you with a verified local specialist.',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: () => _openAssistant(context),
            child: const Text('Ask AI'),
          ),
        ],
      ),
    );
  }
}

class _EmptyRequests extends StatelessWidget {
  const _EmptyRequests();

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [
        const _PageIntro(),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 56, horizontal: 24),
            decoration: BoxDecoration(
              color: FamaColors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                  color: FamaColors.outlineVariant.withValues(alpha: 0.3)),
            ),
            child: Column(
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                      color: FamaColors.primary.withValues(alpha: 0.1),
                      shape: BoxShape.circle),
                  child: const Icon(Icons.assignment_late_outlined,
                      color: FamaColors.primary, size: 30),
                ),
                const SizedBox(height: 16),
                const Text('No requests yet',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                const Text(
                  "Use FAMA AI to describe your farm problem and we'll help you find the right specialist.",
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: Colors.grey),
                ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: () => _openAssistant(context),
                  icon: const Icon(Icons.psychology_alt, size: 18),
                  label: const Text('Ask FAMA AI'),
                ),
              ],
            ),
          ),
        ),
        const _AiBanner(),
      ],
    );
  }
}

class _MyRequestsTab extends StatefulWidget {
  const _MyRequestsTab();

  @override
  State<_MyRequestsTab> createState() => _MyRequestsTabState();
}

class _MyRequestsTabState extends State<_MyRequestsTab> {
  final _service = ServiceRequestApiService();
  late Future<List<ServiceRequestItem>> _future;

  @override
  void initState() {
    super.initState();
    _future = _service.fetchMine();
  }

  Future<void> _call(String number) async {
    final uri = Uri(scheme: 'tel', path: number);
    if (await canLaunchUrl(uri)) await launchUrl(uri);
  }

  Future<void> _confirmDelete(
      BuildContext context, ServiceRequestItem request) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete request?'),
        content: const Text(
            'This request will be removed from My Requests. This cannot be undone.'),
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
    if (confirmed != true || !context.mounted) return;

    try {
      await _service.delete(request.id);
      if (!context.mounted) return;
      setState(() => _future = _service.fetchMine());
      showFamaToast(context, 'Your request has been deleted.');
    } catch (e) {
      if (!context.mounted) return;
      showFamaToast(context, 'Could not delete request: $e', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () async => setState(() => _future = _service.fetchMine()),
      child: FutureBuilder<List<ServiceRequestItem>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
                child: Text('Could not load your requests: ${snapshot.error}'));
          }
          final requests = snapshot.data ?? [];
          if (requests.isEmpty) return const _EmptyRequests();

          return ListView.builder(
            padding: const EdgeInsets.only(top: 8),
            itemCount: requests.length + 2,
            itemBuilder: (context, index) {
              if (index == 0) return const _PageIntro();
              if (index == requests.length + 1) return const _AiBanner();
              final r = requests[index - 1];
              return _RequestCard(
                request: r,
                title: r.extensionWorkerName ?? 'Awaiting assignment',
                onTap: () async {
                  await Navigator.of(context).push(
                    MaterialPageRoute(
                        builder: (_) => ServiceRequestDetailScreen(request: r)),
                  );
                  setState(() => _future = _service.fetchMine());
                },
                onCall:
                    r.proxyNumber != null ? () => _call(r.proxyNumber!) : null,
                onDelete: () => _confirmDelete(context, r),
              );
            },
          );
        },
      ),
    );
  }
}

class _IncomingRequestsTab extends StatefulWidget {
  const _IncomingRequestsTab({this.showIntro = false});

  final bool showIntro;

  @override
  State<_IncomingRequestsTab> createState() => _IncomingRequestsTabState();
}

class _IncomingRequestsTabState extends State<_IncomingRequestsTab> {
  final _service = ServiceRequestApiService();
  late Future<List<ServiceRequestItem>> _future;
  String _filter = 'all';

  @override
  void initState() {
    super.initState();
    _future = _service.fetchIncoming();
  }

  Future<void> _confirmDelete(
      BuildContext context, ServiceRequestItem request) async {
    final message = switch (request.status) {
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
    if (confirmed != true || !context.mounted) return;

    try {
      final result = await _service.dismiss(requestId: request.id);
      if (!context.mounted) return;
      setState(() => _future = _service.fetchIncoming());
      showFamaToast(context, result);
    } catch (e) {
      if (!context.mounted) return;
      showFamaToast(context, 'Could not delete request: $e', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () async => setState(() => _future = _service.fetchIncoming()),
      child: FutureBuilder<List<ServiceRequestItem>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
                child: Text(
                    'Could not load incoming requests: ${snapshot.error}'));
          }
          final allRequests = snapshot.data ?? [];
          final activeCount =
              allRequests.where((r) => r.status != 'completed').length;
          final completedCount =
              allRequests.where((r) => r.status == 'completed').length;
          final requests = allRequests.where((r) {
            if (_filter == 'active') return r.status != 'completed';
            if (_filter == 'completed') return r.status == 'completed';
            return true;
          }).toList();

          final header = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (widget.showIntro) const _PageIntro(),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: Wrap(
                  spacing: 8,
                  children: [
                    FilterChip(
                      label: Text('All Visits (${allRequests.length})'),
                      selected: _filter == 'all',
                      onSelected: (_) => setState(() => _filter = 'all'),
                    ),
                    FilterChip(
                      label: Text('Active ($activeCount)'),
                      selected: _filter == 'active',
                      onSelected: (_) => setState(() => _filter = 'active'),
                    ),
                    FilterChip(
                      label: Text('Completed ($completedCount)'),
                      selected: _filter == 'completed',
                      onSelected: (_) => setState(() => _filter = 'completed'),
                    ),
                  ],
                ),
              ),
            ],
          );

          if (requests.isEmpty) {
            return ListView(
              children: [
                header,
                Padding(
                  padding: const EdgeInsets.all(32),
                  child: Center(
                    child: Text(
                      allRequests.isEmpty
                          ? 'No farm visits assigned yet. When farmers request your catalog services, they appear here.'
                          : 'No visits in this filter.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 13, color: Colors.grey),
                    ),
                  ),
                ),
              ],
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.only(top: 4),
            itemCount: requests.length + 1,
            itemBuilder: (context, index) {
              if (index == 0) return header;
              final r = requests[index - 1];
              return _RequestCard(
                request: r,
                title: r.farmerName ?? 'Farmer',
                showFarmerHint: r.status == 'pending',
                onTap: () async {
                  await Navigator.of(context).push(
                    MaterialPageRoute(
                        builder: (_) => ServiceRequestDetailScreen(request: r)),
                  );
                  setState(() => _future = _service.fetchIncoming());
                },
                onDelete: () => _confirmDelete(context, r),
              );
            },
          );
        },
      ),
    );
  }
}

class _RequestCard extends StatelessWidget {
  const _RequestCard({
    required this.request,
    required this.title,
    required this.onTap,
    this.onCall,
    this.onDelete,
    this.showFarmerHint = false,
  });

  final ServiceRequestItem request;
  final String title;
  final VoidCallback onTap;
  final VoidCallback? onCall;
  final VoidCallback? onDelete;
  final bool showFarmerHint;

  @override
  Widget build(BuildContext context) {
    final hasWorker = request.extensionWorkerId > 0;
    final showFooter =
        hasWorker || request.agreedAmount != null || onCall != null;
    final showEscrow =
        request.agreedAmount != null && request.status != 'completed';

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: FamaColors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
              color: FamaColors.outlineVariant.withValues(alpha: 0.3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _StatusBadge(
                  status: request.status,
                  hasWorker: hasWorker,
                  hasSchedule: request.scheduledAt != null,
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_formatDate(request.createdAt),
                        style: const TextStyle(fontSize: 12, color: Colors.grey)),
                    if (onDelete != null) ...[
                      const SizedBox(width: 4),
                      IconButton(
                        onPressed: onDelete,
                        tooltip: 'Delete request',
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.delete_outline,
                            size: 20, color: Colors.grey),
                        color: FamaColors.error,
                      ),
                    ],
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(request.description,
                style: const TextStyle(fontSize: 14, height: 1.45)),
            if (request.status == 'declined') ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.orange.shade50,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.orange.shade200),
                ),
                child: Text(
                  'A specialist couldn\'t take this visit. FAMA is finding you '
                  'another one — no action needed.',
                  style: TextStyle(fontSize: 12, color: Colors.orange.shade900),
                ),
              ),
            ] else if (request.status == 'pending' && hasWorker) ...[
              const SizedBox(height: 10),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: FamaColors.primary.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                      color: FamaColors.primary.withValues(alpha: 0.2)),
                ),
                child: Text(
                  'Waiting for ${request.extensionWorkerName ?? 'the specialist'} to accept. '
                  'You will get a bell notification as soon as they respond.',
                  style: const TextStyle(fontSize: 12, color: FamaColors.primary),
                ),
              ),
            ],
            if (request.scheduledAt != null &&
                request.status != 'completed') ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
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
                            size: 16, color: Colors.blue.shade800),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Visit: ${_formatDateTime(request.scheduledAt)}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Colors.blue.shade900,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (request.scheduleNote != null &&
                        request.scheduleNote!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        request.scheduleNote!,
                        style: TextStyle(
                            fontSize: 11, color: Colors.blue.shade800),
                      ),
                    ],
                  ],
                ),
              ),
            ],
            if (request.events.isNotEmpty) ...[
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.timeline_outlined,
                      size: 15, color: FamaColors.primary.withValues(alpha: 0.8)),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      request.events.last.message,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: FamaColors.onBackground.withValues(alpha: 0.7),
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            if (showFooter) ...[
              const SizedBox(height: 12),
              const Divider(height: 1),
              const SizedBox(height: 12),
              Row(
                children: [
                  if (hasWorker) ...[
                    Container(
                      width: 30,
                      height: 30,
                      decoration: const BoxDecoration(
                          color: FamaColors.primary, shape: BoxShape.circle),
                      child: Center(
                        child: Text(_initials(request.extensionWorkerName),
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w700)),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 12, fontWeight: FontWeight.w700)),
                          const Text('Assigned specialist',
                              style:
                                  TextStyle(fontSize: 10, color: Colors.grey)),
                        ],
                      ),
                    ),
                  ] else if (showFarmerHint) ...[
                    Expanded(
                      child: Text(title,
                          style: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w700)),
                    ),
                  ],
                  if (request.agreedAmount != null) ...[
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text('UGX ${_money(request.agreedAmount!)}',
                            style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: FamaColors.primary)),
                        const Text('Agreed fee',
                            style: TextStyle(fontSize: 10, color: Colors.grey)),
                      ],
                    ),
                  ],
                  if (onCall != null) ...[
                    const SizedBox(width: 8),
                    InkWell(
                      onTap: onCall,
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 7),
                        decoration: BoxDecoration(
                            color: FamaColors.primary,
                            borderRadius: BorderRadius.circular(8)),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.call, size: 13, color: Colors.white),
                            SizedBox(width: 4),
                            Text('Call via FAMA',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
            if (showEscrow) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Icon(Icons.verified_user,
                      size: 13, color: Colors.green.shade700),
                  const SizedBox(width: 6),
                  Text('Payment protected by FAMA Escrow',
                      style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: Colors.green.shade700)),
                ],
              ),
            ],
            if (showFarmerHint) ...[
              const SizedBox(height: 8),
              const Text('Tap to set your price',
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: FamaColors.primary)),
            ],
          ],
        ),
      ),
    );
  }
}
