import '../core/network/api_client.dart';
import '../models/order.dart';
import '../models/user.dart';

class AuthResult {
  const AuthResult({required this.user, required this.token});
  final User user;
  final String token;
}

class DashboardData {
  const DashboardData({
    required this.user,
    required this.totalOrders,
    required this.pendingOrders,
    required this.completedOrders,
    required this.wishlistCount,
    required this.recentOrders,
  });

  final User user;
  final int totalOrders;
  final int pendingOrders;
  final int completedOrders;
  final int wishlistCount;
  final List<Order> recentOrders;
}

class AuthService {
  AuthService({ApiClient? client}) : _client = client ?? ApiClient.instance;
  final ApiClient _client;

  Future<AuthResult> login({
    required String email,
    required String password,
  }) async {
    try {
      final res = await _client.dio.post(
        '/auth/login',
        data: {
          'email': email.trim(),
          'password': password,
          'guest_session_id': _client.guestSessionId,
        },
      );
      final data = res.data['data'] as Map<String, dynamic>;
      return AuthResult(
        user: User.fromJson(data['user'] as Map<String, dynamic>),
        token: data['token'].toString(),
      );
    } catch (e) {
      throw ApiClient.parseError(e, fallback: 'Unable to sign in.');
    }
  }

  Future<AuthResult> register({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
    String? phone,
  }) async {
    try {
      final res = await _client.dio.post(
        '/auth/register',
        data: {
          'name': name.trim(),
          'email': email.trim(),
          'password': password,
          'password_confirmation': passwordConfirmation,
          if (phone != null && phone.trim().isNotEmpty) 'phone': phone.trim(),
          'guest_session_id': _client.guestSessionId,
        },
      );
      final data = res.data['data'] as Map<String, dynamic>;
      return AuthResult(
        user: User.fromJson(data['user'] as Map<String, dynamic>),
        token: data['token'].toString(),
      );
    } catch (e) {
      throw ApiClient.parseError(e, fallback: 'Unable to register account.');
    }
  }

  Future<User> fetchUser() async {
    try {
      final res = await _client.dio.get('/auth/user');
      return User.fromJson(res.data['data'] as Map<String, dynamic>);
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }

  Future<void> logout() async {
    try {
      await _client.dio.post('/auth/logout');
    } catch (_) {
      // Clear local session regardless of network response
    }
  }

  Future<DashboardData> fetchDashboard() async {
    try {
      final res = await _client.dio.get('/user/dashboard');
      final data = res.data['data'] as Map<String, dynamic>;
      final stats = (data['stats'] as Map<String, dynamic>?) ?? {};
      final rawRecent = data['recent_orders'] as List? ?? const [];
      return DashboardData(
        user: User.fromJson(data['user'] as Map<String, dynamic>),
        totalOrders: (stats['total_orders'] as num?)?.toInt() ?? 0,
        pendingOrders: (stats['pending_orders'] as num?)?.toInt() ?? 0,
        completedOrders: (stats['completed_orders'] as num?)?.toInt() ?? 0,
        wishlistCount: (stats['wishlist_count'] as num?)?.toInt() ?? 0,
        recentOrders: rawRecent
            .whereType<Map<String, dynamic>>()
            .map(Order.fromJson)
            .toList(),
      );
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }

  Future<User> updateProfile({required String name, String? phone}) async {
    try {
      final res = await _client.dio.put(
        '/user/profile',
        data: {
          'name': name.trim(),
          'phone': phone?.trim(),
        },
      );
      return User.fromJson(res.data['data'] as Map<String, dynamic>);
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }

  Future<void> changePassword({
    required String currentPassword,
    required String password,
    required String passwordConfirmation,
  }) async {
    try {
      await _client.dio.put(
        '/user/password',
        data: {
          'current_password': currentPassword,
          'password': password,
          'password_confirmation': passwordConfirmation,
        },
      );
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }

  Future<List<Address>> fetchAddresses() async {
    try {
      final res = await _client.dio.get('/user/addresses');
      final list = res.data['data'] as List? ?? const [];
      return list
          .whereType<Map<String, dynamic>>()
          .map(Address.fromJson)
          .toList();
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }

  Future<Address> createAddress(Address address) async {
    try {
      final res = await _client.dio.post(
        '/user/addresses',
        data: address.toPayload(),
      );
      return Address.fromJson(res.data['data'] as Map<String, dynamic>);
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }

  Future<Address> updateAddress(int id, Address address) async {
    try {
      final res = await _client.dio.put(
        '/user/addresses/$id',
        data: address.toPayload(),
      );
      return Address.fromJson(res.data['data'] as Map<String, dynamic>);
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }

  Future<void> deleteAddress(int id) async {
    try {
      await _client.dio.delete('/user/addresses/$id');
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }

  Future<void> setDefaultAddress(int id) async {
    try {
      await _client.dio.post('/user/addresses/$id/default');
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }
}
