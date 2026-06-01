import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/api_service.dart';

class AuthProvider extends ChangeNotifier {
  UserModel? _user;
  bool _isLoading = false;
  String? _error;

  UserModel? get user => _user;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isLoggedIn => _user != null;

  final _api = ApiService();

  // Dipanggil saat app pertama kali buka — restore session dari SharedPreferences
  Future<void> loadUser() async {
    _user = await _api.getLocalUser();
    notifyListeners();
  }

  // Update data user lokal setelah edit profil
  void updateLocalUser(UserModel updatedUser) {
    _user = updatedUser;
    notifyListeners();
  }

  Future<bool> login(String email, String password) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final data = await _api.login(email: email, password: password);

      // FIX: Parse langsung dari response login, jangan baca ulang dari SharedPreferences
      // Backend bisa return 'user' atau 'data' tergantung implementasi
      final userJson = data['user'] ?? data['data'];
      if (userJson != null) {
        _user = UserModel.fromJson(userJson);
      } else {
        // Fallback: coba baca dari SharedPreferences kalau key berbeda
        _user = await _api.getLocalUser();
      }

      _isLoading = false;
      notifyListeners();
      return _user != null; // Hanya return true kalau user benar-benar ter-set
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> register(
    String username,
    String email,
    String password,
    String? nomorHp,
  ) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      await _api.register(
        username: username,
        email: email,
        password: password,
        nomorHp: nomorHp,
      );
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    await _api.logout();
    _user = null;
    notifyListeners();
  }
}