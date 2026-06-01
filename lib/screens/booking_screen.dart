import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:intl/intl.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../services/auth_provider.dart';
import '../utils/app_theme.dart';
import '../widgets/widgets.dart';
import 'payment_screen.dart';

class BookingScreen extends StatefulWidget {
  final LapanganModel lapangan;
  const BookingScreen({super.key, required this.lapangan});

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  final _api = ApiService();

  DateTime _focusedDay = DateTime.now();
  DateTime _selectedDay = DateTime.now();
  List<BookingModel> _bookedSlots = [];
  bool _loadingSlots = false;

  // Hanya menyimpan satu jam yang dipilih (index ke jamSlots)
  int? _selectedIdx;

  @override
  void initState() {
    super.initState();
    _loadSlots(_selectedDay);
  }

  Future<void> _loadSlots(DateTime day) async {
    setState(() => _loadingSlots = true);
    try {
      final tanggal = DateFormat('yyyy-MM-dd').format(day);
      final result = await _api.checkAvailability(
        lapanganId: widget.lapangan.id,
        tanggal: tanggal,
      );
      setState(() {
        _bookedSlots = result;
        _loadingSlots = false;
        _selectedIdx = null;
      });
    } catch (e) {
      setState(() => _loadingSlots = false);
    }
  }

  /// Cek apakah jam pada index [i] sudah dipesan.
  /// Slot ke-i mewakili jam jamSlots[i] s/d jamSlots[i+1]
  bool _isSlotBooked(int i) {
    final jams = AppConstants.jamSlots;
    if (i >= jams.length - 1) return true; // index terakhir bukan slot valid
    final slotStart = _timeToMinutes(jams[i]);
    final slotEnd = _timeToMinutes(jams[i + 1]);

    // Debug: uncomment untuk melihat data dari backend
    // debugPrint('Slot $i (${jams[i]}–${jams[i+1]}): ${_bookedSlots.length} bookings');

    for (final b in _bookedSlots) {
      // Skip semua status yang tidak memblokir slot
      final status = b.statusPembayaran.toUpperCase();
      if (status == 'CANCELLED' || status == 'REJECTED' || status == 'EXPIRED') continue;

      // Aman handle format "HH:MM" maupun "HH:MM:SS"
      final rawStart = b.jamMulai.length >= 5 ? b.jamMulai.substring(0, 5) : b.jamMulai;
      final rawEnd   = b.jamSelesai.length >= 5 ? b.jamSelesai.substring(0, 5) : b.jamSelesai;
      final bStart = _timeToMinutes(rawStart);
      final bEnd   = _timeToMinutes(rawEnd);

      // Overlap KETAT: slot 11:00–12:00 vs booking 10:00–11:00
      // slotStart(660) < bEnd(660) => FALSE => tidak overlap (benar!)
      if (slotStart < bEnd && slotEnd > bStart) return true;
    }
    return false;
  }

  int _timeToMinutes(String t) {
    final parts = t.split(':');
    return int.parse(parts[0]) * 60 + int.parse(parts[1]);
  }

  // Jumlah slot yang bisa dipilih (exclude jam terakhir karena hanya penanda akhir)
  int get _slotCount => AppConstants.jamSlots.length - 1;

  void _onSlotTap(int idx) {
    if (_isSlotBooked(idx)) return; // sudah dipesan, abaikan tap
    setState(() {
      _selectedIdx = (_selectedIdx == idx) ? null : idx; // toggle
    });
  }

  int get _totalHarga => widget.lapangan.hargaPerJam; // 1 jam = 1x harga

  String _formatRupiah(int val) {
    if (val >= 1000000) return 'Rp ${(val / 1000000).toStringAsFixed(1)}jt';
    if (val >= 1000) return 'Rp ${(val / 1000).toStringAsFixed(0)}rb';
    return 'Rp $val';
  }

  Future<void> _lanjutBooking() async {
    if (_selectedIdx == null) return;
    final user = context.read<AuthProvider>().user;
    if (user == null) return;

    final jams = AppConstants.jamSlots;
    final jamMulai = jams[_selectedIdx!];
    final jamSelesai = jams[_selectedIdx! + 1];
    final tanggal = DateFormat('yyyy-MM-dd').format(_selectedDay);

    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => const Center(
          child: LoadingOverlay(message: 'Membuat booking...'),
        ),
      );
      final booking = await _api.createBooking(
        userId: user.id,
        lapanganId: widget.lapangan.id,
        tanggal: tanggal,
        jamMulai: '$jamMulai:00',
        jamSelesai: '$jamSelesai:00',
        totalHarga: _totalHarga,
      );
      if (!mounted) return;
      Navigator.pop(context); // tutup loading

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => PaymentScreen(
            booking: booking,
            lapangan: widget.lapangan,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context); // tutup loading
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final jams = AppConstants.jamSlots;

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        title: Text(widget.lapangan.namaLapangan),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Info Lapangan
                  Container(
                    margin: const EdgeInsets.all(16),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceCard,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.surfaceBorder),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.sports_soccer,
                              color: AppColors.primary, size: 24),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(widget.lapangan.namaLapangan,
                                  style: GoogleFonts.spaceGrotesk(
                                      color: AppColors.textPrimary,
                                      fontWeight: FontWeight.w700)),
                              if (widget.lapangan.jenisRumput != null)
                                Text('🌿 ${widget.lapangan.jenisRumput}',
                                    style: GoogleFonts.inter(
                                        color: AppColors.textSecondary,
                                        fontSize: 12)),
                            ],
                          ),
                        ),
                        Text(
                          '${widget.lapangan.formattedHarga}/jam',
                          style: GoogleFonts.spaceGrotesk(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),

                  // ── Kalender
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text('Pilih Tanggal',
                        style: GoogleFonts.spaceGrotesk(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                            fontSize: 16)),
                  ),
                  const SizedBox(height: 8),
                  TableCalendar(
                    firstDay: DateTime.now(),
                    lastDay: DateTime.now().add(const Duration(days: 60)),
                    focusedDay: _focusedDay,
                    selectedDayPredicate: (d) => isSameDay(d, _selectedDay),
                    onDaySelected: (selected, focused) {
                      setState(() {
                        _selectedDay = selected;
                        _focusedDay = focused;
                      });
                      _loadSlots(selected);
                    },
                    calendarStyle: CalendarStyle(
                      todayDecoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(0.3),
                        shape: BoxShape.circle,
                      ),
                      selectedDecoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                      defaultTextStyle:
                          GoogleFonts.inter(color: AppColors.textPrimary),
                      weekendTextStyle:
                          GoogleFonts.inter(color: AppColors.textSecondary),
                      outsideTextStyle:
                          GoogleFonts.inter(color: AppColors.surfaceBorder),
                      disabledTextStyle:
                          GoogleFonts.inter(color: AppColors.surfaceBorder),
                    ),
                    headerStyle: HeaderStyle(
                      formatButtonVisible: false,
                      titleCentered: true,
                      titleTextStyle: GoogleFonts.spaceGrotesk(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w600),
                      leftChevronIcon: const Icon(Icons.chevron_left,
                          color: AppColors.textSecondary),
                      rightChevronIcon: const Icon(Icons.chevron_right,
                          color: AppColors.textSecondary),
                    ),
                    daysOfWeekStyle: DaysOfWeekStyle(
                      weekdayStyle: GoogleFonts.inter(
                          color: AppColors.textSecondary, fontSize: 12),
                      weekendStyle: GoogleFonts.inter(
                          color: AppColors.textSecondary, fontSize: 12),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // ── Pilih Jam
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SectionHeader(
                          title: 'Pilih Jam',
                          subtitle: 'Setiap slot = 1 jam. Tap untuk memilih.',
                        ),
                        const SizedBox(height: 12),

                        // Legend
                        Row(
                          children: [
                            _Legend(color: AppColors.primary, label: 'Dipilih'),
                            const SizedBox(width: 16),
                            _Legend(
                                color: AppColors.danger, label: 'Sudah Penuh'),
                          ],
                        ),
                        const SizedBox(height: 16),

                        if (_loadingSlots)
                          const Center(
                            child: CircularProgressIndicator(
                                color: AppColors.primary),
                          )
                        else
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: List.generate(_slotCount, (i) {
                              final isSelected = i == _selectedIdx;
                              final isBooked = _isSlotBooked(i);

                              Color bg, border, textColor;
                              if (isBooked) {
                                bg = AppColors.danger.withOpacity(0.1);
                                border = AppColors.danger.withOpacity(0.3);
                                textColor = AppColors.danger.withOpacity(0.5);
                              } else if (isSelected) {
                                bg = AppColors.primary.withOpacity(0.2);
                                border = AppColors.primary;
                                textColor = AppColors.primary;
                              } else {
                                bg = AppColors.surfaceCard;
                                border = AppColors.surfaceBorder;
                                textColor = AppColors.textPrimary;
                              }

                              return GestureDetector(
                                onTap: isBooked ? null : () => _onSlotTap(i),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 150),
                                  width: 72,
                                  padding: const EdgeInsets.symmetric(
                                      vertical: 10, horizontal: 6),
                                  decoration: BoxDecoration(
                                    color: bg,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(color: border),
                                  ),
                                  child: Column(
                                    children: [
                                      Text(
                                        jams[i],
                                        textAlign: TextAlign.center,
                                        style: GoogleFonts.jetBrainsMono(
                                          color: textColor,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      if (isBooked)
                                        Text('PENUH',
                                            style: GoogleFonts.inter(
                                                color: AppColors.danger
                                                    .withOpacity(0.6),
                                                fontSize: 8,
                                                fontWeight: FontWeight.w600))
                                      else if (isSelected)
                                        Text('DIPILIH',
                                            style: GoogleFonts.inter(
                                                color: AppColors.primary,
                                                fontSize: 8,
                                                fontWeight: FontWeight.w600))
                                      else
                                        Text('TERSEDIA',
                                            style: GoogleFonts.inter(
                                                color: AppColors.textSecondary
                                                    .withOpacity(0.5),
                                                fontSize: 8)),
                                    ],
                                  ),
                                ),
                              );
                            }),
                          ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 100),
                ],
              ),
            ),
          ),

          // ── Bottom Summary + CTA
          if (_selectedIdx != null)
            AnimatedSlide(
              offset: Offset.zero,
              duration: const Duration(milliseconds: 300),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                decoration: const BoxDecoration(
                  color: AppColors.surfaceCard,
                  border:
                      Border(top: BorderSide(color: AppColors.surfaceBorder)),
                ),
                child: SafeArea(
                  top: false,
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${jams[_selectedIdx!]} → ${jams[_selectedIdx! + 1]}',
                                style: GoogleFonts.jetBrainsMono(
                                    color: AppColors.textPrimary,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 16),
                              ),
                              Text(
                                '1 jam × ${widget.lapangan.formattedHarga}',
                                style: GoogleFonts.inter(
                                    color: AppColors.textSecondary,
                                    fontSize: 12),
                              ),
                            ],
                          ),
                          Text(
                            _formatRupiah(_totalHarga),
                            style: GoogleFonts.spaceGrotesk(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w800,
                              fontSize: 22,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _lanjutBooking,
                          child: const Text('Lanjut Bayar DP →'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  final Color color;
  final String label;
  const _Legend({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color.withOpacity(0.2),
            borderRadius: BorderRadius.circular(3),
            border: Border.all(color: color),
          ),
        ),
        const SizedBox(width: 4),
        Text(label,
            style: GoogleFonts.inter(
                color: AppColors.textSecondary, fontSize: 11)),
      ],
    );
  }
}
