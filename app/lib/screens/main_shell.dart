import 'package:material_ui/material_ui.dart';

import '../data/dummy/sample_recipes.dart';
import '../services/hicook_service.dart';
import '../services/wake_global.dart';
import 'bookmark_screen.dart';
import 'discovery_screen.dart';
import 'home_screen.dart';
import 'komunitas_screen.dart';
import 'profil_screen.dart';
import 'recipe_detail_screen.dart';

// pengatur 4 tab di bottom nav: Beranda, Jelajah, Komunitas, Profil
// tiap layar tab punya bottom nav sendiri, di sini cuma ganti layar yang tampil
class MainShell extends StatefulWidget {
  const MainShell({super.key, this.tabAwal = 0});

  final int tabAwal;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  late int _tab = widget.tabAwal;

  @override
  void initState() {
    super.initState();
    WakeGlobal.i.mulai(); // dari sini "Hi Cook" bisa dipanggil di layar mana aja
  }

  void _pindah(int i) {
    if (i == 3) HiCookService.i.segarkanJumlah(); // angka "Tersimpan" di Profil
    if (i != _tab) setState(() => _tab = i);
  }

  // "Resep tersimpan" di Profil. kalau server nyambung, isinya bookmark dari server
  bool _bookmarkTerbuka = false;

  void _bukaBookmark() {
    if (_bookmarkTerbuka) return; // ketuk dua kali jangan numpuk dua layar
    _bookmarkTerbuka = true;
    final hc = HiCookService.i;
    final nav = Navigator.of(context);
    void tutupLalu(int tab) {
      nav.popUntil((route) => route.isFirst); // tutup semua layar di atas tab, bukan cuma satu
      _pindah(tab);
    }

    nav.push(MaterialPageRoute(
      builder: (_) => BookmarkScreen(
        // server mati dan belum ada yang disimpan -> data contoh bawaan layar
        muatFavorit: (hc.online || hc.favoritLokal.isNotEmpty) ? hc.daftarSemuaFavorit : null,
        hapusFavorit: (id) async {
          if (id.startsWith('lokal:')) {
            hc.favoritLokal.remove(id.substring(6));
            await hc.segarkanJumlah();
          } else {
            await hc.simpanFavorit(id, false);
            await hc.segarkanJumlah();
          }
        },
        onBukaResep: (id) {
          final lokal = id.startsWith('lokal:') ? hc.favoritLokal[id.substring(6)] : null;
          nav.push(MaterialPageRoute(
            // resep server: judul & isinya diambil ulang dari server di layar detail
            builder: (_) => RecipeDetailScreen(
                resep: lokal ?? Resep(id: id, judul: 'Memuat resep...', favorit: true)),
          ));
        },
        onJelajah: () => tutupLalu(1),
        onNavTap: tutupLalu,
      ),
    )).whenComplete(() => _bookmarkTerbuka = false);
  }

  @override
  Widget build(BuildContext context) {
    // IndexedStack biar posisi scroll & isian tiap tab ga ke-reset waktu pindah
    return IndexedStack(
      index: _tab,
      children: [
        HomeScreen(onNavTap: _pindah),
        DiscoveryScreen(onNavTap: _pindah),
        KomunitasScreen(onNavTap: _pindah),
        ProfilScreen(onNavTap: _pindah, onResepTersimpan: _bukaBookmark),
      ],
    );
  }
}
