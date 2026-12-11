import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:permission_handler/permission_handler.dart';

import '../services/pengaturan_store.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';
import '../widgets/widgets.dart';

// Layar 15: Pengaturan
class PengaturanScreen extends StatefulWidget {
  const PengaturanScreen({super.key, this.onBack});

  final VoidCallback? onBack;

  @override
  State<PengaturanScreen> createState() => _PengaturanScreenState();
}

class _PengaturanScreenState extends State<PengaturanScreen> {
  bool _micAktif = false;
  double _kecepatan = 1.0;
  bool _pengingat = true;
  bool _komunitas = false;
  String? _galatServer;
  final _server = TextEditingController();

  @override
  void initState() {
    super.initState();
    _muat();
  }

  @override
  void dispose() {
    _server.dispose();
    super.dispose();
  }

  Future<void> _muat() async {
    final kecepatan = await PengaturanStore.kecepatan();
    final pengingat = await PengaturanStore.pengingat();
    final komunitas = await PengaturanStore.komunitas();
    final server = await PengaturanStore.alamatServer();
    final mic = await _cekMic();
    if (!mounted) return;
    setState(() {
      _kecepatan = kecepatan;
      _pengingat = pengingat;
      _komunitas = komunitas;
      _micAktif = mic;
      _server.text = server;
    });
  }

  Future<bool> _cekMic() async {
    // Di Chrome izin mikrofon diatur browser, jadi kartu peringatan tetap tampil seperti di Figma.
    if (kIsWeb) return false;
    try {
      return await Permission.microphone.isGranted;
    } catch (_) {
      return false;
    }
  }

  Future<void> _izinkanMic() async {
    if (kIsWeb) {
      _info('Di HP, tombol ini memunculkan permintaan izin mikrofon.');
      return;
    }
    final status = await Permission.microphone.request();
    if (status.isPermanentlyDenied) await openAppSettings();
    final ok = await _cekMic();
    if (!mounted) return;
    setState(() => _micAktif = ok);
  }

  void _info(String teks) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(teks)));
  }

  void _kembali() {
    if (widget.onBack != null) {
      widget.onBack!();
    } else {
      Navigator.maybePop(context);
    }
  }

  Future<void> _ubahKecepatan(double v) async {
    setState(() => _kecepatan = v);
    await PengaturanStore.setKecepatan(v);
  }

  Future<void> _ubahServer(String v) async {
    final cocok = RegExp(r'^[\w.\-]+(:\d{1,5})?$').hasMatch(v.trim());
    setState(() => _galatServer = cocok ? null : 'Isi seperti 192.168.1.10:8000');
    if (cocok) await PengaturanStore.setAlamatServer(v);
  }

  String get _namaKecepatan => switch (_kecepatan) {
        0.8 => 'Pelan',
        1.2 => 'Cepat',
        _ => 'Normal',
      };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.pagePadding, AppSpacing.sm, AppSpacing.pagePadding, AppSpacing.xl),
          children: [
            Row(
              children: [
                AppIconButton(icon: LucideIcons.arrowLeft, onPressed: _kembali),
                const SizedBox(width: AppSpacing.md),
                Text('Pengaturan', style: AppText.h2),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            if (!_micAktif) _kartuMic(),
            _judulBagian('Suara HiCook'),
            _kartu([
              Row(
                children: [
                  Expanded(child: Text('Kecepatan bicara', style: AppText.title)),
                  Text(_namaKecepatan, style: AppText.link),
                ],
              ),
              _pilihKecepatan(),
              const Divider(height: 1),
              InkWell(
                onTap: () => _info('Saat ini HiCook baru mendukung bahasa Indonesia.'),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                  child: Row(
                    children: [
                      Expanded(child: Text('Bahasa asisten', style: AppText.title)),
                      Text('Indonesia', style: AppText.link),
                      const SizedBox(width: AppSpacing.xs),
                      const Icon(LucideIcons.chevronRight, size: 18, color: AppColors.primaryDark),
                    ],
                  ),
                ),
              ),
            ]),
            _judulBagian('Notifikasi'),
            _kartu([
              _barisSwitch('Pengingat memasak', 'Ide menu saat waktunya makan', _pengingat, (v) {
                setState(() => _pengingat = v);
                PengaturanStore.setPengingat(v);
              }),
              const Divider(height: 1),
              _barisSwitch('Aktivitas komunitas', 'Suka dan komentar di resepmu', _komunitas, (v) {
                setState(() => _komunitas = v);
                PengaturanStore.setKomunitas(v);
              }),
            ]),
            _judulBagian('Sambungan ke server'),
            _kartu([
              Text('Alamat server', style: AppText.title),
              TextField(
                controller: _server,
                onChanged: _ubahServer,
                keyboardType: TextInputType.url,
                style: AppText.body,
                decoration: InputDecoration(
                  hintText: PengaturanStore.serverBawaan,
                  hintStyle: AppText.body.copyWith(color: AppColors.muted),
                  errorText: _galatServer,
                  filled: true,
                  fillColor: AppColors.background,
                  isDense: true,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.md),
                  border: _garis(AppColors.border),
                  enabledBorder: _garis(AppColors.border),
                  focusedBorder: _garis(AppColors.primary),
                ),
              ),
              Text('Alamat laptop yang menjalankan server HiCook. HP dan laptop harus di WiFi yang sama.',
                  style: AppText.caption),
            ]),
            const SizedBox(height: AppSpacing.xl),
            Text(
              'Privasi kamu penting. Audio hanya dipakai untuk memahami perintah saat sesi aktif.',
              textAlign: TextAlign.center,
              style: AppText.caption,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text('HiCook versi 1.0.0', textAlign: TextAlign.center, style: AppText.tiny),
          ],
        ),
      ),
    );
  }

  OutlineInputBorder _garis(Color warna) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.sm),
        borderSide: BorderSide(color: warna),
      );

  Widget _judulBagian(String teks) => Padding(
        padding: const EdgeInsets.only(top: AppSpacing.xl, bottom: AppSpacing.sm),
        child: Text(teks, style: AppText.h3),
      );

  Widget _kartu(List<Widget> isi) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.md,
          children: isi,
        ),
      );

  Widget _kartuMic() => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: AppColors.primarySoft,
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.md,
          children: [
            Row(
              spacing: AppSpacing.md,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: const BoxDecoration(color: AppColors.surface, shape: BoxShape.circle),
                  child: const Icon(LucideIcons.micOff, size: 22, color: AppColors.primary),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Akses mikrofon belum aktif', style: AppText.title),
                      Text('Izin diperlukan untuk panduan suara', style: AppText.label),
                    ],
                  ),
                ),
              ],
            ),
            Text(
              'Aku belum bisa mendengar kamu. Izinkan mikrofon, atau tetap masak dengan mengetik.',
              style: AppText.bodySmall,
            ),
            Row(
              spacing: AppSpacing.sm,
              children: [
                Expanded(
                  child: AppButton(
                    label: 'Coba izinkan',
                    icon: LucideIcons.mic,
                    expand: true,
                    onPressed: _izinkanMic,
                  ),
                ),
                Expanded(
                  child: AppButton(
                    label: 'Ketik saja',
                    icon: LucideIcons.keyboard,
                    variant: AppButtonVariant.outline,
                    expand: true,
                    onPressed: () => _info('Mode ketik tersedia di layar Mendengarkan.'),
                  ),
                ),
              ],
            ),
          ],
        ),
      );

  Widget _pilihKecepatan() {
    const opsi = [(0.8, '0,8×'), (1.0, '1×'), (1.2, '1,2×')];
    return Row(
      spacing: AppSpacing.sm,
      children: [
        for (final (nilai, label) in opsi)
          Expanded(
            child: Material(
              color: _kecepatan == nilai ? AppColors.primary : AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.sm),
              child: InkWell(
                borderRadius: BorderRadius.circular(AppRadius.sm),
                onTap: () => _ubahKecepatan(nilai),
                child: Container(
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                    border: Border.all(
                        color: _kecepatan == nilai ? AppColors.primary : AppColors.border),
                  ),
                  child: Text(
                    label,
                    style: AppText.body.copyWith(
                      fontWeight: FontWeight.w700,
                      color: _kecepatan == nilai ? AppColors.surface : AppColors.heading,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _barisSwitch(String judul, String sub, bool nilai, ValueChanged<bool> onChanged) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(judul, style: AppText.title),
              Text(sub, style: AppText.caption),
            ],
          ),
        ),
        Switch(
          value: nilai,
          onChanged: onChanged,
          activeThumbColor: AppColors.surface,
          activeTrackColor: AppColors.primary,
          inactiveThumbColor: AppColors.surface,
          inactiveTrackColor: AppColors.border,
          trackOutlineColor: const WidgetStatePropertyAll(Color(0x00000000)),
        ),
      ],
    );
  }
}
