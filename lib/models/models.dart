// ─── User Model ───────────────────────────────────────────────────────────────
class UserModel {
  final int id;
  final String username;
  final String email;
  final String? nomorHp;
  final String role;

  UserModel({required this.id, required this.username, required this.email, this.nomorHp, required this.role});

  factory UserModel.fromJson(Map<String, dynamic> json) => UserModel(
        id: json['id'], username: json['username'], email: json['email'],
        nomorHp: json['nomor_hp'], role: json['role'] ?? 'penyewa',
      );

  Map<String, dynamic> toJson() => {'id': id, 'username': username, 'email': email, 'nomor_hp': nomorHp, 'role': role};
}

// ─── Lapangan Model ───────────────────────────────────────────────────────────
class LapanganModel {
  final int id;
  final String namaLapangan;
  final String? jenisRumput;
  final int hargaPerJam;

  LapanganModel({required this.id, required this.namaLapangan, this.jenisRumput, required this.hargaPerJam});

  factory LapanganModel.fromJson(Map<String, dynamic> json) => LapanganModel(
        id: json['id'], namaLapangan: json['nama_lapangan'],
        jenisRumput: json['jenis_rumput'], hargaPerJam: json['harga_per_jam'],
      );

  String get formattedHarga {
    if (hargaPerJam >= 1000000) return 'Rp ${(hargaPerJam / 1000000).toStringAsFixed(1)}jt';
    if (hargaPerJam >= 1000) return 'Rp ${(hargaPerJam / 1000).toStringAsFixed(0)}rb';
    return 'Rp $hargaPerJam';
  }
}

// ─── Booking Model ────────────────────────────────────────────────────────────
class BookingModel {
  final int id;
  final String tanggal;
  final String jamMulai;
  final String jamSelesai;
  final int totalHarga;
  final String statusPembayaran;
  final String? buktiTransfer;
  final int userId;
  final int lapanganId;
  final LapanganModel? lapangan;
  final UserModel? user;

  BookingModel({required this.id, required this.tanggal, required this.jamMulai,
    required this.jamSelesai, required this.totalHarga, required this.statusPembayaran,
    this.buktiTransfer, required this.userId, required this.lapanganId, this.lapangan, this.user});

  factory BookingModel.fromJson(Map<String, dynamic> json) => BookingModel(
        id: json['id'], tanggal: json['tanggal'], jamMulai: json['jam_mulai'],
        jamSelesai: json['jam_selesai'], totalHarga: json['total_harga'],
        statusPembayaran: json['status_pembayaran'] ?? 'PENDING',
        buktiTransfer: json['bukti_transfer'],
        userId: json['userId'] ?? json['user_id'] ?? 0,
        lapanganId: json['lapanganId'] ?? json['lapangan_id'] ?? 0,
        lapangan: json['Lapangan'] != null ? LapanganModel.fromJson(json['Lapangan']) : null,
        user: json['User'] != null ? UserModel.fromJson(json['User']) : null,
      );

  bool get isPending => statusPembayaran == 'PENDING';
  bool get isPaidDp => statusPembayaran == 'PAID_DP';
  bool get isLunas => statusPembayaran == 'LUNAS';
  bool get isCancelled => statusPembayaran == 'CANCELLED';
  String get formattedJam => '${jamMulai.substring(0, 5)} - ${jamSelesai.substring(0, 5)}';
  String get formattedHarga {
    if (totalHarga >= 1000000) return 'Rp ${(totalHarga / 1000000).toStringAsFixed(1)}jt';
    if (totalHarga >= 1000) return 'Rp ${(totalHarga / 1000).toStringAsFixed(0)}rb';
    return 'Rp $totalHarga';
  }
}

// ─── Slot Model ───────────────────────────────────────────────────────────────
class SlotModel {
  final String jamMulai;
  final String jamSelesai;
  final bool isBooked;
  final String? bookedBy;

  SlotModel({required this.jamMulai, required this.jamSelesai, required this.isBooked, this.bookedBy});
  String get label => '${jamMulai.substring(0, 5)} - ${jamSelesai.substring(0, 5)}';
}

// ─── Pembayaran Model ─────────────────────────────────────────────────────────
class PembayaranModel {
  final int id;
  final int bookingId;
  final int jumlahBayar;
  final String metodePembayaran;
  final String? buktiTransfer;
  final String status;
  final String? tanggalBayar;

  PembayaranModel({required this.id, required this.bookingId, required this.jumlahBayar,
    required this.metodePembayaran, this.buktiTransfer, required this.status, this.tanggalBayar});

  factory PembayaranModel.fromJson(Map<String, dynamic> json) => PembayaranModel(
        id: json['id'], bookingId: json['bookingId'] ?? json['booking_id'] ?? 0,
        jumlahBayar: json['jumlah_bayar'] ?? 0,
        metodePembayaran: json['metode_pembayaran'] ?? 'TRANSFER',
        buktiTransfer: json['bukti_transfer'], status: json['status'] ?? 'PENDING',
        tanggalBayar: json['tanggal_bayar'],
      );

  String get formattedJumlah {
    if (jumlahBayar >= 1000000) return 'Rp ${(jumlahBayar / 1000000).toStringAsFixed(1)}jt';
    if (jumlahBayar >= 1000) return 'Rp ${(jumlahBayar / 1000).toStringAsFixed(0)}rb';
    return 'Rp $jumlahBayar';
  }

  String get formattedTanggal {
    if (tanggalBayar == null) return '-';
    try {
      final dt = DateTime.parse(tanggalBayar!).toLocal();
      return '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}  ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    } catch (_) { return tanggalBayar!; }
  }

  bool get isVerified => status == 'VERIFIED';
  bool get isRejected => status == 'REJECTED';
  bool get isPending => status == 'PENDING';
}

// ─── Review Model ─────────────────────────────────────────────────────────────
class ReviewModel {
  final int id;
  final int bookingId;
  final int userId;
  final int lapanganId;
  final int rating;
  final String? komentar;
  final String? username;
  final String? namaLapangan;
  final String? createdAt;

  ReviewModel({required this.id, required this.bookingId, required this.userId,
    required this.lapanganId, required this.rating, this.komentar,
    this.username, this.namaLapangan, this.createdAt});

  factory ReviewModel.fromJson(Map<String, dynamic> json) => ReviewModel(
        id: json['id'],
        bookingId: json['bookingId'] ?? json['booking_id'] ?? 0,
        userId: json['userId'] ?? json['user_id'] ?? 0,
        lapanganId: json['lapanganId'] ?? json['lapangan_id'] ?? 0,
        rating: json['rating'] ?? 0,
        komentar: json['komentar'],
        username: json['User']?['username'],
        namaLapangan: json['Lapangan']?['nama_lapangan'],
        createdAt: json['createdAt'],
      );

  String get formattedTanggal {
    if (createdAt == null) return '-';
    try {
      final dt = DateTime.parse(createdAt!).toLocal();
      return '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}';
    } catch (_) { return createdAt!; }
  }
}