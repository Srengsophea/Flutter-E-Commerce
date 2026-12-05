import 'package:flutter/foundation.dart';
import '../core/network/api_client.dart';
import '../models/user.dart';
import '../services/auth_service.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider({AuthService? service}) : _service = service ?? AuthService();

  final AuthService _service;

  User? _user;
  DashboardData? _dashboard;
  List<Address> _addresses = [];
  bool _initializing = true;
  bool _busy = false;
  String? _error;

  User? get user => _user;
  DashboardData? get dashboard => _dashboard;
  List<Address> get addresses => _addresses;
  bool get isAuthenticated => _user != null;
  bool get initializing => _initializing;
  bool get busy => _busy;
  String? get error => _error;

  Future<void> init() async {
    _initializing = true;
    ApiClient.instance.onUnauthorized = () {
      _user = null;
      _dashboard = null;
      _addresses = [];
      notifyListeners();
    };

    if (ApiClient.instance.hasToken) {
      try {
        _user = await _service.fetchUser();
        await refreshAddresses();
      } catch (_) {
        await ApiClient.instance.setAuthToken(null);
        _user = null;
      }
    }
    _initializing = false;
    notifyListeners();
  }

  Future<bool> login(String email, String password) async {
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      final result = await _service.login(email: email, password: password);
      await ApiClient.instance.setAuthToken(result.token);
      _user = result.user;
      await Future.wait([refreshDashboard(), refreshAddresses()]);
      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<bool> register({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
    String? phone,
  }) async {
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      final result = await _service.register(
        name: name,
        email: email,
        password: password,
        passwordConfirmation: passwordConfirmation,
        phone: phone,
      );
      await ApiClient.instance.setAuthToken(result.token);
      _user = result.user;
      await refreshDashboard();
      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    _busy = true;
    notifyListeners();
    try {
      await _service.logout();
    } finally {
      await ApiClient.instance.setAuthToken(null);
      _user = null;
      _dashboard = null;
      _addresses = [];
      _busy = false;
      notifyListeners();
    }
  }

  Future<void> refreshDashboard() async {
    if (!isAuthenticated) return;
    try {
      _dashboard = await _service.fetchDashboard();
      _user = _dashboard!.user;
      notifyListeners();
    } catch (_) {}
  }

  Future<void> refreshAddresses() async {
    if (!isAuthenticated) return;
    try {
      _addresses = await _service.fetchAddresses();
      notifyListeners();
    } catch (_) {}
  }

  Future<bool> updateProfile({required String name, String? phone}) async {
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      _user = await _service.updateProfile(name: name, phone: phone);
      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<String?> changePassword({
    required String currentPassword,
    required String password,
    required String passwordConfirmation,
  }) async {
    try {
      await _service.changePassword(
        currentPassword: currentPassword,
        password: password,
        passwordConfirmation: passwordConfirmation,
      );
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Future<Address?> saveAddress(Address address, {int? existingId}) async {
    try {
      final saved = existingId != null
          ? await _service.updateAddress(existingId, address)
          : await _service.createAddress(address);
      await refreshAddresses();
      return saved;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return null;
    }
  }

  Future<bool> deleteAddress(int id) async {
    try {
      await _service.deleteAddress(id);
      _addresses.removeWhere((a) => a.id == id);
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> setDefaultAddress(int id) async {
    try {
      await _service.setDefaultAddress(id);
      await refreshAddresses();
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }
}
