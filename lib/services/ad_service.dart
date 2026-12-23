import 'dart:io';
import 'package:dio/dio.dart';
import '../core/network/api_client.dart';
import '../models/ad.dart';

class AdService {
  final _dio = ApiClient.instance.dio;

  /// Approved, paid, unexpired ads for the promotional banner.
  Future<List<AdItem>> fetchAds() async {
    final response = await _dio.get('/ads');
    // /api/ads is a plain array (no pagination), unlike /products or /outlets.
    final items = response.data as List<dynamic>;
    return items
        .map((e) => AdItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// System-managed fee, duration, CTA, destination and placement.
  Future<AdQuote> fetchQuote() async {
    final response = await _dio.get('/ads/quote');
    return AdQuote.fromJson(response.data as Map<String, dynamic>);
  }

  Future<AdItem> fetchAd(int id) async {
    final response = await _dio.get('/ads/$id');
    return AdItem.fromJson(response.data as Map<String, dynamic>);
  }

  Future<String?> recordClick(int id) async {
    final response = await _dio.post('/ads/$id/click');
    final data = response.data;
    if (data is Map<String, dynamic>) {
      return data['destination_url']?.toString();
    }
    return null;
  }

  /// The signed-in dealer/worker's own submissions, including unpaid,
  /// pending and rejected ads. Mirrors the website's "My Advertisements" page.
  Future<List<AdItem>> fetchMyAds() async {
    final response = await _dio.get('/ads/mine');
    final items = response.data as List<dynamic>;
    return items
        .map((e) => AdItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Advertisers only send title, description and poster. Fee, button text,
  /// duration, destination and placement are applied server-side.
  Future<AdSubmitResult> submitAd({
    required String title,
    required String description,
    required File image,
  }) async {
    final formData = FormData.fromMap({
      'title': title,
      'description': description,
      'image': await MultipartFile.fromFile(image.path),
    });
    final response = await _dio.post('/ads', data: formData);
    final payload = response.data;
    if (payload is Map<String, dynamic> && payload['ad'] is Map) {
      return AdSubmitResult(
        ad: AdItem.fromJson(payload['ad'] as Map<String, dynamic>),
        message: payload['message']?.toString() ?? 'Advertisement submitted.',
        status: payload['status']?.toString() ?? 'pending',
        paymentRequired: payload['payment_required'] == true,
      );
    }
    return AdSubmitResult(
      ad: AdItem.fromJson(payload as Map<String, dynamic>),
      message: 'Advertisement submitted.',
      status: 'pending',
    );
  }

  /// Poll MTN MoMo / read the current prepayment status.
  Future<AdSubmitResult> checkPayment(int id) async {
    final response = await _dio.post('/ads/$id/payment/check');
    final payload = response.data as Map<String, dynamic>;
    return AdSubmitResult(
      ad: AdItem.fromJson(payload['ad'] as Map<String, dynamic>),
      message: payload['message']?.toString() ?? '',
      status: payload['payment_status']?.toString() ?? '',
    );
  }

  /// Permanently delete an advert. Owners can delete any of their own ads;
  /// paid campaigns are non-refundable.
  Future<void> deleteAd(int id) async {
    await _dio.delete('/ads/$id');
  }
}
