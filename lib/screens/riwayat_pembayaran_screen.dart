import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../utils/app_theme.dart';
import '../widgets/widgets.dart';

class RiwayatPembayaranScreen extends StatefulWidget {
  final BookingModel booking;

  const RiwayatPembayaranScreen({super.key, required this.booking});

  @override
  State<RiwayatPembayaranScreen> createState() =>
      _RiwayatPembayaranScreenState();
}

class _RiwayatPembayaranScreenState extends State<RiwayatPembayaranScreen> {
  final _api = ApiService();
  List<PembayaranModel> _riwayat = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final data = await _api.getPembayaranByBooking(widget.booking.id);
      setState(() {
        _riwayat = data;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  int get _totalBayar =>
      _riwayat.where((p) => p.isVerified).fold(0, (s, p) => s + p.jumlahBayar);

  int get _sisaBayar {
    final sisa = widget.booking.totalHarga - _totalBayar;
    return sisa < 0 ? 0 : sisa;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        title: const Text('Riwayat Pembayaran'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        color: AppColors.primary,
        backgroundColor: AppColors.surfaceCard,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Info Booking
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surfaceCard,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.surfaceBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          widget.booking.lapangan?.namaLapangan ??
                              'Lapangan #${widget.booking.lapanganId}',
                          style: GoogleFonts.spaceGrotesk(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w700,
                              fontSize: 16),
                        ),
                        StatusBadge(widget.booking.statusPembayaran),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _BookingInfoRow(
                        Icons.calendar_today, widget.booking.tanggal),
                    const SizedBox(height: 4),
                    _BookingInfoRow(
                        Icons.access_time, widget.booking.formattedJam),
                    const Divider(
                        color: AppColors.surfaceBorder, height: 20),
                    // ── Ringkasan finansial
                    _FinancialRow(
                        'Total Harga', widget.booking.formattedHarga),
                    const SizedBox(height: 4),
                    _FinancialRow(
                      'Sudah Dibayar',
                      _riwayat.isEmpty
                          ? '-'
                          : _formatRupiah(_totalBayar),
                      valueColor: AppColors.primary,
                    ),
                    const SizedBox(height: 4),
                    _FinancialRow(
                      'Sisa',
                      _riwayat.isEmpty ? '-' : _formatRupiah(_sisaBayar),
                      valueColor: _sisaBayar == 0
                          ? AppColors.lunas
                          : AppColors.warning,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              Text(
                'Riwayat Transaksi',
                style: GoogleFonts.spaceGrotesk(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 16),
              ),
              const SizedBox(height: 12),

              // ── Body
              if (_isLoading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(40),
                    child:
                        CircularProgressIndicator(color: AppColors.primary),
                  ),
                )
              else if (_error != null)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.all(40),
                    child: Column(
                      children: [
                        const Icon(Icons.error_outline,
                            color: AppColors.danger, size: 40),
                        const SizedBox(height: 12),
                        Text(_error!,
                            textAlign: TextAlign.center,
                            style: GoogleFonts.inter(
                                color: AppColors.textSecondary)),
                        const SizedBox(height: 16),
                        ElevatedButton(
                            onPressed: _load,
                            child: const Text('Coba Lagi')),
                      ],
                    ),
                  ),
                )
              else if (_riwayat.isEmpty)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.all(40),
                    child: Column(
                      children: [
                        const Icon(Icons.receipt_long,
                            color: AppColors.textSecondary, size: 48),
                        const SizedBox(height: 16),
                        Text(
                          'Belum ada transaksi',
                          style: GoogleFonts.inter(
                              color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                )
              else
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _riwayat.length,
                  itemBuilder: (_, i) =>
                      _PembayaranCard(pembayaran: _riwayat[i], index: i + 1),
                ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatRupiah(int val) {
    if (val >= 1000000) return 'Rp ${(val / 1000000).toStringAsFixed(1)}jt';
    if (val >= 1000) return 'Rp ${(val / 1000).toStringAsFixed(0)}rb';
    return 'Rp $val';
  }
}

// ─── Kartu satu transaksi ─────────────────────────────────────────────────────
class _PembayaranCard extends StatelessWidget {
  final PembayaranModel pembayaran;
  final int index;
  const _PembayaranCard({required this.pembayaran, required this.index});

  Color get _statusColor {
    if (pembayaran.isVerified) return AppColors.lunas;
    if (pembayaran.isRejected) return AppColors.danger;
    return AppColors.pending;
  }

  String get _statusLabel {
    if (pembayaran.isVerified) return '✅ Verified';
    if (pembayaran.isRejected) return '❌ Ditolak';
    return '⏳ Menunggu';
  }

  String get _metodeIcon {
    switch (pembayaran.metodePembayaran) {
      case 'QRIS':
        return '📱';
      case 'TUNAI':
        return '💵';
      default:
        return '🏦';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _statusColor.withOpacity(0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Transaksi #$index',
                style: GoogleFonts.spaceGrotesk(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 14),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: _statusColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(20),
                  border:
                      Border.all(color: _statusColor.withOpacity(0.4)),
                ),
                child: Text(
                  _statusLabel,
                  style: GoogleFonts.inter(
                      color: _statusColor,
                      fontSize: 11,
                      fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Jumlah
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '$_metodeIcon ${pembayaran.metodePembayaran}',
                style: GoogleFonts.inter(
                    color: AppColors.textSecondary, fontSize: 13),
              ),
              Text(
                pembayaran.formattedJumlah,
                style: GoogleFonts.spaceGrotesk(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                    fontSize: 16),
              ),
            ],
          ),
          const SizedBox(height: 6),
          // Tanggal
          Row(
            children: [
              const Icon(Icons.schedule,
                  size: 13, color: AppColors.textSecondary),
              const SizedBox(width: 6),
              Text(
                pembayaran.formattedTanggal,
                style: GoogleFonts.inter(
                    color: AppColors.textSecondary, fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─── Helpers ──────────────────────────────────────────────────────────────────
class _BookingInfoRow extends StatelessWidget {
  final IconData icon;
  final String value;
  const _BookingInfoRow(this.icon, this.value);

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 14, color: AppColors.textSecondary),
        const SizedBox(width: 6),
        Text(value,
            style: GoogleFonts.inter(
                color: AppColors.textSecondary, fontSize: 13)),
      ],
    );
  }
}

class _FinancialRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  const _FinancialRow(this.label, this.value, {this.valueColor});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: GoogleFonts.inter(
                color: AppColors.textSecondary, fontSize: 13)),
        Text(value,
            style: GoogleFonts.spaceGrotesk(
                color: valueColor ?? AppColors.textPrimary,
                fontWeight: FontWeight.w700,
                fontSize: 14)),
      ],
    );
  }
}