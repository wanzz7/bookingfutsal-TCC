import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../utils/app_theme.dart';
import '../widgets/widgets.dart';
import 'main_shell.dart';

class PaymentScreen extends StatefulWidget {
  final BookingModel booking;
  final LapanganModel lapangan;

  const PaymentScreen({
    super.key,
    required this.booking,
    required this.lapangan,
  });

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  final _api = ApiService();
  final _dpCtrl = TextEditingController();
  String _selectedMetode = 'TRANSFER';
  bool _isLoading = false;

  int get _dp50 => (widget.booking.totalHarga * 0.5).toInt();
  int get _dp30 => (widget.booking.totalHarga * 0.3).toInt();

  String _formatRupiah(int val) {
    if (val >= 1000000) return 'Rp ${(val / 1000000).toStringAsFixed(1)}jt';
    if (val >= 1000) return 'Rp ${(val / 1000).toStringAsFixed(0)}rb';
    return 'Rp $val';
  }

  Future<void> _confirmPayment() async {
    if (_dpCtrl.text.isEmpty) {
      _showSnack('Masukkan jumlah DP', isError: true);
      return;
    }

    final jumlahDp = int.tryParse(_dpCtrl.text.replaceAll('.', ''));
    if (jumlahDp == null || jumlahDp <= 0) {
      _showSnack('Jumlah DP tidak valid', isError: true);
      return;
    }
    if (jumlahDp > widget.booking.totalHarga) {
      _showSnack('DP tidak boleh melebihi total harga', isError: true);
      return;
    }

    setState(() => _isLoading = true);
    try {
      await _api.confirmPaymentDp(
        bookingId: widget.booking.id,
        jumlahDp: jumlahDp,
        metodePembayaran: _selectedMetode,
      );
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showSuccessDialog(jumlahDp);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showSnack(e.toString(), isError: true);
    }
  }

  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: isError ? AppColors.danger : AppColors.primary,
    ));
  }

  void _showSuccessDialog(int jumlahDp) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => Dialog(
        backgroundColor: AppColors.surfaceCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: const BoxDecoration(
                    color: Color(0x2600C853), shape: BoxShape.circle),
                child: const Icon(Icons.check_circle,
                    color: AppColors.primary, size: 48),
              ),
              const SizedBox(height: 20),
              Text(
                'DP Terkonfirmasi!',
                style: GoogleFonts.spaceGrotesk(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 22),
              ),
              const SizedBox(height: 8),
              Text(
                'DP ${_formatRupiah(jumlahDp)} via $_selectedMetode\ntelah tercatat. Booking kamu sudah aman!',
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                    color: AppColors.textSecondary, fontSize: 13),
              ),
              const SizedBox(height: 8),
              Text(
                'Sisa pembayaran dilunasi saat tiba di lapangan.',
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                    fontStyle: FontStyle.italic),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(builder: (_) => const MainShell()),
                    (r) => false,
                  ),
                  child: const Text('Kembali ke Beranda'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        title: const Text('Bayar DP'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Ringkasan Booking
                Container(
                  padding: const EdgeInsets.all(20),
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
                            'Ringkasan Booking',
                            style: GoogleFonts.spaceGrotesk(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w700,
                                fontSize: 16),
                          ),
                          StatusBadge(widget.booking.statusPembayaran),
                        ],
                      ),
                      const SizedBox(height: 16),
                      _InfoRow('Lapangan', widget.lapangan.namaLapangan),
                      _InfoRow('Tanggal', widget.booking.tanggal),
                      _InfoRow('Jam', widget.booking.formattedJam),
                      const Divider(
                          color: AppColors.surfaceBorder, height: 24),
                      _InfoRow('Total', widget.booking.formattedHarga,
                          highlight: true),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // ── Peringatan 15 menit
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.warning.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    border:
                        Border.all(color: AppColors.warning.withOpacity(0.3)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.timer_outlined,
                          color: AppColors.warning, size: 20),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Bayar DP dalam 15 menit! Slot akan otomatis dibatalkan jika tidak ada konfirmasi.',
                          style: GoogleFonts.inter(
                              color: AppColors.warning, fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // ── Jumlah DP
                Text(
                  'Jumlah DP',
                  style: GoogleFonts.spaceGrotesk(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _DpChip(
                      label: '30% — ${_formatRupiah(_dp30)}',
                      onTap: () =>
                          setState(() => _dpCtrl.text = _dp30.toString()),
                    ),
                    const SizedBox(width: 8),
                    _DpChip(
                      label: '50% — ${_formatRupiah(_dp50)}',
                      onTap: () =>
                          setState(() => _dpCtrl.text = _dp50.toString()),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _dpCtrl,
                  keyboardType: TextInputType.number,
                  style: GoogleFonts.jetBrainsMono(
                      color: AppColors.textPrimary),
                  decoration: const InputDecoration(
                    labelText: 'Jumlah DP (Rp)',
                    prefixIcon:
                        Icon(Icons.money, color: AppColors.textSecondary),
                  ),
                ),

                const SizedBox(height: 24),

                // ── Metode Pembayaran
                Text(
                  'Metode Pembayaran',
                  style: GoogleFonts.spaceGrotesk(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                Row(
                  children: ['TRANSFER', 'QRIS', 'TUNAI'].map((metode) {
                    final selected = _selectedMetode == metode;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: GestureDetector(
                        onTap: () =>
                            setState(() => _selectedMetode = metode),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 10),
                          decoration: BoxDecoration(
                            color: selected
                                ? AppColors.primary.withOpacity(0.15)
                                : AppColors.surfaceCard,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: selected
                                  ? AppColors.primary
                                  : AppColors.surfaceBorder,
                              width: selected ? 2 : 1,
                            ),
                          ),
                          child: Text(
                            metode,
                            style: GoogleFonts.spaceGrotesk(
                              color: selected
                                  ? AppColors.primary
                                  : AppColors.textSecondary,
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),

                const SizedBox(height: 32),

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _confirmPayment,
                    child: const Text('Konfirmasi Pembayaran DP'),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
          if (_isLoading)
            const LoadingOverlay(message: 'Mengkonfirmasi pembayaran...'),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final bool highlight;
  const _InfoRow(this.label, this.value, {this.highlight = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: GoogleFonts.inter(
                  color: AppColors.textSecondary, fontSize: 13)),
          Text(
            value,
            style: GoogleFonts.spaceGrotesk(
              color: highlight ? AppColors.primary : AppColors.textPrimary,
              fontWeight:
                  highlight ? FontWeight.w700 : FontWeight.w500,
              fontSize: highlight ? 16 : 13,
            ),
          ),
        ],
      ),
    );
  }
}

class _DpChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _DpChip({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.info.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.info.withOpacity(0.3)),
        ),
        child: Text(label,
            style: GoogleFonts.inter(
                color: AppColors.info,
                fontSize: 12,
                fontWeight: FontWeight.w600)),
      ),
    );
  }
}