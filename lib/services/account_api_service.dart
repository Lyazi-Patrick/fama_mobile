import '../core/network/api_client.dart';
import '../models/user.dart';

class AccountApiService {
  final _dio = ApiClient.instance.dio;

  Future<AppUser> updateProfile({
    required String name,
    String? phone,
    String? district,
    String? subcounty,
    String? village,
  }) async {
    final response = await _dio.put('/account/profile', data: {
      'name': name,
      'phone': phone,
      'district': district,
      'subcounty': subcounty,
      'village': village,
    });
    return AppUser.fromJson(response.data);
  }

  /// [currentPassword] is only required for accounts that already have a
  /// real password (AppUser.hasUsablePassword) -- omit it for Google
  /// accounts setting a password for the first time.
  Future<void> changePassword({
    String? currentPassword,
    required String newPassword,
    required String newPasswordConfirmation,
  }) async {
    await _dio.put('/account/password', data: {
      if (currentPassword != null) 'current_password': currentPassword,
      'password': newPassword,
      'password_confirmation': newPasswordConfirmation,
    });
  }

  Future<bool> fetchPushEnabled() async {
    final response = await _dio.get('/account/notification-preferences');
    return response.data['push_enabled'] as bool? ?? true;
  }

  Future<void> updatePushEnabled(bool enabled) async {
    await _dio.put('/account/notification-preferences', data: {'push_enabled': enabled});
  }

  /// [password] required only for accounts with a real password set.
  Future<void> deleteAccount({String? password}) async {
    await _dio.delete('/account', data: {
      if (password != null) 'password': password,
    });
  }
}
