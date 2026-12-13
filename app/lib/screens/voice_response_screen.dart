import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../data/dummy/sample_recipes.dart';
import '../services/hicook_service.dart';
import '../services/suara.dart';
import '../services/wake_global.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';
import '../widgets/widgets.dart';
import 'recipe_detail_screen.dart';
import 'voice_listening_screen.dart';

// layar 05 Voice response
class VoiceResponseScreen extends StatefulWidget {
  const VoiceResponseScreen({
    super.key,
    this.perintah = 'Cari resep nasi goreng',
    this.hasil,
    this.jawaban,
    this.slots = const [],
  });

  final String perintah; // apa yang user bilang
  final List<Resep>? hasil; // kalau null pakai pencarian contoh
  final Map<String, dynamic>? jawaban; // pesan "jawaban" dari server (tampil, ucap, aksi)
  final List<dynamic> slots; // slot dari NLU, contoh [["makanan", "soto ayam"]]

  @override
  State<VoiceResponseScreen> createState() => _VoiceResponseScreenState();
}

class _VoiceResponseScreenState extends State<VoiceResponseScreen> {
  List<Resep> _resep = [];
  bool _memuat = false;
  bool _lagiBicara = false;

  Map<String, dynamic>? get _j => widget.jawaban;

  @override
  void initState() {
    super.initState();
    if (_j == null) {
      _resep = widget.hasil ?? cariResepContoh(widget.perintah);
    } else {
      _memuat = true;
      _muatDariAksi();
      WidgetsBinding.instance.addPostFrameCallback((_) => _putarJawaban());
    }
  }

  // jawaban server cuma bawa id resep, detail kartunya diambil lewat REST
  Future<void> _muatDariAksi() async {
    final aksi = _j!['aksi'] as Map<String, dynamic>?;
    final hc = HiCookService.i;
    try {
      switch (aksi?['tipe']) {
        case 'tampil_resep':
          final id = '${aksi!['id']}';
          final utama = await hc.banyak([id]);
          final makanan = [for (final s in widget.slots) if (s is List && s.first == 'makanan') '${s.last}'];
          final mirip = makanan.isEmpty ? <Resep>[] : await hc.cari(q: makanan.first, n: 4);
          _resep = [...utama, ...mirip.where((r) => r.id != id)].take(3).toList();
        case 'tampil_pilihan' || 'buka_favorit':
          _resep = await hc.banyak([for (final i in (aksi!['id'] as List)) '$i']);
      }
    } catch (_) {
      // kartunya ga muncul ga apa-apa, teks jawabannya tetap tampil
    }
    if (mounted) setState(() => _memuat = false);
  }

  int _nomorSuara = -1; // kalimat terakhir yang dibacain layar ini

  @override
  void dispose() {
    // jangan Suara.stop() biasa: layar berikutnya (misal mode masak) udah mulai ngomong duluan
    Suara.stopKalauTerakhir(_nomorSuara);
    super.dispose();
  }

  String get _jawaban {
    if (_j != null) return '${_j!['tampil']}';
    if (_resep.isEmpty) return 'Maaf, aku belum nemu resep yang cocok. Coba sebut nama masakan lain ya.';
    final r = _resep.first;
    return 'Aku temukan ${_resep.length} resep. ${r.judul} cuma ${r.menit ?? '-'} menit.';
  }

  // teks yang dibacakan: server ngirim versi "ucap" (angka & singkatan udah jadi kata)
  String get _ucapan => _j != null ? '${_j!['ucap'] ?? _j!['tampil']}' : _jawaban;

  // perkiraan durasi suara, kira-kira 2,5 kata per detik
  String get _durasi {
    final detik = (_ucapan.split(' ').length / 2.5).ceil();
    return '${detik ~/ 60}:${(detik % 60).toString().padLeft(2, '0')}';
  }

  Future<void> _putarJawaban() async {
    if (_lagiBicara) {
      await Suara.stop();
      if (mounted) setState(() => _lagiBicara = false);
      return;
    }
    setState(() => _lagiBicara = true);
    final selesai = HiCookService.i.ucapkan(_ucapan);
    _nomorSuara = Suara.nomor;
    await selesai;
    if (!mounted) return;
    setState(() => _lagiBicara = false);
    // HiCook nanya ("mau yang mana?", "mau mulai masak?") -> langsung dengerin jawabannya
    if (_j != null && _ucapan.trim().endsWith('?')) WakeGlobal.i.dengarJawaban();
  }

  void _tanyaLagi({bool ketik = false}) {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => VoiceListeningScreen(mulaiKetik: ketik)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.pagePadding, AppSpacing.sm, AppSpacing.pagePadding, 0),
              child: Row(
                children: [
                  AppIconButton(
                    icon: LucideIcons.arrowLeft,
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(child: Text('Hasil dari HiCook', style: AppText.h2)),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.pagePadding, vertical: AppSpacing.lg),
                children: [
                  _kartuKamuBilang(),
                  const SizedBox(height: AppSpacing.lg),
                  _sapaanChef(),
                  const SizedBox(height: AppSpacing.lg),
                  _barisAudio(),
                  const SizedBox(height: AppSpacing.xl),
                  if (_memuat) const Center(child: CircularProgressIndicator()),
                  if (_resep.isNotEmpty)
                    Text(
                      '${_resep.length} RESEP PILIHAN',
                      style: AppText.caption
                          .copyWith(fontWeight: FontWeight.w600, letterSpacing: 0.3),
                    ),
                  const SizedBox(height: AppSpacing.sm),
                  for (final r in _resep) ...[
                    RecipeListTile(
                      title: r.judul,
                      imageAsset: r.foto,
                      placeholderIcon: r.ikon,
                      meta: r.info,
                      highlight: r.menit != null ? '${r.ratingText} · ${r.tingkat}' : r.ratingText,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => RecipeDetailScreen(resep: r)),
                        );
                      },
                    ),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.pagePadding, 0, AppSpacing.pagePadding, AppSpacing.lg),
              child: Row(
                spacing: AppSpacing.sm,
                children: [
                  Expanded(
                    child: AppButton(
                      label: 'Tanya lagi',
                      icon: LucideIcons.mic,
                      large: true,
                      expand: true,
                      onPressed: _tanyaLagi,
                    ),
                  ),
                  Expanded(
                    child: AppButton(
                      label: 'Ketik',
                      icon: LucideIcons.keyboard,
                      variant: AppButtonVariant.outline,
                      large: true,
                      expand: true,
                      onPressed: () => _tanyaLagi(ketik: true),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _kartuKamuBilang() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        children: [
          const Icon(LucideIcons.checkCheck, size: 18, color: AppColors.primary),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Text('KAMU BILANG', style: AppText.tiny.copyWith(letterSpacing: 0.3)),
                Text(
                  '“${widget.perintah}”',
                  style: GoogleFonts.poppins(
                      fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.heading),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sapaanChef() {
    return Row(
      children: [
        Image.asset('assets/images/chef.png', width: 88, height: 88, fit: BoxFit.contain),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.xs,
            children: [
              Text(
                _resep.isNotEmpty
                    ? 'Ini yang enak buat kamu!'
                    : (_j != null ? 'Ini jawabanku' : 'Hmm, belum ketemu'),
                style: AppText.h2,
              ),
              Text(_jawaban, style: AppText.bodySmall.copyWith(color: AppColors.muted)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _barisAudio() {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.sm),
        onTap: _putarJawaban,
        child: SizedBox(
          height: 48,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Row(
              spacing: AppSpacing.md,
              children: [
                const Icon(LucideIcons.volume2, size: 20, color: AppColors.primary),
                Expanded(
                  child: Text(
                    _lagiBicara ? 'Lagi membacakan...' : 'Dengarkan jawaban',
                    style: GoogleFonts.poppins(
                        fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.heading),
                  ),
                ),
                Text(_durasi, style: AppText.caption),
                Icon(_lagiBicara ? LucideIcons.square : LucideIcons.play,
                    size: 20, color: AppColors.primary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
