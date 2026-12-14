import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../data/dummy/dummy_favorit.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';
import '../widgets/ikon_bookmark.dart';
import '../widgets/widgets.dart';

typedef MuatFavorit = Future<List<Map<String, dynamic>>> Function();

// Layar 13: Bookmark (Resep tersimpan)
//
// Data diambil lewat [muatFavorit]. Kalau tidak diisi, dipakai data dummy.
// Nanti isi dengan fungsi dari hicook_service.dart (GET /favorit), dan [hapusFavorit]
// dengan DELETE /favorit/{id}, tanpa mengubah tampilan.
class BookmarkScreen extends StatefulWidget {
  const BookmarkScreen({
    super.key,
    this.muatFavorit,
    this.hapusFavorit,
    this.onBack,
    this.onNavTap,
    this.onJelajah,
    this.onBukaResep,
  });

  final MuatFavorit? muatFavorit;
  final Future<void> Function(String id)? hapusFavorit;
  final VoidCallback? onBack;
  final ValueChanged<int>? onNavTap;
  final VoidCallback? onJelajah;
  final ValueChanged<String>? onBukaResep;

  @override
  State<BookmarkScreen> createState() => _BookmarkScreenState();
}

class _BookmarkScreenState extends State<BookmarkScreen> {
  List<Map<String, dynamic>> _semua = [];
  bool _memuat = true;
  String? _galat;
  int _filter = 0; // 0 = Semua, 1 = Favorit

  @override
  void initState() {
    super.initState();
    _muat();
  }

  static Future<List<Map<String, dynamic>>> _dataDummy() async => dummyFavorit;

  Future<void> _muat() async {
    setState(() {
      _memuat = true;
      _galat = null;
    });
    try {
      final data = await (widget.muatFavorit ?? _dataDummy)();
      if (!mounted) return;
      setState(() {
        _semua = List.of(data);
        _memuat = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _galat = 'Resep tersimpan belum bisa dimuat. Cek sambungan ke server.';
        _memuat = false;
      });
    }
  }

  List<Map<String, dynamic>> get _tampil =>
      _filter == 1 ? _semua.where((r) => r['favorit'] == true).toList() : _semua;

  Future<void> _hapus(Map<String, dynamic> resep) async {
    setState(() => _semua.remove(resep));
    try {
      await widget.hapusFavorit?.call(resep['id'] as String);
    } catch (_) {
      if (!mounted) return;
      setState(() => _semua.add(resep)); // batalkan kalau server gagal
      _info('Gagal menghapus bookmark. Coba lagi.');
    }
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

  @override
  Widget build(BuildContext context) {
    final jumlahFavorit = _semua.where((r) => r['favorit'] == true).length;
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
                Expanded(child: Text('Resep tersimpan', style: AppText.h2)),
                AppIconButton(
                  icon: LucideIcons.search,
                  onPressed: () => _info('Pencarian bookmark segera hadir.'),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text('Ide enak, disimpan untuk waktu yang tepat.', style: AppText.body.copyWith(color: AppColors.muted)),
            const SizedBox(height: AppSpacing.lg),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                _Chip(label: 'Semua · ${_semua.length}', aktif: _filter == 0, onTap: () => setState(() => _filter = 0)),
                _Chip(label: 'Favorit · $jumlahFavorit', aktif: _filter == 1, onTap: () => setState(() => _filter = 1)),
                _Chip(
                  label: 'Koleksi',
                  icon: LucideIcons.plus,
                  aktif: false,
                  onTap: () => _info('Koleksi segera hadir.'),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            ..._isi(),
          ],
        ),
      ),
      bottomNavigationBar: AppBottomNav(currentIndex: 3, onTap: widget.onNavTap ?? (_) {}),
    );
  }

  List<Widget> _isi() {
    if (_memuat) {
      return const [
        Padding(
          padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
          child: Center(child: CircularProgressIndicator(color: AppColors.primary)),
        ),
      ];
    }
    if (_galat != null) {
      return [
        Text(_galat!, style: AppText.body.copyWith(color: AppColors.muted)),
        const SizedBox(height: AppSpacing.md),
        AppButton(label: 'Coba lagi', icon: LucideIcons.refreshCw, onPressed: _muat),
      ];
    }
    final daftar = _tampil;
    return [
      if (daftar.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
          child: Text('Belum ada resep di sini. Simpan resep dengan ikon bookmark atau ucapkan "simpan resep ini".',
              style: AppText.body.copyWith(color: AppColors.muted)),
        ),
      for (final r in daftar) ...[
        _BarisResep(
          resep: r,
          onTap: () => widget.onBukaResep?.call(r['id'] as String),
          onHapus: () => _hapus(r),
        ),
        const SizedBox(height: AppSpacing.md),
      ],
      _KartuKoleksiKosong(onJelajah: widget.onJelajah ?? () => _info('Layar Jelajah dibuat Aika.')),
    ];
  }
}

// chip filter bulat (Semua, Favorit, + Koleksi)
class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.aktif, required this.onTap, this.icon});

  final String label;
  final bool aktif;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final fg = aktif ? AppColors.surface : AppColors.heading;
    return Material(
      color: aktif ? AppColors.primary : AppColors.surface,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Container(
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: aktif ? AppColors.primary : AppColors.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: AppSpacing.xs,
            children: [
              if (icon != null) Icon(icon, size: 16, color: fg),
              Text(label, style: AppText.body.copyWith(fontWeight: FontWeight.w700, color: fg)),
            ],
          ),
        ),
      ),
    );
  }
}

// satu baris resep tersimpan: foto kiri, judul + info, ikon bookmark kanan
class _BarisResep extends StatelessWidget {
  const _BarisResep({required this.resep, required this.onTap, required this.onHapus});

  final Map<String, dynamic> resep;
  final VoidCallback onTap;
  final VoidCallback onHapus;

  @override
  Widget build(BuildContext context) {
    final rating = (resep['rating'] as num?)?.toStringAsFixed(1).replaceAll('.', ',');
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: Row(
            spacing: AppSpacing.md,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.md),
                child: SizedBox(width: 88, height: 88, child: _foto(resep['foto'] as String?)),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpacing.xs,
                  children: [
                    Text(resep['judul'] as String,
                        style: AppText.title, maxLines: 2, overflow: TextOverflow.ellipsis),
                    Row(
                      spacing: AppSpacing.xs,
                      children: [
                        const Icon(LucideIcons.clock3, size: 12, color: AppColors.muted),
                        Flexible(child: Text('${resep['waktu']} · ${resep['porsi']} porsi', style: AppText.caption)),
                      ],
                    ),
                    Text(rating != null ? '★ $rating · ${resep['tingkat']}' : '♥ ${resep['loves']} suka',
                        style: AppText.caption.copyWith(
                            color: AppColors.primaryDark, fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Hapus dari bookmark',
                onPressed: onHapus,
                icon: const IkonBookmarkIsi(size: 22, color: AppColors.primary),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _foto(String? asset) {
    final kosong = Container(
      color: AppColors.primarySoft,
      child: const Center(child: Icon(LucideIcons.chefHat, color: AppColors.primary, size: 28)),
    );
    if (asset == null) return kosong;
    return Image.asset(asset, fit: BoxFit.cover, errorBuilder: (_, _, _) => kosong);
  }
}

// kartu ajakan di akhir daftar: koleksi "Mau dicoba" masih kosong
class _KartuKoleksiKosong extends StatelessWidget {
  const _KartuKoleksiKosong({required this.onJelajah});

  final VoidCallback onJelajah;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Row(
        spacing: AppSpacing.md,
        children: [
          Image.asset(
            'assets/images/chef.png',
            width: 64,
            height: 64,
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => Container(
              width: 56,
              height: 56,
              decoration: const BoxDecoration(color: AppColors.surface, shape: BoxShape.circle),
              child: const Icon(LucideIcons.chefHat, size: 28, color: AppColors.primary),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.xs,
              children: [
                Text('Koleksi "Mau dicoba" masih kosong', style: AppText.title),
                Text('Temukan resep yang bikin penasaran.', style: AppText.caption),
                InkWell(
                  onTap: onJelajah,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                    child: Text('Jelajahi resep →', style: AppText.link),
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
