import 'dart:async';
import 'dart:math' as math;

import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../services/hicook_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';
import '../widgets/widgets.dart';
import '../services/wake_global.dart';
import 'voice_response_screen.dart';

// layar 04 Mendengarkan
// kalau server nyambung: suara mic dikirim ke server, teks parsial dari Whisper muncul di kotak.
// kalau ga nyambung: teksnya simulasi biar tampilannya tetap bisa dicoba
class VoiceListeningScreen extends StatefulWidget {
  const VoiceListeningScreen({super.key, this.mulaiKetik = false});

  final bool mulaiKetik; // true kalau dibuka dari tombol "Ketik"

  @override
  State<VoiceListeningScreen> createState() => _VoiceListeningScreenState();
}

class _VoiceListeningScreenState extends State<VoiceListeningScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim;
  final _ketikController = TextEditingController();
  Timer? _timerSimulasi;

  String _teks = '';
  bool _modeKetik = false;

  static const _saran = ['Cari resep nasi goreng', 'Menu cepat dari telur'];

  // ---- mode server ----
  StreamSubscription<Map<String, dynamic>>? _dengar;
  bool _pakaiServer = false;
  bool _nunggu = false; // udah final, lagi nunggu jawaban
  bool _pindah = false; // udah pindah ke layar jawaban
  List<dynamic> _slots = const [];
  String _keterangan = 'Teks muncul saat kamu bicara. Aku masih menyimak.';

  final _hc = HiCookService.i;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))
      ..repeat();
    if (widget.mulaiKetik) _modeKetik = true;
    WakeGlobal.i.kunci(); // selama layar ini, mic diurus di sini
    _siapkan();
  }

  Future<void> _siapkan() async {
    final online = await _hc.pastikanCek();
    if (!mounted) return;
    if (online) {
      try {
        await _hc.sambung();
        _dengar = _hc.pesan.listen(_terima);
        if (mounted) setState(() => _pakaiServer = true);
        if (!_modeKetik) await _nyalakanMic();
        return;
      } catch (_) {
        _info('Server nggak bisa dihubungi, pakai mode contoh dulu ya.');
      }
    }
    if (!_modeKetik) _mulaiSimulasi('Cari resep nasi goreng...');
  }

  Future<void> _nyalakanMic() async {
    final ok = await _hc.mulaiMic();
    if (!ok && mounted) {
      _info('Izin mikrofon belum dikasih. Kamu bisa ketik saja.');
      _gantiKeKetik();
    }
  }

  void _terima(Map<String, dynamic> d) {
    if (!mounted) return;
    switch (d['type']) {
      case 'parsial':
        setState(() => _teks = '${d['teks']}');
      case 'final':
        final t = '${d['teks'] ?? ''}';
        if (t.isEmpty) {
          _hc.berhentiMic();
          setState(() {
            _teks = '';
            _keterangan = 'Aku nggak dengar apa-apa. Coba lagi atau ketik saja.';
          });
        } else {
          _slots = (d['slots'] as List?) ?? const [];
          setState(() {
            _teks = t;
            _nunggu = true;
            _keterangan = 'Sebentar, aku carikan...';
          });
        }
      case 'jawaban':
        if (_pindah) return;
        _pindah = true;
        _keJawaban(d);
      case 'error':
        _info('${d['pesan']}');
      case 'putus':
        _info('Koneksi ke server putus.');
    }
  }

  // "mulai masak" -> Mode masak, "bacakan bahannya" -> Detail, lainnya -> layar jawaban
  Future<void> _keJawaban(Map<String, dynamic> d) async {
    final nav = Navigator.of(context);
    // mic ditutup dulu sampai beres, biar ga tabrakan sama mic di layar berikutnya
    await _hc.berhentiMic();
    final perintah = _teks.isNotEmpty ? _teks : _ketikController.text.trim();
    await WakeGlobal.i.bukaJawaban(nav, d, perintah: perintah, slots: _slots, ganti: true);
  }

  void _info(String teks) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(teks)));
  }

  @override
  void dispose() {
    _timerSimulasi?.cancel();
    _dengar?.cancel();
    // kalau udah pindah lewat jawaban, mic-nya udah dimatiin di _keJawaban
    // (dimatiin lagi di sini bisa ikut matiin mic layar masak yang baru nyala)
    if (!_pindah) _hc.berhentiMic();
    WakeGlobal.i.lepas();
    _anim.dispose();
    _ketikController.dispose();
    super.dispose();
  }

  // pura-pura teksnya muncul satu-satu kayak lagi didengar
  void _mulaiSimulasi(String kalimat) {
    _timerSimulasi?.cancel();
    var i = 0;
    _timerSimulasi = Timer.periodic(const Duration(milliseconds: 70), (t) {
      if (i >= kalimat.length) {
        t.cancel();
        return;
      }
      i++;
      setState(() => _teks = kalimat.substring(0, i));
    });
  }

  void _pilihSaran(String s) {
    if (_pakaiServer) {
      _hc.berhentiMic();
      setState(() {
        _modeKetik = false;
        _teks = s;
        _nunggu = true;
      });
      _hc.teks(s);
      return;
    }
    setState(() => _modeKetik = false);
    _mulaiSimulasi(s);
  }

  void _berhenti() {
    _timerSimulasi?.cancel();
    final perintah = (_modeKetik ? _ketikController.text : _teks).replaceAll('...', '').trim();
    if (_pakaiServer) {
      _hc.berhentiMic();
      if (perintah.isEmpty) {
        Navigator.of(context).maybePop();
        return;
      }
      // kirim apa yang udah kedengeran/diketik, jawabannya ditangkap di _terima
      setState(() {
        _teks = perintah;
        _nunggu = true;
      });
      _hc.teks(perintah);
      return;
    }
    if (perintah.isEmpty) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => VoiceResponseScreen(perintah: perintah)),
    );
  }

  void _gantiKeKetik() {
    _timerSimulasi?.cancel();
    if (_pakaiServer) _hc.berhentiMic();
    setState(() {
      _modeKetik = true;
      _ketikController.text = _teks.replaceAll('...', '');
    });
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
              child: _topBar(),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.pagePadding, vertical: AppSpacing.lg),
                children: [
                  Center(child: _chipStatus()),
                  const SizedBox(height: AppSpacing.lg),
                  _maskotDanGelombang(),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    _modeKetik ? 'Ketik perintahmu' : 'HiCook mendengarkan...',
                    textAlign: TextAlign.center,
                    style: AppText.h1,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _kotakTeks(),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    _keterangan,
                    textAlign: TextAlign.center,
                    style: AppText.tiny,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Text(
                    'COBA BILANG ATAU KETUK',
                    style: AppText.caption
                        .copyWith(fontWeight: FontWeight.w600, letterSpacing: 0.3),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  for (final s in _saran) ...[
                    _ItemSaran(teks: s, onTap: () => _pilihSaran(s)),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Mikrofon hanya aktif selama sesi ini.',
                    textAlign: TextAlign.center,
                    style: AppText.tiny,
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.pagePadding, 0, AppSpacing.pagePadding, AppSpacing.lg),
              child: Column(
                spacing: AppSpacing.sm,
                children: [
                  AppButton(
                    label: _nunggu ? 'Mencari...' : (_modeKetik ? 'Kirim' : 'Berhenti mendengarkan'),
                    icon: _modeKetik ? LucideIcons.send : LucideIcons.square,
                    large: true,
                    expand: true,
                    onPressed: _berhenti,
                  ),
                  AppButton(
                    label: _modeKetik ? 'Bicara lagi' : 'Ketik saja',
                    icon: _modeKetik ? LucideIcons.mic : LucideIcons.keyboard,
                    variant: AppButtonVariant.outline,
                    large: true,
                    expand: true,
                    onPressed: _modeKetik
                        ? () {
                            setState(() {
                              _modeKetik = false;
                              _teks = '';
                            });
                            _pakaiServer ? _nyalakanMic() : _mulaiSimulasi('Cari resep nasi goreng...');
                          }
                        : _gantiKeKetik,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _topBar() {
    return Row(
      children: [
        AppIconButton(
          icon: LucideIcons.arrowLeft,
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(child: Text('Asisten HiCook', style: AppText.h2)),
        AppIconButton(
          icon: LucideIcons.x,
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ],
    );
  }

  Widget _chipStatus() {
    final teks = _modeKetik ? 'Mode ketik · mikrofon mati' : 'Mendengarkan · mikrofon aktif';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          Icon(_modeKetik ? LucideIcons.micOff : LucideIcons.mic,
              size: 16, color: AppColors.primary),
          Text(teks, style: AppText.label),
        ],
      ),
    );
  }

  Widget _maskotDanGelombang() {
    return SizedBox(
      height: 150,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _gelombang(kiri: true),
          const SizedBox(width: AppSpacing.md),
          Image.asset('assets/images/chef.png', height: 150, fit: BoxFit.contain),
          const SizedBox(width: AppSpacing.md),
          _gelombang(kiri: false),
        ],
      ),
    );
  }

  // 4 garis yang naik turun, berhenti kalau lagi mode ketik
  Widget _gelombang({required bool kiri}) {
    const tinggiDasar = [22.0, 44.0, 62.0, 36.0];
    final urutan = kiri ? tinggiDasar : tinggiDasar.reversed.toList();
    return AnimatedBuilder(
      animation: _anim,
      builder: (context, _) {
        return Row(
          spacing: 7,
          children: [
            for (var i = 0; i < urutan.length; i++)
              Container(
                width: 3,
                height: _modeKetik
                    ? 8
                    : urutan[i] *
                        (0.55 + 0.45 * math.sin((_anim.value + i * 0.2) * 2 * math.pi).abs()),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _kotakTeks() {
    final gayaTeks = GoogleFonts.poppins(fontSize: 17, color: AppColors.text);
    return Container(
      constraints: const BoxConstraints(minHeight: 72),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      alignment: Alignment.centerLeft,
      child: _modeKetik
          ? TextField(
              controller: _ketikController,
              autofocus: true,
              style: gayaTeks,
              cursorColor: AppColors.primary,
              onSubmitted: (_) => _berhenti(),
              decoration: InputDecoration(
                hintText: 'Contoh: resep ayam kecap',
                hintStyle: gayaTeks.copyWith(color: AppColors.muted),
                border: InputBorder.none,
                isDense: true,
              ),
            )
          : Row(
              children: [
                Expanded(
                  child: Text(
                    _teks.isEmpty ? '' : '“$_teks”',
                    style: gayaTeks,
                  ),
                ),
                // kursor merah kedip-kedip
                AnimatedBuilder(
                  animation: _anim,
                  builder: (context, _) => Opacity(
                    opacity: (_anim.value * 2) % 1 < 0.5 ? 1 : 0,
                    child: Container(width: 2, height: 24, color: AppColors.primary),
                  ),
                ),
              ],
            ),
    );
  }
}

class _ItemSaran extends StatelessWidget {
  const _ItemSaran({required this.teks, required this.onTap});

  final String teks;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.sm),
        onTap: onTap,
        child: SizedBox(
          height: 48,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Row(
              spacing: AppSpacing.md,
              children: [
                const Icon(LucideIcons.sparkles, size: 18, color: AppColors.primary),
                Expanded(child: Text(teks, style: AppText.body)),
                const Icon(LucideIcons.arrowUpRight, size: 16, color: AppColors.muted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
