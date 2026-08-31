import '../core/network/api_client.dart';
import '../models/notification.dart';

class NotificationApiService {
  final _dio = ApiClient.instance.dio;

  Future<List<NotificationItem>> fetchNotifications() async{
    final response = await _dio.get('/notifications');
    final items = response.data['data'] as List<dynamic>;
    return items.map((e) => NotificationItem.fromJson(e)).toList();
  }

  Future<int> fetchUnreadCount() async {
    final response = await _dio.get('/notifications/unread-count');
    return response.data['count'] as int? ?? 0;
  }

  Future<void> markRead(String id) => _dio.patch('/notifications/$id/read');

  Future<void> markAllRead() => _dio.patch('/notifications/read-all');
}