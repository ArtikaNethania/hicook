import 'package:flutter/widgets.dart';

import 'suara.dart';

// pantau tombol back / X: layar ditutup -> suara HiCook yang lagi ngomong ikut berhenti.
// pindah layar lewat pushReplacement (misal jawaban beruntun) ga lewat sini, jadi suara layar baru aman.
class StopSuaraSaatKembali extends NavigatorObserver {
  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is PageRoute) Suara.stopKarenaKembali();
  }
}

// tiap ketukan di layar (tombol apa pun) langsung menghentikan suara yang lagi dibacain.
// dicek waktu jari diangkat, sebelum onPressed tombolnya jalan, jadi suara baru dari tombol itu tetap kebaca.
// geser/scroll ga dihitung, cuma ketukan pendek.
class StopSuaraSaatKetuk extends StatefulWidget {
  const StopSuaraSaatKetuk({super.key, required this.child});
  final Widget child;

  @override
  State<StopSuaraSaatKetuk> createState() => _StopSuaraSaatKetukState();
}

class _StopSuaraSaatKetukState extends State<StopSuaraSaatKetuk> {
  final _awal = <int, Offset>{};

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (e) => _awal[e.pointer] = e.position,
      onPointerCancel: (e) => _awal.remove(e.pointer),
      onPointerUp: (e) {
        final mulai = _awal.remove(e.pointer);
        if (mulai != null && (e.position - mulai).distance < 18) Suara.stop();
      },
      child: widget.child,
    );
  }
}
