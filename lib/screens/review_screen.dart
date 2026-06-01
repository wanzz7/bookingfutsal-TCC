import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../services/auth_provider.dart';
import '../utils/app_theme.dart';
import '../widgets/widgets.dart';

class TulisReviewScreen extends StatefulWidget {
  final BookingModel booking;

  const TulisReviewScreen({super.key, required this.booking});

  @override
  State<TulisReviewScreen> createState() => _TulisReviewScreenState();
}

class _TulisReviewScreenState extends State<TulisReviewScreen> {
  final _api = ApiService();
  final _komentarCtrl = TextEditingController();
  int _rating = 0;
  bool _isLoading = false;
  bool _sudahReview = false;
  bool _checkingReview = true;

  @override
  void initState() {
    super.initState();
    _checkSudahReview();
  }

  @override
  void dispose() {
    _komentarCtrl.dispose();
    super.dispose();
  }

  Future<void> _checkSudahReview() async {
    try {
      final sudah = await _api.hasReviewed(
        bookingId: widget.booking.id,
        lapanganId: widget.booking.lapanganId,
      );
      setState(() {
        _sudahReview = sudah;
        _checkingReview = false;
      });
    } catch (_) {
      setState(() => _checkingReview = false);
    }
  }

  Future<void> _submit() async {
    if (_rating == 0) {
      _showSnack('Pilih bintang rating dulu', isError: true);
      return;
    }

    final user = context.read<AuthProvider>().user;
    if (user == null) return;

    setState(() => _isLoading = true);
    try {
      await _api.createReview(
        bookingId: widget.booking.id,
        userId: user.id,
        lapanganId: widget.booking.lapanganId,
        rating: _rating,
        komentar: _komentarCtrl.text.trim().isEmpty
            ? null
            : _komentarCtrl.text.trim(),
      );
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showSuccessDialog();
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

  void _showSuccessDialog() {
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
                child: const Icon(Icons.star_rounded,
                    color: AppColors.primary, size: 48),
              ),
              const SizedBox(height: 20),
              Text('Review Terkirim!',
                  style: GoogleFonts.spaceGrotesk(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 22)),
              const SizedBox(height: 8),
              Text(
                'Terima kasih atas penilaianmu.\nReview kamu membantu pengguna lain!',
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                    color: AppColors.textSecondary, fontSize: 13),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context); // tutup dialog
                    Navigator.pop(context); // kembali ke my_bookings
                  },
                  child: const Text('Kembali'),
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
        title: const Text('Tulis Review'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Stack(
        children: [
          _checkingReview
              ? const Center(
                  child: CircularProgressIndicator(color: AppColors.primary))
              : _sudahReview
                  ? _SudahReviewView(booking: widget.booking)
                  : SingleChildScrollView(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // ── Info booking
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceCard,
                              borderRadius: BorderRadius.circular(12),
                              border:
                                  Border.all(color: AppColors.surfaceBorder),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Icon(Icons.sports_soccer,
                                      color: AppColors.primary, size: 24),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        widget.booking.lapangan
                                                ?.namaLapangan ??
                                            'Lapangan #${widget.booking.lapanganId}',
                                        style: GoogleFonts.spaceGrotesk(
                                            color: AppColors.textPrimary,
                                            fontWeight: FontWeight.w700),
                                      ),
                                      Text(
                                        '${widget.booking.tanggal}  •  ${widget.booking.formattedJam}',
                                        style: GoogleFonts.inter(
                                            color: AppColors.textSecondary,
                                            fontSize: 12),
                                      ),
                                    ],
                                  ),
                                ),
                                StatusBadge(widget.booking.statusPembayaran),
                              ],
                            ),
                          ),

                          const SizedBox(height: 28),

                          // ── Pilih Rating
                          Center(
                            child: Text(
                              'Bagaimana pengalamanmu?',
                              style: GoogleFonts.spaceGrotesk(
                                  color: AppColors.textPrimary,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 16),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Center(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: List.generate(5, (i) {
                                final star = i + 1;
                                return GestureDetector(
                                  onTap: () =>
                                      setState(() => _rating = star),
                                  child: AnimatedContainer(
                                    duration:
                                        const Duration(milliseconds: 150),
                                    padding: const EdgeInsets.all(6),
                                    child: Icon(
                                      star <= _rating
                                          ? Icons.star_rounded
                                          : Icons.star_outline_rounded,
                                      color: star <= _rating
                                          ? const Color(0xFFFFC107)
                                          : AppColors.surfaceBorder,
                                      size: 44,
                                    ),
                                  ),
                                );
                              }),
                            ),
                          ),
                          if (_rating > 0)
                            Center(
                              child: Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Text(
                                  _ratingLabel(_rating),
                                  style: GoogleFonts.spaceGrotesk(
                                      color: const Color(0xFFFFC107),
                                      fontWeight: FontWeight.w600,
                                      fontSize: 14),
                                ),
                              ),
                            ),

                          const SizedBox(height: 28),

                          // ── Komentar
                          Text(
                            'Komentar (opsional)',
                            style: GoogleFonts.spaceGrotesk(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _komentarCtrl,
                            maxLines: 4,
                            maxLength: 300,
                            style: GoogleFonts.inter(
                                color: AppColors.textPrimary),
                            decoration: const InputDecoration(
                              hintText:
                                  'Ceritakan pengalamanmu main di sini...',
                              alignLabelWithHint: true,
                            ),
                          ),

                          const SizedBox(height: 28),

                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: _isLoading ? null : _submit,
                              icon: const Icon(Icons.send_rounded, size: 18),
                              label: const Text('Kirim Review'),
                            ),
                          ),
                          const SizedBox(height: 24),
                        ],
                      ),
                    ),
          if (_isLoading)
            const LoadingOverlay(message: 'Mengirim review...'),
        ],
      ),
    );
  }

  String _ratingLabel(int r) {
    switch (r) {
      case 1: return '😞 Sangat Buruk';
      case 2: return '😕 Buruk';
      case 3: return '😐 Cukup';
      case 4: return '😊 Bagus';
      case 5: return '🤩 Sangat Bagus!';
      default: return '';
    }
  }
}

// ─── Tampilan kalau sudah pernah review ──────────────────────────────────────
class _SudahReviewView extends StatelessWidget {
  final BookingModel booking;
  const _SudahReviewView({required this.booking});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.check_circle_outline,
                color: AppColors.primary, size: 64),
            const SizedBox(height: 20),
            Text(
              'Sudah Direview',
              style: GoogleFonts.spaceGrotesk(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                  fontSize: 20),
            ),
            const SizedBox(height: 8),
            Text(
              'Kamu sudah memberikan review untuk booking ini.',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 28),
            OutlinedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Kembali'),
            ),
          ],
        ),
      ),
    );
  }
}