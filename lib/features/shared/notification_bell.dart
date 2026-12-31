import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/fama_theme.dart';
import '../../models/notification.dart';
import '../../services/notification_api_service.dart';
import '../../services/service_request_api_service.dart';
import '../auth/auth_provider.dart';
import '../service_requests/service_request_detail_screen.dart';
import '../service_requests/service_requests_screen.dart';

/// Shared top-right bell icon, matching every Stitch screen's header.
/// Shows a small unread-count badge and refreshes it after the
/// notifications screen is closed (in case something got marked read).
class NotificationBellAction extends StatefulWidget {
  const NotificationBellAction({super.key});

  @override
  State<NotificationBellAction> createState() => _NotificationBellActionState();
}

class _NotificationBellActionState extends State<NotificationBellAction> {
  final _service = NotificationApiService();
  late Future<int> _unreadFuture;

  @override
  void initState() {
    super.initState();
    _unreadFuture = _service.fetchUnreadCount();
  }

  Future<void> _openNotifications() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const NotificationsScreen()),
    );
    if (mounted) setState(() => _unreadFuture = _service.fetchUnreadCount());
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<int>(
      future: _unreadFuture,
      builder: (context, snapshot) {
        final count = snapshot.data ?? 0;
        return Stack(
          alignment: Alignment.center,
          children: [
            IconButton(
              icon: const Icon(Icons.notifications_none_outlined),
              tooltip: 'Notifications',
              onPressed: _openNotifications,
            ),
            if (count > 0)
              Positioned(
                top: 8,
                right: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                  constraints: const BoxConstraints(minWidth: 16),
                  decoration: const BoxDecoration(
                    color: FamaColors.secondaryContainer,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    count > 9 ? '9+' : '$count',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: FamaColors.onSecondaryContainer),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final _service = NotificationApiService();
  late Future<List<NotificationItem>> _future;

  @override
  void initState() {
    super.initState();
    _future = _service.fetchNotifications();
  }

  void _reload() => setState(() => _future = _service.fetchNotifications());

  Future<void> _markAllRead() async {
    await _service.markAllRead();
    _reload();
  }

  Future<void> _openNotification(NotificationItem item) async {
    if (!item.isRead) {
      try {
        await _service.markRead(item.id);
      } catch (_) {
        // Still navigate even if marking read fails offline.
      }
      _reload();
    }
    if (!mounted) return;

    final navigator = Navigator.of(context);
    if (item.serviceRequestId != null) {
      try {
        final fresh = await ServiceRequestApiService()
            .fetchDetail(item.serviceRequestId!);
        if (!mounted) return;
        await navigator.push(
          MaterialPageRoute(
              builder: (_) => ServiceRequestDetailScreen(request: fresh)),
        );
        if (mounted) _reload();
        return;
      } catch (_) {
        // Request deleted or no longer visible — fall through to the list.
      }
    }

    if (!mounted) return;
    if (item.type.startsWith('ServiceRequest')) {
      final isWorker =
          context.read<AuthProvider>().user?.isExtensionWorker ?? false;
      await navigator.push(
        MaterialPageRoute(
          builder: (_) => isWorker
              ? const ServiceRequestsScreen(
                  titleKey: 'Assigned Requests', assignedOnly: true)
              : const ServiceRequestsScreen(titleKey: 'My Requests'),
        ),
      );
      if (mounted) _reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          TextButton(
            onPressed: _markAllRead,
            child: const Text('Mark all read'),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async => _reload(),
        child: FutureBuilder<List<NotificationItem>>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return Center(child: Text('Could not load notifications: ${snapshot.error}'));
            }
            final notifications = snapshot.data ?? [];
            if (notifications.isEmpty) {
              return ListView(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      children: [
                        const Icon(Icons.notifications_none_outlined, size: 56, color: FamaColors.outline),
                        const SizedBox(height: 16),
                        Text('No notifications yet', style: Theme.of(context).textTheme.headlineMedium),
                        const SizedBox(height: 8),
                        Text(
                          "You'll see updates about your requests, listings, and applications here.",
                          textAlign: TextAlign.center,
                          style: TextStyle(color: FamaColors.onBackground.withValues(alpha: 0.6)),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            }
            return ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: notifications.length,
              itemBuilder: (context, index) {
                final item = notifications[index];
                return _NotificationTile(item: item, onTap: () => _openNotification(item));
              },
            );
          },
        ),
      ),
    );
  }
}

({IconData icon, Color color}) _iconFor(String type) {
  if (type.startsWith('ServiceRequest')) return (icon: Icons.assignment_outlined, color: FamaColors.primary);
  if (type.startsWith('RoleUpgrade')) return (icon: Icons.badge_outlined, color: FamaColors.secondary);
  if (type.startsWith('ProductStatus')) return (icon: Icons.inventory_2_outlined, color: FamaColors.tertiary);
  if (type.startsWith('ServiceStatus')) return (icon: Icons.grass_outlined, color: FamaColors.primary);
  if (type.startsWith('AdRequest')) return (icon: Icons.campaign_outlined, color: FamaColors.secondary);
  return (icon: Icons.notifications_outlined, color: FamaColors.outline);
}

String _relativeTime(DateTime dt) {
  final diff = DateTime.now().difference(dt);
  if (diff.inMinutes < 1) return 'Just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
  if (diff.inHours < 24) return '${diff.inHours}h ago';
  if (diff.inDays < 7) return '${diff.inDays}d ago';
  return '${dt.day}/${dt.month}/${dt.year}';
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.item, required this.onTap});

  final NotificationItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final style = _iconFor(item.type);

    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        color: item.isRead ? Colors.transparent : FamaColors.primary.withValues(alpha: 0.04),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: style.color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
              child: Icon(style.icon, color: style.color, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.message,
                    style: TextStyle(
                      fontWeight: item.isRead ? FontWeight.w400 : FontWeight.w600,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _relativeTime(item.createdAt),
                    style: TextStyle(fontSize: 12, color: FamaColors.onBackground.withValues(alpha: 0.5)),
                  ),
                ],
              ),
            ),
            if (!item.isRead)
              Container(
                margin: const EdgeInsets.only(top: 6, left: 6),
                width: 8,
                height: 8,
                decoration: const BoxDecoration(color: FamaColors.primary, shape: BoxShape.circle),
              ),
          ],
        ),
      ),
    );
  }
}
