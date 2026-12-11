import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../data/dummy/dummy_akun.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';
import '../widgets/widgets.dart';
import 'home_screen.dart';

// Layar 02: Login
//
// Belum ada endpoint, jadi email dan kata sandi dicocokkan dengan [dummyAkun].
// Kalau cocok, data akun dikirim lewat [onMasuk]; tanpa callback, langsung ke Beranda.
// Lupa kata sandi, Google, dan Daftar gratis belum tersambung.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.onMasuk});

  final ValueChanged<Map<String, dynamic>>? onMasuk;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _sandi = TextEditingController();
  bool _sembunyi = true;

  @override
  void dispose() {
    _email.dispose();
    _sandi.dispose();
    super.dispose();
  }

  void _info(String teks) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(teks)));
  }

  void _masuk() {
    final email = _email.text.trim().toLowerCase();
    final sandi = _sandi.text;
    if (email.isEmpty || sandi.isEmpty) {
      _info('Isi email dan kata sandi dulu ya.');
      return;
    }
    if (!email.contains('@') || !email.contains('.')) {
      _info('Format email belum benar, contohnya nama@email.com.');
      return;
    }
    if (email != dummyAkun['email'] || sandi != dummyAkun['sandi']) {
      _info('Email atau kata sandi salah.');
      return;
    }
    if (widget.onMasuk != null) {
      widget.onMasuk!(dummyAkun);
    } else {
      Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const HomeScreen()), (_) => false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.pagePadding, AppSpacing.sm, AppSpacing.pagePadding, AppSpacing.xl),
          children: [
            Row(
              spacing: AppSpacing.xs,
              children: [
                AppIconButton(
                  icon: LucideIcons.arrowLeft,
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
                const Spacer(),
                Text('HiCook', style: AppText.brand.copyWith(fontSize: 22)),
                const Icon(LucideIcons.chefHat, size: 20, color: AppColors.primary),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
            Text('SELAMAT DATANG KEMBALI', style: AppText.label),
            const SizedBox(height: AppSpacing.sm),
            Text('Dapurmu\nsudah menunggu.', style: AppText.h1.copyWith(fontSize: 30)),
            const SizedBox(height: AppSpacing.sm),
            Text('Masuk untuk lanjutkan petualangan rasa.',
                style: AppText.body.copyWith(color: AppColors.muted)),
            const SizedBox(height: AppSpacing.xl),
            _label('Email'),
            TextField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              style: AppText.body,
              decoration: _dekor('nama@email.com',
                  const Icon(LucideIcons.mail, size: 18, color: AppColors.muted)),
            ),
            const SizedBox(height: AppSpacing.lg),
            _label('Kata sandi'),
            TextField(
              controller: _sandi,
              obscureText: _sembunyi,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _masuk(),
              style: AppText.body,
              decoration: _dekor(
                'Masukkan kata sandi',
                IconButton(
                  icon: Icon(_sembunyi ? LucideIcons.eyeOff : LucideIcons.eye,
                      size: 18, color: AppColors.muted),
                  onPressed: () => setState(() => _sembunyi = !_sembunyi),
                ),
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => _info('Atur ulang kata sandi segera hadir.'),
                child: Text('Lupa kata sandi?', style: AppText.link),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            AppButton(
              label: 'Masuk',
              icon: LucideIcons.logIn,
              expand: true,
              onPressed: _masuk,
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              spacing: AppSpacing.md,
              children: [
                const Expanded(child: Divider()),
                Text('atau lanjutkan dengan', style: AppText.caption),
                const Expanded(child: Divider()),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            _tombolGoogle(),
            const SizedBox(height: AppSpacing.xl),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('Baru di HiCook? ', style: AppText.caption),
                GestureDetector(
                  onTap: () => _info('Pendaftaran segera hadir.'),
                  child: Text('Daftar gratis', style: AppText.link),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text('Resep favoritmu tersimpan dengan aman.',
                textAlign: TextAlign.center, style: AppText.tiny),
          ],
        ),
      ),
    );
  }

  Widget _label(String teks) => Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
        child: Text(teks, style: AppText.title.copyWith(fontSize: 13)),
      );

  Widget _tombolGoogle() {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        onTap: () => _info('Masuk dengan Google segera hadir.'),
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Container(
          height: 48,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: AppSpacing.sm,
            children: [
              Image.asset(
                'assets/images/google.png',
                width: 18,
                height: 18,
                errorBuilder: (_, _, _) =>
                    const Icon(LucideIcons.globe, size: 18, color: AppColors.text),
              ),
              Text('Google', style: AppText.title.copyWith(fontSize: 14)),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _dekor(String hint, Widget ikon) {
    OutlineInputBorder garis(Color warna) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: warna),
        );
    return InputDecoration(
      hintText: hint,
      hintStyle: AppText.body.copyWith(color: AppColors.muted),
      suffixIcon: ikon,
      filled: true,
      fillColor: AppColors.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
      enabledBorder: garis(AppColors.border),
      focusedBorder: garis(AppColors.primary),
    );
  }
}
