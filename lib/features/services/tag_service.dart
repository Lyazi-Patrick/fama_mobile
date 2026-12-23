import '../../core/network/api_client.dart';
import '../../models/tag.dart';

class TagService {
  final _dio = ApiClient.instance.dio;

  Future<List<Tag>> fetchTags({String? category, String? extensionService}) async {
    final response = await _dio.get('/tags', queryParameters: {
      if (category != null && category.isNotEmpty) 'category': category,
      if (extensionService != null && extensionService.isNotEmpty)
        'extension_service': extensionService,
    });
    final items = response.data as List<dynamic>;
    return items.map((e) => Tag.fromJson(e)).toList();
  }
}
