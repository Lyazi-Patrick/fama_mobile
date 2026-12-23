import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/theme/fama_theme.dart';
import '../../models/chat_message.dart';
import '../../services/assistant_api_service.dart';
import 'assistant_chat_screen.dart';

/// List of the farmer's past conversations with the assistant. Tapping one
/// reopens it (via AssistantChatScreen(conversationId: ...)) so they can
/// keep chatting in it rather than always starting over.
class AssistantHistoryScreen extends StatefulWidget {
  const AssistantHistoryScreen({super.key});

  @override
  State<AssistantHistoryScreen> createState() => _AssistantHistoryScreenState();
}

class _AssistantHistoryScreenState extends State<AssistantHistoryScreen> {
  final _service = AssistantApiService();
  late Future<List<ConversationSummary>> _future;

  @override
  void initState() {
    super.initState();
    _future = _service.fetchHistory();
  }

  Future<void> _refresh() async {
    setState(() => _future = _service.fetchHistory());
    await _future;
  }

  Future<void> _deleteConversation(int id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete conversation?'),
        content: const Text('This chat will be permanently removed.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: FamaColors.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await _service.deleteConversation(id);
    if (mounted) _refresh();
  }

  String _formatDate(DateTime dt) {
    final now = DateTime.now();
    final isToday = dt.year == now.year && dt.month == now.month && dt.day == now.day;
    return isToday ? DateFormat('h:mm a').format(dt) : DateFormat('MMM d').format(dt);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: FamaColors.background,
      appBar: AppBar(title: const Text('Past chats')),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: FutureBuilder<List<ConversationSummary>>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return ListView(
                children: const [
                  SizedBox(height: 120),
                  Center(child: Text("Couldn't load past chats. Pull down to retry.")),
                ],
              );
            }
            final conversations = snapshot.data ?? [];
            if (conversations.isEmpty) {
              return ListView(
                children: const [
                  SizedBox(height: 120),
                  Center(child: Text('No past conversations yet.')),
                ],
              );
            }
            return ListView.separated(
              itemCount: conversations.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final c = conversations[index];
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: FamaColors.primaryContainer,
                    child: Icon(
                      c.status == 'concluded' ? Icons.check_circle_outline : Icons.chat_bubble_outline,
                      color: FamaColors.onPrimaryContainer,
                      size: 20,
                    ),
                  ),
                  title: Text(
                    c.preview ?? 'Conversation',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(_formatDate(c.updatedAt)),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline, color: FamaColors.outline),
                    tooltip: 'Delete',
                    onPressed: () => _deleteConversation(c.id),
                  ),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => AssistantChatScreen(conversationId: c.id)),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
