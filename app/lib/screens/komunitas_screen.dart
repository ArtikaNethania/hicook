import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../data/dummy/dummy_komunitas.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';
import '../widgets/widgets.dart';
import 'tambah_resep_screen.dart';

// Layar 11: Komunitas ("Dapur komunitas")
//
// Komunitas belum punya endpoint, jadi isinya dari data dummy.
// Suka, simpan, dan komentar baru hanya tersimpan selama app terbuka.
// Tombol + membuka Tambah resep secara bawaan; ganti lewat callback kalau perlu.
class KomunitasScreen extends StatefulWidget {
  const KomunitasScreen({
    super.key,
    this.postingan = dummyKomunitas,
    this.onTambahResep,
    this.onNavTap,
  });

  final List<Map<String, dynamic>> postingan;
  final VoidCallback? onTambahResep;
  final ValueChanged<int>? onNavTap;

  @override
  State<KomunitasScreen> createState() => _KomunitasScreenState();
}

class _KomunitasScreenState extends State<KomunitasScreen> {
  static const _tab = ['Untukmu', 'Mengikuti', 'Terbaru'];
  int _tabAktif = 0;
  final _disukai = <String>{};
  final _disimpan = <String>{};
  final _komentarBaru = <String, List<Map<String, String>>>{};

  List<Map<String, dynamic>> get _daftar {
    final semua = widget.postingan;
    switch (_tabAktif) {
      case 1:
        return semua.where((p) => p['diikuti'] == true).toList();
      case 2:
        return [...semua]
          ..sort((a, b) => (a['menit_lalu'] as int).compareTo(b['menit_lalu'] as int));
      default:
        return semua;
    }
  }

  void _info(String teks) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(teks)));
  }

  void _tukar(Set<String> kumpulan, String id) {
    setState(() {
      if (!kumpulan.remove(id)) kumpulan.add(id);
    });
  }

  List<Map<String, String>> _komentarDummy(Map<String, dynamic> p) {
    final daftar = p['daftar_komentar'] as List? ?? const [];
    return [
      for (final k in daftar) {'nama': '${k['nama']}', 'teks': '${k['teks']}'},
    ];
  }

  void _bukaKomentar(Map<String, dynamic> p) {
    final id = p['id'] as String;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
      ),
      builder: (_) => _PanelKomentar(
        komentar: [..._komentarDummy(p), ...?_komentarBaru[id]],
        onKirim: (teks) => setState(() {
          (_komentarBaru[id] ??= []).add({'nama': 'Kamu', 'teks': teks});
        }),
      ),
    );
  }

  String _waktu(int menit) => menit < 60 ? '$menit menit lalu' : '${menit ~/ 60} jam lalu';

  @override
  Widget build(BuildContext context) {
    final daftar = _daftar;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.pagePadding, AppSpacing.sm, AppSpacing.pagePadding, AppSpacing.xl),
          children: [
            Row(
              children: [
                Expanded(child: Text('Dapur komunitas', style: AppText.h2)),
                AppIconButton(
                  icon: LucideIcons.plus,
                  onPressed: widget.onTambahResep ??
                      () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const TambahResepScreen())),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            _tabBar(),
            const SizedBox(height: AppSpacing.lg),
            if (daftar.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.xl),
                child: Text('Belum ada postingan dari orang yang kamu ikuti.',
                    textAlign: TextAlign.center, style: AppText.caption),
              )
            else
              for (final p in daftar) ...[_kartu(p), const SizedBox(height: AppSpacing.lg)],
          ],
        ),
      ),
      bottomNavigationBar: AppBottomNav(currentIndex: 2, onTap: widget.onNavTap ?? (_) {}),
    );
  }

  Widget _tabBar() {
    return Row(
      spacing: AppSpacing.sm,
      children: [
        for (var i = 0; i < _tab.length; i++)
          GestureDetector(
            onTap: () => setState(() => _tabAktif = i),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.sm),
              decoration: BoxDecoration(
                color: i == _tabAktif ? AppColors.primary : AppColors.surface,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: i == _tabAktif ? AppColors.primary : AppColors.border),
              ),
              child: Text(_tab[i],
                  style: AppText.label
                      .copyWith(color: i == _tabAktif ? AppColors.surface : AppColors.text)),
            ),
          ),
      ],
    );
  }

  Widget _kartu(Map<String, dynamic> p) {
    final id = p['id'] as String;
    final suka = _disukai.contains(id);
    final simpan = _disimpan.contains(id);
    final baru = _komentarBaru[id] ?? const [];
    // komentar terbaru milikmu tampil di kartu; kalau belum ada, pakai komentar teratas
    final komentar = baru.isNotEmpty ? baru.last : p['komentar_teratas'] as Map?;
    final jumlahKomentar = (p['komentar'] as int) + baru.length;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.md,
        children: [
          Row(
            spacing: AppSpacing.md,
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration:
                    const BoxDecoration(color: AppColors.primarySoft, shape: BoxShape.circle),
                child: Text(p['inisial'] as String, style: AppText.label),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(p['nama'] as String, style: AppText.title),
                    Text('${p['peran']} · ${_waktu(p['menit_lalu'] as int)}',
                        style: AppText.caption),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(LucideIcons.ellipsis, size: 20, color: AppColors.muted),
                onPressed: () => _info('Menu postingan segera hadir.'),
              ),
            ],
          ),
          Text(p['teks'] as String, style: AppText.body),
          _foto(p['foto'] as String?, p['resep'] as String),
          Row(
            spacing: AppSpacing.lg,
            children: [
              _tombolKecil(
                LucideIcons.heart,
                '${(p['suka'] as int) + (suka ? 1 : 0)}',
                suka ? AppColors.primary : AppColors.text,
                () => _tukar(_disukai, id),
              ),
              _tombolKecil(LucideIcons.messageCircle, '$jumlahKomentar komentar',
                  AppColors.text, () => _bukaKomentar(p)),
              const Spacer(),
              IconButton(
                icon: Icon(LucideIcons.bookmark,
                    size: 20, color: simpan ? AppColors.primary : AppColors.text),
                onPressed: () => _tukar(_disimpan, id),
              ),
            ],
          ),
          if (komentar != null)
            GestureDetector(
              onTap: () => _bukaKomentar(p),
              child: Text.rich(
              TextSpan(children: [
                TextSpan(
                    text: '${komentar['nama']}: ',
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                TextSpan(text: '${komentar['teks']}'),
              ]),
              style: AppText.bodySmall,
            ),
            ),
        ],
      ),
    );
  }

  // foto dari assets/images; kalau file tidak ketemu, tampil kotak berisi nama resep
  Widget _foto(String? path, String resep) {
    final cadangan = Container(
      height: 180,
      width: double.infinity,
      color: AppColors.primarySoft,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: AppSpacing.sm,
        children: [
          const Icon(LucideIcons.utensils, size: 32, color: AppColors.primary),
          Text(resep, style: AppText.label),
        ],
      ),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: path == null
          ? cadangan
          : Image.asset(
              path,
              height: 180,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => cadangan,
            ),
    );
  }

  Widget _tombolKecil(IconData ikon, String teks, Color warna, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpacing.xs,
          children: [
            Icon(ikon, size: 18, color: warna),
            Text(teks, style: AppText.caption.copyWith(color: warna)),
          ],
        ),
      ),
    );
  }
}

// Panel komentar yang muncul dari bawah layar.
class _PanelKomentar extends StatefulWidget {
  const _PanelKomentar({required this.komentar, required this.onKirim});

  final List<Map<String, String>> komentar;
  final ValueChanged<String> onKirim;

  @override
  State<_PanelKomentar> createState() => _PanelKomentarState();
}

class _PanelKomentarState extends State<_PanelKomentar> {
  final _teks = TextEditingController();
  late final _daftar = [...widget.komentar];

  @override
  void dispose() {
    _teks.dispose();
    super.dispose();
  }

  void _kirim() {
    final teks = _teks.text.trim();
    if (teks.isEmpty) return;
    widget.onKirim(teks);
    setState(() => _daftar.add({'nama': 'Kamu', 'teks': teks}));
    _teks.clear();
  }

  String _inisial(String nama) =>
      nama.split(' ').where((k) => k.isNotEmpty).take(2).map((k) => k[0]).join().toUpperCase();

  @override
  Widget build(BuildContext context) {
    final layar = MediaQuery.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: layar.viewInsets.bottom),
      child: SizedBox(
        height: layar.size.height * 0.6,
        child: Column(
          children: [
            const SizedBox(height: AppSpacing.sm),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Text('Komentar', style: AppText.h3),
            ),
            const Divider(height: 1),
            Expanded(
              child: _daftar.isEmpty
                  ? Center(child: Text('Belum ada komentar. Jadi yang pertama!', style: AppText.caption))
                  : ListView.separated(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      itemCount: _daftar.length,
                      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
                      itemBuilder: (_, i) {
                        final k = _daftar[i];
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: AppSpacing.md,
                          children: [
                            Container(
                              width: 32,
                              height: 32,
                              alignment: Alignment.center,
                              decoration: const BoxDecoration(
                                  color: AppColors.primarySoft, shape: BoxShape.circle),
                              child: Text(_inisial(k['nama']!), style: AppText.tiny.copyWith(
                                  color: AppColors.primaryDark, fontWeight: FontWeight.w700)),
                            ),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(k['nama']!, style: AppText.title.copyWith(fontSize: 13)),
                                  Text(k['teks']!, style: AppText.bodySmall),
                                ],
                              ),
                            ),
                          ],
                        );
                      },
                    ),
            ),
            const Divider(height: 1),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg, AppSpacing.sm, AppSpacing.sm, AppSpacing.sm),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _teks,
                        style: AppText.body,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _kirim(),
                        decoration: InputDecoration(
                          hintText: 'Tulis komentar...',
                          hintStyle: AppText.body.copyWith(color: AppColors.muted),
                          border: InputBorder.none,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(LucideIcons.send, size: 20, color: AppColors.primary),
                      onPressed: _kirim,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
