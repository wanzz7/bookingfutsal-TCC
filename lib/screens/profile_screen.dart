import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../services/api_service.dart';
import '../services/auth_provider.dart';
import '../utils/app_theme.dart';
import '../screens/login_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _isEditing = false;
  bool _isSaving = false;

  // Data diri
  late TextEditingController _usernameCtrl;
  late TextEditingController _emailCtrl;
  late TextEditingController _hpCtrl;

  // Password
  final _oldPassCtrl = TextEditingController();
  final _newPassCtrl = TextEditingController();
  final _confirmPassCtrl = TextEditingController();
  bool _obscureOld = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;
  bool _changePassword = false;

  final _api = ApiService();

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthProvider>().user;
    _usernameCtrl = TextEditingController(text: user?.username ?? '');
    _emailCtrl = TextEditingController(text: user?.email ?? '');
    _hpCtrl = TextEditingController(text: user?.nomorHp ?? '');
  }

  @override
  void dispose() {
    _usernameCtrl.dispose();
    _emailCtrl.dispose();
    _hpCtrl.dispose();
    _oldPassCtrl.dispose();
    _newPassCtrl.dispose();
    _confirmPassCtrl.dispose();
    super.dispose();
  }

  void _startEdit() {
    final user = context.read<AuthProvider>().user;
    _usernameCtrl.text = user?.username ?? '';
    _emailCtrl.text = user?.email ?? '';
    _hpCtrl.text = user?.nomorHp ?? '';
    _oldPassCtrl.clear();
    _newPassCtrl.clear();
    _confirmPassCtrl.clear();
    setState(() {
      _isEditing = true;
      _changePassword = false;
    });
  }

  void _cancelEdit() {
    setState(() {
      _isEditing = false;
      _changePassword = false;
    });
  }

  Future<void> _saveEdit() async {
    final user = context.read<AuthProvider>().user;
    if (user == null) return;

    if (_usernameCtrl.text.trim().isEmpty || _emailCtrl.text.trim().isEmpty) {
      _showSnack('Username dan email tidak boleh kosong', isError: true);
      return;
    }

    // Validasi password jika diisi
    if (_changePassword) {
      if (_oldPassCtrl.text.isEmpty) {
        _showSnack('Masukkan password lama', isError: true);
        return;
      }
      if (_newPassCtrl.text.length < 6) {
        _showSnack('Password baru minimal 6 karakter', isError: true);
        return;
      }
      if (_newPassCtrl.text != _confirmPassCtrl.text) {
        _showSnack('Konfirmasi password tidak cocok', isError: true);
        return;
      }
    }

    setState(() => _isSaving = true);
    try {
      final payload = {
        'username': _usernameCtrl.text.trim(),
        'email': _emailCtrl.text.trim(),
        'nomor_hp': _hpCtrl.text.trim().isEmpty ? null : _hpCtrl.text.trim(),
        if (_changePassword) ...{
          'old_password': _oldPassCtrl.text,
          'new_password': _newPassCtrl.text,
        },
      };

      final updated = await _api.updateUser(user.id, payload);

      if (!mounted) return;
      // ignore: use_build_context_synchronously
      context.read<AuthProvider>().updateLocalUser(updated);

      setState(() {
        _isEditing = false;
        _isSaving = false;
        _changePassword = false;
      });

      _showSnack(_changePassword
          ? 'Profil & password berhasil diperbarui ✅'
          : 'Profil berhasil diperbarui ✅');
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      _showSnack(e.toString(), isError: true);
    }
  }

  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: isError ? AppColors.danger : AppColors.primary,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        title: const Text('Profil Saya'),
        actions: [
          if (!_isEditing)
            TextButton.icon(
              onPressed: _startEdit,
              icon: const Icon(Icons.edit_outlined,
                  color: AppColors.primary, size: 18),
              label: Text('Edit',
                  style: GoogleFonts.spaceGrotesk(
                      color: AppColors.primary, fontWeight: FontWeight.w600)),
            ),
          if (_isEditing) ...[
            TextButton(
              onPressed: _isSaving ? null : _cancelEdit,
              child: Text('Batal',
                  style: GoogleFonts.spaceGrotesk(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600)),
            ),
            TextButton(
              onPressed: _isSaving ? null : _saveEdit,
              child: _isSaving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: AppColors.primary),
                    )
                  : Text('Simpan',
                      style: GoogleFonts.spaceGrotesk(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700)),
            ),
          ],
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // ── Avatar Card
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.surfaceCard,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: _isEditing
                      ? AppColors.primary.withOpacity(0.5)
                      : AppColors.surfaceBorder,
                  width: _isEditing ? 1.5 : 1,
                ),
              ),
              child: Column(
                children: [
                  Stack(
                    children: [
                      Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          color: AppColors.primary.withOpacity(0.15),
                          shape: BoxShape.circle,
                          border: Border.all(
                              color: AppColors.primary.withOpacity(0.5),
                              width: 2),
                        ),
                        child: Center(
                          child: Text(
                            ((_isEditing
                                        ? _usernameCtrl.text
                                        : user?.username ?? 'U')
                                    .isNotEmpty
                                ? (_isEditing
                                    ? _usernameCtrl.text
                                    : user?.username ?? 'U')[0]
                                : 'U')
                                .toUpperCase(),
                            style: GoogleFonts.spaceGrotesk(
                              color: AppColors.primary,
                              fontSize: 32,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      if (_isEditing)
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: const BoxDecoration(
                                color: AppColors.primary,
                                shape: BoxShape.circle),
                            child: const Icon(Icons.edit,
                                size: 12, color: Colors.black),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (!_isEditing) ...[
                    Text(user?.username ?? '-',
                        style: GoogleFonts.spaceGrotesk(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                            fontSize: 20)),
                    const SizedBox(height: 4),
                    Text(user?.email ?? '-',
                        style: GoogleFonts.inter(
                            color: AppColors.textSecondary, fontSize: 13)),
                  ] else
                    Text('Mode Edit Aktif',
                        style: GoogleFonts.inter(
                            color: AppColors.primary,
                            fontSize: 12,
                            fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                          color: AppColors.primary.withOpacity(0.3)),
                    ),
                    child: Text('⚽ Penyewa',
                        style: GoogleFonts.inter(
                            color: AppColors.primary,
                            fontSize: 12,
                            fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // ── Form / Info
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: _isEditing
                  ? _EditForm(
                      key: const ValueKey('edit'),
                      usernameCtrl: _usernameCtrl,
                      emailCtrl: _emailCtrl,
                      hpCtrl: _hpCtrl,
                    )
                  : _InfoCard(
                      key: const ValueKey('view'),
                      nomorHp: user?.nomorHp,
                      email: user?.email,
                    ),
            ),

            // ── Seksi Ganti Password (hanya saat edit)
            if (_isEditing) ...[
              const SizedBox(height: 12),
              _PasswordSection(
                changePassword: _changePassword,
                onToggle: (val) => setState(() {
                  _changePassword = val;
                  if (!val) {
                    _oldPassCtrl.clear();
                    _newPassCtrl.clear();
                    _confirmPassCtrl.clear();
                  }
                }),
                oldPassCtrl: _oldPassCtrl,
                newPassCtrl: _newPassCtrl,
                confirmPassCtrl: _confirmPassCtrl,
                obscureOld: _obscureOld,
                obscureNew: _obscureNew,
                obscureConfirm: _obscureConfirm,
                onToggleOld: () =>
                    setState(() => _obscureOld = !_obscureOld),
                onToggleNew: () =>
                    setState(() => _obscureNew = !_obscureNew),
                onToggleConfirm: () =>
                    setState(() => _obscureConfirm = !_obscureConfirm),
              ),
            ],

            const SizedBox(height: 32),

            // ── Logout
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _isEditing
                    ? null
                    : () async {
                        await auth.logout();
                        if (!mounted) return;
                        Navigator.pushAndRemoveUntil(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const LoginScreen()),
                          (r) => false,
                        );
                      },
                icon: const Icon(Icons.logout, color: AppColors.danger),
                label: Text('Keluar',
                    style: GoogleFonts.spaceGrotesk(
                        color: AppColors.danger,
                        fontWeight: FontWeight.w600)),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(
                      color: _isEditing
                          ? AppColors.danger.withOpacity(0.3)
                          : AppColors.danger),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8)),
                ),
              ),
            ),

            const SizedBox(height: 40),
            Text('Futsal Booking App v1.0.0',
                style: GoogleFonts.jetBrainsMono(
                    color: AppColors.surfaceBorder, fontSize: 11)),
          ],
        ),
      ),
    );
  }
}

// ─── Info View ────────────────────────────────────────────────────────────────
class _InfoCard extends StatelessWidget {
  final String? nomorHp;
  final String? email;
  const _InfoCard({super.key, this.nomorHp, this.email});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.surfaceBorder),
      ),
      child: Column(
        children: [
          _InfoTile(
            icon: Icons.phone_outlined,
            label: 'No. HP',
            value: (nomorHp?.isNotEmpty == true) ? nomorHp! : 'Belum diisi',
            isEmpty: nomorHp == null || nomorHp!.isEmpty,
          ),
          const Divider(color: AppColors.surfaceBorder, height: 20),
          _InfoTile(
            icon: Icons.email_outlined,
            label: 'Email',
            value: email ?? '-',
          ),
          const Divider(color: AppColors.surfaceBorder, height: 20),
          _InfoTile(
            icon: Icons.lock_outline,
            label: 'Password',
            value: '••••••••',
          ),
        ],
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool isEmpty;
  const _InfoTile(
      {required this.icon,
      required this.label,
      required this.value,
      this.isEmpty = false});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: AppColors.textSecondary, size: 20),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: GoogleFonts.inter(
                      color: AppColors.textSecondary, fontSize: 11)),
              Text(value,
                  style: GoogleFonts.inter(
                    color: isEmpty
                        ? AppColors.textSecondary
                        : AppColors.textPrimary,
                    fontStyle:
                        isEmpty ? FontStyle.italic : FontStyle.normal,
                  )),
            ],
          ),
        ),
      ],
    );
  }
}

// ─── Edit Data Diri ───────────────────────────────────────────────────────────
class _EditForm extends StatelessWidget {
  final TextEditingController usernameCtrl;
  final TextEditingController emailCtrl;
  final TextEditingController hpCtrl;
  const _EditForm(
      {super.key,
      required this.usernameCtrl,
      required this.emailCtrl,
      required this.hpCtrl});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.primary.withOpacity(0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Icon(Icons.edit_note, color: AppColors.primary, size: 18),
            const SizedBox(width: 8),
            Text('Edit Data Diri',
                style: GoogleFonts.spaceGrotesk(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                    fontSize: 14)),
          ]),
          const SizedBox(height: 16),
          TextField(
            controller: usernameCtrl,
            style: GoogleFonts.inter(color: AppColors.textPrimary),
            decoration: const InputDecoration(
              labelText: 'Username',
              prefixIcon: Icon(Icons.person_outline,
                  color: AppColors.textSecondary, size: 20),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: emailCtrl,
            keyboardType: TextInputType.emailAddress,
            style: GoogleFonts.inter(color: AppColors.textPrimary),
            decoration: const InputDecoration(
              labelText: 'Email',
              prefixIcon: Icon(Icons.email_outlined,
                  color: AppColors.textSecondary, size: 20),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: hpCtrl,
            keyboardType: TextInputType.phone,
            style: GoogleFonts.inter(color: AppColors.textPrimary),
            decoration: const InputDecoration(
              labelText: 'No. HP (opsional)',
              prefixIcon: Icon(Icons.phone_outlined,
                  color: AppColors.textSecondary, size: 20),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Ganti Password ───────────────────────────────────────────────────────────
class _PasswordSection extends StatelessWidget {
  final bool changePassword;
  final ValueChanged<bool> onToggle;
  final TextEditingController oldPassCtrl;
  final TextEditingController newPassCtrl;
  final TextEditingController confirmPassCtrl;
  final bool obscureOld;
  final bool obscureNew;
  final bool obscureConfirm;
  final VoidCallback onToggleOld;
  final VoidCallback onToggleNew;
  final VoidCallback onToggleConfirm;

  const _PasswordSection({
    required this.changePassword,
    required this.onToggle,
    required this.oldPassCtrl,
    required this.newPassCtrl,
    required this.confirmPassCtrl,
    required this.obscureOld,
    required this.obscureNew,
    required this.obscureConfirm,
    required this.onToggleOld,
    required this.onToggleNew,
    required this.onToggleConfirm,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: changePassword
              ? AppColors.warning.withOpacity(0.5)
              : AppColors.surfaceBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Toggle header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(children: [
                Icon(Icons.lock_outline,
                    color: changePassword
                        ? AppColors.warning
                        : AppColors.textSecondary,
                    size: 18),
                const SizedBox(width: 8),
                Text('Ganti Password',
                    style: GoogleFonts.spaceGrotesk(
                      color: changePassword
                          ? AppColors.warning
                          : AppColors.textSecondary,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    )),
              ]),
              Switch(
                value: changePassword,
                onChanged: onToggle,
                activeColor: AppColors.warning,
                inactiveTrackColor: AppColors.surfaceBorder,
              ),
            ],
          ),

          // Form fields (animasi muncul/hilang)
          AnimatedCrossFade(
            duration: const Duration(milliseconds: 250),
            crossFadeState: changePassword
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            firstChild: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'Aktifkan toggle untuk mengubah password.',
                style: GoogleFonts.inter(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                    fontStyle: FontStyle.italic),
              ),
            ),
            secondChild: Column(
              children: [
                const SizedBox(height: 16),
                // Info warning
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.warning.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                        color: AppColors.warning.withOpacity(0.3)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.info_outline,
                          color: AppColors.warning, size: 16),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Kamu akan diminta login ulang setelah ganti password.',
                          style: GoogleFonts.inter(
                              color: AppColors.warning, fontSize: 11),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                // Password lama
                TextField(
                  controller: oldPassCtrl,
                  obscureText: obscureOld,
                  style: GoogleFonts.inter(color: AppColors.textPrimary),
                  decoration: InputDecoration(
                    labelText: 'Password Lama',
                    prefixIcon: const Icon(Icons.lock_outline,
                        color: AppColors.textSecondary, size: 20),
                    suffixIcon: IconButton(
                      icon: Icon(
                          obscureOld
                              ? Icons.visibility_off
                              : Icons.visibility,
                          color: AppColors.textSecondary,
                          size: 18),
                      onPressed: onToggleOld,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                // Password baru
                TextField(
                  controller: newPassCtrl,
                  obscureText: obscureNew,
                  style: GoogleFonts.inter(color: AppColors.textPrimary),
                  decoration: InputDecoration(
                    labelText: 'Password Baru',
                    hintText: 'Minimal 6 karakter',
                    prefixIcon: const Icon(Icons.lock_reset,
                        color: AppColors.textSecondary, size: 20),
                    suffixIcon: IconButton(
                      icon: Icon(
                          obscureNew
                              ? Icons.visibility_off
                              : Icons.visibility,
                          color: AppColors.textSecondary,
                          size: 18),
                      onPressed: onToggleNew,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                // Konfirmasi password baru
                TextField(
                  controller: confirmPassCtrl,
                  obscureText: obscureConfirm,
                  style: GoogleFonts.inter(color: AppColors.textPrimary),
                  decoration: InputDecoration(
                    labelText: 'Konfirmasi Password Baru',
                    prefixIcon: const Icon(Icons.lock_clock_outlined,
                        color: AppColors.textSecondary, size: 20),
                    suffixIcon: IconButton(
                      icon: Icon(
                          obscureConfirm
                              ? Icons.visibility_off
                              : Icons.visibility,
                          color: AppColors.textSecondary,
                          size: 18),
                      onPressed: onToggleConfirm,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}