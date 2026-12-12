import 'package:material_ui/material_ui.dart';

import 'discovery_screen.dart';
import 'home_screen.dart';
import 'komunitas_screen.dart';
import 'profil_screen.dart';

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

  void _pindah(int i) {
    if (i != _tab) setState(() => _tab = i);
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
        ProfilScreen(onNavTap: _pindah),
      ],
    );
  }
}
