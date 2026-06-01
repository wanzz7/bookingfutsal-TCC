import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../services/auth_provider.dart';
import '../utils/app_theme.dart';
import '../widgets/widgets.dart';
import 'payment_screen.dart';
import 'riwayat_pembayaran_screen.dart';
import 'review_screen.dart';

class MyBookingsScreen extends StatefulWidget {
  const MyBookingsScreen({super.key});

  @override
  State<MyBookingsScreen> createState() => _MyBookingsScreenState();
}

class _MyBookingsScreenState extends State<MyBookingsScreen>
    with SingleTickerProviderStateMixin {
  final _api = ApiService();
  List<BookingModel> _bookings = [];
  bool _isLoading = true;
  late TabController _tab;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 4, vsync: this);
    _load();
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final user = context.read<AuthProvider>().user;
    if (user == null) return;
    setState(() => _isLoading = true);
    try {
      final data = await _api.getMyBookings(user.id);
      setState(() {
        _bookings = data;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  List<BookingModel> _filtered(String status) =>
      _bookings.where((b) => b.statusPembayaran == status).toList();

  void _onTap(BookingModel b) {
    if (b.isPending && b.lapangan != null) {
      // PENDING → bayar DP
      Navigator.push(context,
        MaterialPageRoute(builder: (_) => PaymentScreen(booking: b, lapangan: b.lapangan!)),
      ).then((_) => _load());
    } else if (b.isPaidDp) {
      // PAID_DP → lihat riwayat pembayaran
      Navigator.push(context,
        MaterialPageRoute(builder: (_) => RiwayatPembayaranScreen(booking: b)),
      );
    } else if (b.isLunas) {
      // LUNAS → pilih: lihat riwayat atau tulis review
      _showLunasOptions(b);
    }
    // CANCELLED → tidak ada aksi
  }

  void _showLunasOptions(BookingModel b) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              b.lapangan?.namaLapangan ?? 'Booking #${b.id}',
              style: GoogleFonts.spaceGrotesk(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                  fontSize: 16),
            ),
            Text(
              '${b.tanggal}  •  ${b.formattedJam}',
              style: GoogleFonts.inter(
                  color: AppColors.textSecondary, fontSize: 12),
            ),
            const SizedBox(height: 20),
            // Riwayat pembayaran
            ListTile(
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context,
                  MaterialPageRoute(builder: (_) => RiwayatPembayaranScreen(booking: b)));
              },
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.info.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.receipt_long, color: AppColors.info, size: 20),
              ),
              title: Text('Riwayat Pembayaran',
                  style: GoogleFonts.spaceGrotesk(
                      color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
              subtitle: Text('Lihat detail transaksi',
                  style: GoogleFonts.inter(color: AppColors.textSecondary, fontSize: 12)),
              trailing: const Icon(Icons.chevron_right, color: AppColors.textSecondary),
              contentPadding: EdgeInsets.zero,
            ),
            const Divider(color: AppColors.surfaceBorder),
            // Tulis review
            ListTile(
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context,
                  MaterialPageRoute(builder: (_) => TulisReviewScreen(booking: b)));
              },
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFC107).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.star_rounded,
                    color: Color(0xFFFFC107), size: 20),
              ),
              title: Text('Tulis Review',
                  style: GoogleFonts.spaceGrotesk(
                      color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
              subtitle: Text('Bagikan pengalamanmu',
                  style: GoogleFonts.inter(color: AppColors.textSecondary, fontSize: 12)),
              trailing: const Icon(Icons.chevron_right, color: AppColors.textSecondary),
              contentPadding: EdgeInsets.zero,
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        title: const Text('Booking Saya'),
        bottom: TabBar(
          controller: _tab,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textSecondary,
          indicatorColor: AppColors.primary,
          labelStyle: GoogleFonts.spaceGrotesk(
              fontWeight: FontWeight.w600, fontSize: 12),
          tabs: [
            _TabItem('Pending', _filtered('PENDING').length),
            _TabItem('DP Lunas', _filtered('PAID_DP').length),
            _TabItem('Lunas', _filtered('LUNAS').length),
            _TabItem('Batal', _filtered('CANCELLED').length),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(
              child:
                  CircularProgressIndicator(color: AppColors.primary))
          : RefreshIndicator(
              onRefresh: _load,
              color: AppColors.primary,
              backgroundColor: AppColors.surfaceCard,
              child: TabBarView(
                controller: _tab,
                children: [
                  _BookingList(
                    bookings: _filtered('PENDING'),
                    onTap: _onTap,
                    emptyMessage: 'Tidak ada booking pending',
                    tapHint: 'Tap untuk bayar DP',
                  ),
                  _BookingList(
                    bookings: _filtered('PAID_DP'),
                    onTap: _onTap,
                    emptyMessage: 'Belum ada booking yang DP',
                    tapHint: 'Tap untuk lihat riwayat pembayaran',
                  ),
                  _BookingList(
                    bookings: _filtered('LUNAS'),
                    onTap: _onTap,
                    emptyMessage: 'Belum ada booking yang lunas',
                    tapHint: 'Tap untuk lihat riwayat pembayaran',
                  ),
                  _BookingList(
                    bookings: _filtered('CANCELLED'),
                    onTap: _onTap,
                    emptyMessage: 'Tidak ada booking yang dibatalkan',
                  ),
                ],
              ),
            ),
    );
  }
}

// ─── Tab dengan badge jumlah ──────────────────────────────────────────────────
class _TabItem extends StatelessWidget {
  final String label;
  final int count;
  const _TabItem(this.label, this.count);

  @override
  Widget build(BuildContext context) {
    return Tab(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label),
          if (count > 0) ...[
            const SizedBox(width: 4),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$count',
                style: GoogleFonts.inter(
                    color: Colors.black,
                    fontSize: 9,
                    fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ─── List booking ─────────────────────────────────────────────────────────────
class _BookingList extends StatelessWidget {
  final List<BookingModel> bookings;
  final void Function(BookingModel) onTap;
  final String emptyMessage;
  final String? tapHint;

  const _BookingList({
    required this.bookings,
    required this.onTap,
    required this.emptyMessage,
    this.tapHint,
  });

  @override
  Widget build(BuildContext context) {
    if (bookings.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.receipt_long,
                color: AppColors.textSecondary, size: 48),
            const SizedBox(height: 16),
            Text(emptyMessage,
                style:
                    GoogleFonts.inter(color: AppColors.textSecondary)),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      itemCount: bookings.length + (tapHint != null ? 1 : 0),
      itemBuilder: (_, i) {
        // Hint row di atas
        if (i == 0 && tapHint != null) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                const Icon(Icons.touch_app,
                    size: 13, color: AppColors.textSecondary),
                const SizedBox(width: 6),
                Text(
                  tapHint!,
                  style: GoogleFonts.inter(
                      color: AppColors.textSecondary,
                      fontSize: 11,
                      fontStyle: FontStyle.italic),
                ),
              ],
            ),
          );
        }
        final idx = tapHint != null ? i - 1 : i;
        return BookingCard(
          booking: bookings[idx],
          onTap: () => onTap(bookings[idx]),
        );
      },
    );
  }
}