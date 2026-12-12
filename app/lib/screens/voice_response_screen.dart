import 'package:flutter_tts/flutter_tts.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../data/dummy/sample_recipes.dart';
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
  });

  final String perintah; // apa yang user bilang
  final List<Resep>? hasil; // kalau null pakai pencarian contoh

  @override
  State<VoiceResponseScreen> createState() => _VoiceResponseScreenState();
}

class _VoiceResponseScreenState extends State<VoiceResponseScreen> {
  final _tts = FlutterTts(); // TTS bawaan HP/browser, jalan offline
  late final List<Resep> _resep;
  bool _lagiBicara = false;

  @override
  void initState() {
    super.initState();
    _resep = widget.hasil ?? cariResepContoh(widget.perintah);
    _siapkanTts();
  }

  Future<void> _siapkanTts() async {
    await _tts.setLanguage('id-ID');
    await _tts.setSpeechRate(0.5);
    _tts.setCompletionHandler(() {
      if (mounted) setState(() => _lagiBicara = false);
    });
  }

  @override
  void dispose() {
    _tts.stop();
    super.dispose();
  }

  String get _jawaban {
    if (_resep.isEmpty) return 'Maaf, aku belum nemu resep yang cocok. Coba sebut nama masakan lain ya.';
    final r = _resep.first;
    return 'Aku temukan ${_resep.length} resep. ${r.judul} cuma ${r.menit} menit.';
  }

  // perkiraan durasi suara, kira-kira 2,5 kata per detik
  String get _durasi {
    final detik = (_jawaban.split(' ').length / 2.5).ceil();
    return '0:${detik.toString().padLeft(2, '0')}';
  }

  Future<void> _putarJawaban() async {
    if (_lagiBicara) {
      await _tts.stop();
      setState(() => _lagiBicara = false);
      return;
    }
    setState(() => _lagiBicara = true);
    await _tts.speak(_jawaban);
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
                      meta: '${r.menit} menit · ${r.porsi} porsi',
                      highlight: '${r.ratingText} · ${r.tingkat}',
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
                _resep.isEmpty ? 'Hmm, belum ketemu' : 'Ini yang enak buat kamu!',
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
