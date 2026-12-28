import 'dart:io';
import 'package:dio/dio.dart';
import '../core/network/api_client.dart';
import '../models/marketplace.dart';

class MarketplaceService {
  final _dio = ApiClient.instance.dio;

  /// Public marketplace listings (web Marketplace / Find Market listings).
  /// Uses /api/market-listings so listings created via the website appear here.
  Future<List<MarketListingItem>> fetchMarketListings({
    String? search,
    String? type,
    String? category,
  }) async {
    final response = await _dio.get('/market-listings', queryParameters: {
      if (search != null && search.isNotEmpty) 'search': search,
      if (type != null && type.isNotEmpty && type != 'all') 'type': type,
      if (category != null && category.isNotEmpty && category != 'all') 'category': category,
    });
    final items = response.data['data'] as List<dynamic>;
    return items.map((e) => MarketListingItem.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<MarketListingItem> fetchMarketListing(int id) async {
    final response = await _dio.get('/market-listings/$id');
    return MarketListingItem.fromJson(response.data as Map<String, dynamic>);
  }

  /// The signed-in seller's own listings, including review status and reasons.
  Future<List<MarketListingItem>> fetchMyMarketListings() async {
    final response = await _dio.get('/my-market-listings');
    final items = response.data as List<dynamic>;
    return items
        .map((e) => MarketListingItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Submit a new listing. The backend reviewer decides whether it goes live,
  /// enters the admin queue, or is rejected with a specific reason.
  Future<MarketListingItem> submitMarketListing({
    required String type,
    required String title,
    required String description,
    required double price,
    required String unit,
    required List<File> images,
    String? category,
  }) async {
    final formData = FormData.fromMap({
      'type': type,
      if (category != null && category.isNotEmpty) 'category': category,
      'title': title,
      'description': description,
      'price': price,
      'unit': unit,
      for (var i = 0; i < images.length; i++)
        'images[$i]': await MultipartFile.fromFile(images[i].path),
    });

    final response = await _dio.post('/market-listings', data: formData);
    // The store endpoint wraps the model and the review decision so the UI can
    // show a clear success/rejection message.
    final payload = response.data as Map<String, dynamic>;
    return MarketListingItem.fromJson(
      (payload['listing'] ?? payload) as Map<String, dynamic>,
    );
  }

  Future<List<Product>> fetchProducts({String? search, String? tag}) async {
    final response = await _dio.get('/products', queryParameters: {
      if (search != null && search.isNotEmpty) 'search': search,
      if (tag != null && tag.isNotEmpty) 'tag': tag,
    });
    final items = response.data['data'] as List<dynamic>;
    return items.map((e) => Product.fromJson(e)).toList();
  }

  Future<List<Outlet>> fetchOutlets({double? lat, double? lng}) async {
    final response = await _dio.get('/outlets', queryParameters: {
      if (lat != null) 'lat': lat,
      if (lng != null) 'lng': lng,
    });
    final items = response.data['data'] as List<dynamic>;
    return items.map((e) => Outlet.fromJson(e)).toList();
  }

  /// GET /api/products/{id} -- unlike the list endpoint, this returns the
  /// raw product object directly (not wrapped in a paginated 'data' key).
  Future<Product> fetchProduct(int id) async {
    final response = await _dio.get('/products/$id');
    return Product.fromJson(response.data);
  }

  /// GET /api/outlets/{id} -- includes the outlet's own products + tags.
  Future<Outlet> fetchOutlet(int id) async {
    final response = await _dio.get('/outlets/$id');
    return Outlet.fromJson(response.data);
  }

  // ---- Dealer management (My Outlets / Add Product) ----

  Future<List<Outlet>> fetchMyOutlets() async {
    final response = await _dio.get('/my-outlets');
    final items = response.data as List<dynamic>;
    return items.map((e) => Outlet.fromJson(e)).toList();
  }

  Future<Outlet> createOutlet({
    required String name,
    String? description,
    String? outletType,
    bool? acceptsOnlineOrders,
    String? openingHours,
    required double latitude,
    required double longitude,
    String? contact,
    String? email,
    List<int> tagIds = const [],
  }) async {
    final response = await _dio.post('/outlets', data: {
      'name': name,
      if (description != null) 'description': description,
      if (outletType != null) 'outlet_type': outletType,
      if (acceptsOnlineOrders != null) 'accepts_online_orders': acceptsOnlineOrders,
      if (openingHours != null) 'opening_hours': openingHours,
      'latitude': latitude,
      'longitude': longitude,
      if (contact != null) 'contact': contact,
      if (email != null) 'email': email,
      if (tagIds.isNotEmpty) 'tags': tagIds,
    });
    return Outlet.fromJson(response.data as Map<String, dynamic>);
  }

  Future<Outlet> updateOutlet(
    int id, {
    String? name,
    String? description,
    String? outletType,
    bool? acceptsOnlineOrders,
    String? openingHours,
    double? latitude,
    double? longitude,
    String? contact,
    String? email,
    List<int>? tagIds,
  }) async {
    final response = await _dio.put('/outlets/$id', data: {
      if (name != null) 'name': name,
      if (description != null) 'description': description,
      if (outletType != null) 'outlet_type': outletType,
      if (acceptsOnlineOrders != null) 'accepts_online_orders': acceptsOnlineOrders,
      if (openingHours != null) 'opening_hours': openingHours,
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
      if (contact != null) 'contact': contact,
      if (email != null) 'email': email,
      if (tagIds != null) 'tags': tagIds,
    });
    return Outlet.fromJson(response.data as Map<String, dynamic>);
  }

  Future<void> deleteOutlet(int id) => _dio.delete('/outlets/$id');

  /// Creates a depot product and returns the saved product plus its
  /// marketplace publication status/message from FAMA's review service.
  Future<Map<String, dynamic>> createProduct({
    required int outletId,
    required String name,
    String? description,
    required double price,
    File? image,
    List<int> tagIds = const [],
  }) async {
    final formData = FormData.fromMap({
      'name': name,
      if (description != null) 'description': description,
      'price': price,
      if (tagIds.isNotEmpty) 'tags[]': tagIds,
      if (image != null) 'image': await MultipartFile.fromFile(image.path),
    });
    final response = await _dio.post('/outlets/$outletId/products', data: formData);
    return response.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> updateProduct(
    int id, {
    String? name,
    String? description,
    double? price,
    File? image,
    List<int>? tagIds,
  }) async {
    final formData = FormData.fromMap({
      if (name != null) 'name': name,
      if (description != null) 'description': description,
      if (price != null) 'price': price,
      if (tagIds != null) 'tags[]': tagIds,
      if (image != null) 'image': await MultipartFile.fromFile(image.path),
    });
    // Laravel doesn't parse multipart bodies on PUT -- use POST + _method
    // override, the standard Laravel-recognized way to multipart-update.
    formData.fields.add(const MapEntry('_method', 'PUT'));
    final response = await _dio.post('/products/$id', data: formData);
    return response.data as Map<String, dynamic>;
  }

  Future<void> deleteProduct(int id) => _dio.delete('/products/$id');

  /// Delete one of the seller's own Find Market listings.
  Future<void> deleteMarketListing(int id) => _dio.delete('/market-listings/$id');
}
