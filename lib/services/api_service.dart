import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';
import '../utils/app_theme.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  ApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

class ApiService {
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  ApiService._internal();

  final String _base = AppConstants.baseUrl;

  // ── Auth Header ──────────────────────────────────────────────────────────────
  Future<Map<String, String>> _headers({bool withAuth = true}) async {
    final headers = {'Content-Type': 'application/json'};
    if (withAuth) {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString(AppConstants.tokenKey);
      if (token != null) headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  // ── Helper ───────────────────────────────────────────────────────────────────
  dynamic _parse(http.Response res) {
    final body = jsonDecode(res.body);
    if (res.statusCode >= 200 && res.statusCode < 300) return body;
    final msg = body['message'] ?? 'Terjadi kesalahan';
    throw ApiException(msg, statusCode: res.statusCode);
  }

  // ════════════════════════════════════════════════════════════════════════════
  //  USER
  // ════════════════════════════════════════════════════════════════════════════

  Future<UserModel> register({
    required String username,
    required String email,
    required String password,
    String? nomorHp,
  }) async {
    final res = await http.post(
      Uri.parse('$_base/users/register'),
      headers: await _headers(withAuth: false),
      body: jsonEncode({
        'username': username,
        'email': email,
        'password': password,
        if (nomorHp != null) 'nomor_hp': nomorHp,
        'role': 'penyewa',
      }),
    );
    final data = _parse(res);
    return UserModel.fromJson(data['data'] ?? data);
  }

  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    final res = await http.post(
      Uri.parse('$_base/users/login'),
      headers: await _headers(withAuth: false),
      body: jsonEncode({'email': email, 'password': password}),
    );
    final data = _parse(res);
    if (data['token'] != null) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(AppConstants.tokenKey, data['token']);
      await prefs.setString(
          AppConstants.userKey, jsonEncode(data['user'] ?? data['data']));
    }
    return data;
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(AppConstants.tokenKey);
    await prefs.remove(AppConstants.userKey);
  }

  Future<UserModel?> getLocalUser() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(AppConstants.userKey);
    if (raw == null) return null;
    return UserModel.fromJson(jsonDecode(raw));
  }

  Future<UserModel> getUserById(int id) async {
    final res = await http.get(
      Uri.parse('$_base/users/$id'),
      headers: await _headers(),
    );
    final data = _parse(res);
    return UserModel.fromJson(data['data'] ?? data);
  }

  Future<UserModel> updateUser(int id, Map<String, dynamic> payload) async {
    final res = await http.put(
      Uri.parse('$_base/users/update/$id'),
      headers: await _headers(),
      body: jsonEncode(payload),
    );
    final data = _parse(res);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        AppConstants.userKey, jsonEncode(data['data'] ?? data));
    return UserModel.fromJson(data['data'] ?? data);
  }

  // ════════════════════════════════════════════════════════════════════════════
  //  LAPANGAN
  // ════════════════════════════════════════════════════════════════════════════

  Future<List<LapanganModel>> getAllLapangan() async {
    final res = await http.get(
      Uri.parse('$_base/lapangan'),
      headers: await _headers(),
    );
    final data = _parse(res);
    final list = (data['data'] ?? data) as List;
    return list.map((e) => LapanganModel.fromJson(e)).toList();
  }

  // ════════════════════════════════════════════════════════════════════════════
  //  BOOKING
  // ════════════════════════════════════════════════════════════════════════════

  Future<List<BookingModel>> checkAvailability({
    required int lapanganId,
    required String tanggal,
  }) async {
    final res = await http.get(
      Uri.parse('$_base/booking/check?lapanganId=$lapanganId&tanggal=$tanggal'),
      headers: await _headers(),
    );
    final data = _parse(res);
    final list = (data['data'] ?? []) as List;
    return list.map((e) => BookingModel.fromJson(e)).toList();
  }

  Future<BookingModel> createBooking({
    required int userId,
    required int lapanganId,
    required String tanggal,
    required String jamMulai,
    required String jamSelesai,
    required int totalHarga,
  }) async {
    final res = await http.post(
      Uri.parse('$_base/booking/create'),
      headers: await _headers(),
      body: jsonEncode({
        'userId': userId,
        'lapanganId': lapanganId,
        'tanggal': tanggal,
        'jam_mulai': jamMulai,
        'jam_selesai': jamSelesai,
        'total_harga': totalHarga,
      }),
    );
    final data = _parse(res);
    return BookingModel.fromJson(data['data'] ?? data);
  }

  // FIX: Kirim sebagai JSON biasa (bukan multipart file)
  // Backend sekarang otomatis mencatat ke tabel Pembayaran juga
  Future<BookingModel> confirmPaymentDp({
    required int bookingId,
    required int jumlahDp,
    required String metodePembayaran,
    String? buktiTransfer, // base64 string atau URL, opsional
  }) async {
    final res = await http.put(
      Uri.parse('$_base/booking/confirm/$bookingId'),
      headers: await _headers(),
      body: jsonEncode({
        'jumlah_dp': jumlahDp,
        'metode_pembayaran': metodePembayaran,
        if (buktiTransfer != null) 'bukti_transfer': buktiTransfer,
      }),
    );
    final data = _parse(res);
    return BookingModel.fromJson(data['data'] ?? data);
  }

  Future<List<BookingModel>> getMyBookings(int userId) async {
    final res = await http.get(
      Uri.parse('$_base/booking?userId=$userId'),
      headers: await _headers(),
    );
    final data = _parse(res);
    final list = (data['data'] ?? []) as List;
    return list.map((e) => BookingModel.fromJson(e)).toList();
  }

  // ════════════════════════════════════════════════════════════════════════════
  //  PEMBAYARAN
  // ════════════════════════════════════════════════════════════════════════════

  /// Ambil riwayat pembayaran milik satu booking
  Future<List<PembayaranModel>> getPembayaranByBooking(int bookingId) async {
    final res = await http.get(
      Uri.parse('$_base/pembayaran/booking/$bookingId'),
      headers: await _headers(),
    );
    final data = _parse(res);
    final list = (data['data'] ?? []) as List;
    return list.map((e) => PembayaranModel.fromJson(e)).toList();
  }

  // ════════════════════════════════════════════════════════════════════════════
  //  REVIEW
  // ════════════════════════════════════════════════════════════════════════════

  /// Buat review baru (hanya booking LUNAS)
  Future<ReviewModel> createReview({
    required int bookingId,
    required int userId,
    required int lapanganId,
    required int rating,
    String? komentar,
  }) async {
    final res = await http.post(
      Uri.parse('$_base/review'),
      headers: await _headers(),
      body: jsonEncode({
        'bookingId': bookingId,
        'userId': userId,
        'lapanganId': lapanganId,
        'rating': rating,
        if (komentar != null && komentar.isNotEmpty) 'komentar': komentar,
      }),
    );
    final data = _parse(res);
    return ReviewModel.fromJson(data['data'] ?? data);
  }

  /// Cek apakah booking sudah pernah direview (ambil review per lapangan lalu filter)
  Future<bool> hasReviewed({required int bookingId, required int lapanganId}) async {
    try {
      final res = await http.get(
        Uri.parse('$_base/review/lapangan/$lapanganId'),
        headers: await _headers(),
      );
      final data = _parse(res);
      final list = (data['data'] ?? []) as List;
      return list.any((e) => e['bookingId'] == bookingId);
    } catch (_) {
      return false;
    }
  }

  /// Ambil semua review milik satu lapangan
  Future<List<ReviewModel>> getReviewByLapangan(int lapanganId) async {
    final res = await http.get(
      Uri.parse('$_base/review/lapangan/$lapanganId'),
      headers: await _headers(),
    );
    final data = _parse(res);
    final list = (data['data'] ?? []) as List;
    return list.map((e) => ReviewModel.fromJson(e)).toList();
  }
}