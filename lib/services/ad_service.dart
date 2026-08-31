import 'dart:io';
import 'package:dio/dio.dart';
import '../core/network/api_client.dart';
import '../models/ad.dart';

class AdService {
  final _dio = ApiClient.instance.dio;

  Future<List<AdItem>> fetchAds() async {
    final response = await _dio.get('/ads');
    // /api/ads is a plain array (no pagination), unlike /products or /outlets.
    final items = response.data as List<dynamic>;
    return items.map((e) => AdItem.fromJson(e)).toList();
  }

  Future<AdItem> submitAd({required String description, required File image}) async {
    final formData = FormData.fromMap({
      'description': description,
      'image': await MultipartFile.fromFile(image.path),
    });
    final response = await _dio.post('/ads', data: formData);
    return AdItem.fromJson(response.data);
  }
}
