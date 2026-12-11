import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';
import '../widgets/widgets.dart';

// Layar 12: Tambah resep
//
// Belum ada endpoint, jadi "Simpan resep" hanya memeriksa isian lalu
// menyerahkan datanya lewat [onSimpan]. Bentuk datanya mengikuti format resep
// di dokumen (judul, porsi, bahan, langkah). Foto dan dikte suara belum tersambung.
class TambahResepScreen extends StatefulWidget {
  const TambahResepScreen({super.key, this.onSimpan});

  final ValueChanged<Map<String, dynamic>>? onSimpan;

  @override
  State<TambahResepScreen> createState() => _TambahResepScreenState();
}

class _TambahResepScreenState extends State<TambahResepScreen> {
  final _nama = TextEditingController();
  final _waktu = TextEditingController();
  final _porsi = TextEditingController();
  final _bahan = TextEditingController();
  final _langkah = TextEditingController();

  @override
  void dispose() {
    for (final c in [_nama, _waktu, _porsi, _bahan, _langkah]) {
      c.dispose();
    }
    super.dispose();
  }

  void _info(String teks) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(teks)));
  }

  List<String> _perBaris(String teks) =>
      teks.split('\n').map((b) => b.trim()).where((b) => b.isNotEmpty).toList();

  void _simpan() {
    if (_nama.text.trim().isEmpty || _bahan.text.trim().isEmpty || _langkah.text.trim().isEmpty) {
      _info('Isi nama resep, bahan, dan langkah dulu ya.');
      return;
    }
    final resep = <String, dynamic>{
      'judul': _nama.text.trim(),
      'waktu_menit': int.tryParse(_waktu.text.trim()),
      'porsi': int.tryParse(_porsi.text.trim()),
      'bahan': _perBaris(_bahan.text),
      // buang nomor "1." di depan langkah, karena layar lain menomori sendiri
      'langkah': _perBaris(_langkah.text)
          .map((l) => l.replaceFirst(RegExp(r'^\d+[.)]\s*'), ''))
          .toList(),
    };
    widget.onSimpan?.call(resep);
    _info('Resep "${resep['judul']}" tersimpan sebagai draf.');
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
              spacing: AppSpacing.md,
              children: [
                AppIconButton(
                  icon: LucideIcons.arrowLeft,
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
                Expanded(child: Text('Tambah resep', style: AppText.h2)),
                AppIconButton(
                  icon: LucideIcons.ellipsis,
                  onPressed: () => _info('Pilihan lain segera hadir.'),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            _kotakFoto(),
            const SizedBox(height: AppSpacing.lg),
            _label('Nama resep'),
            TextField(
              controller: _nama,
              textCapitalization: TextCapitalization.words,
              style: AppText.body,
              decoration: _dekor('Nasi Goreng Spesial ala Ayu'),
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              spacing: AppSpacing.md,
              children: [
                Expanded(child: _angka('Waktu memasak', _waktu, '20', 'menit', LucideIcons.clock)),
                Expanded(child: _angka('Jumlah porsi', _porsi, '2', 'porsi', LucideIcons.users)),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            _label('Bahan-bahan', dikte: true),
            _teksPanjang(_bahan, '2 piring nasi putih dingin\n2 butir telur, 100 g ayam potong'),
            const SizedBox(height: AppSpacing.xs),
            Text('Tulis satu bahan per baris, atau dikte dengan suara', style: AppText.tiny),
            const SizedBox(height: AppSpacing.lg),
            _label('Langkah memasak', dikte: true),
            _teksPanjang(
                _langkah, '1. Cincang bawang dan siapkan bahan.\n2. Tumis bawang sampai harum.'),
            const SizedBox(height: AppSpacing.xs),
            Text('Nomori tiap langkah, atau dikte dengan suara', style: AppText.tiny),
            const SizedBox(height: AppSpacing.lg),
            Row(
              spacing: AppSpacing.xs,
              children: [
                const Icon(LucideIcons.lock, size: 14, color: AppColors.muted),
                Text('Draf tersimpan, hanya kamu yang bisa lihat', style: AppText.caption),
              ],
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.pagePadding, AppSpacing.sm, AppSpacing.pagePadding, AppSpacing.lg),
          child: AppButton(
            label: 'Simpan resep',
            icon: LucideIcons.check,
            expand: true,
            onPressed: _simpan,
          ),
        ),
      ),
    );
  }

  Widget _kotakFoto() {
    return InkWell(
      onTap: () => _info('Pilih foto segera hadir.'),
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: AppColors.primarySoft,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: AppColors.primary.withValues(alpha: 0.4)),
        ),
        child: Row(
          spacing: AppSpacing.md,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: const BoxDecoration(color: AppColors.surface, shape: BoxShape.circle),
              child: const Icon(LucideIcons.camera, size: 20, color: AppColors.primary),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Tambah foto masakan',
                      style: AppText.title.copyWith(color: AppColors.primaryDark)),
                  Text('Galeri atau kamera, maks. 10 MB', style: AppText.caption),
                ],
              ),
            ),
            const Icon(LucideIcons.plus, size: 20, color: AppColors.primary),
          ],
        ),
      ),
    );
  }

  Widget _label(String teks, {bool dikte = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        children: [
          Expanded(child: Text(teks, style: AppText.title.copyWith(fontSize: 13))),
          if (dikte)
            InkWell(
              onTap: () => _info('Dikte suara segera hadir.'),
              borderRadius: BorderRadius.circular(AppRadius.sm),
              child: const Padding(
                padding: EdgeInsets.all(AppSpacing.xs),
                child: Icon(LucideIcons.mic, size: 18, color: AppColors.primary),
              ),
            ),
        ],
      ),
    );
  }

  Widget _angka(String label, TextEditingController c, String hint, String satuan, IconData ikon) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label(label),
        TextField(
          controller: c,
          keyboardType: TextInputType.number,
          style: AppText.body,
          decoration: _dekor(hint, satuan: satuan, ikon: ikon),
        ),
      ],
    );
  }

  Widget _teksPanjang(TextEditingController c, String hint) {
    return TextField(
      controller: c,
      minLines: 3,
      maxLines: null,
      keyboardType: TextInputType.multiline,
      style: AppText.body,
      decoration: _dekor(hint),
    );
  }

  InputDecoration _dekor(String hint, {String? satuan, IconData? ikon}) {
    OutlineInputBorder garis(Color warna) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: warna),
        );
    return InputDecoration(
      hintText: hint,
      hintStyle: AppText.body.copyWith(color: AppColors.muted),
      suffixText: satuan,
      suffixStyle: AppText.caption,
      suffixIcon: ikon == null ? null : Icon(ikon, size: 18, color: AppColors.muted),
      filled: true,
      fillColor: AppColors.surface,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
      enabledBorder: garis(AppColors.border),
      focusedBorder: garis(AppColors.primary),
    );
  }
}
