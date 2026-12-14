import 'dart:ui';

import 'package:flutter/widgets.dart';

// ikon bookmark yang tengahnya terisi penuh (ikon Lucide cuma ada versi garis).
// bentuknya sama persis dengan LucideIcons.bookmark, jadi bisa gantian dipakai.
class IkonBookmarkIsi extends StatelessWidget {
  const IkonBookmarkIsi({super.key, required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _LukisBookmark(color));
}

class _LukisBookmark extends CustomPainter {
  _LukisBookmark(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / 24; // bentuk digambar di kotak 24x24 seperti ikon Lucide
    final p = Path()
      ..moveTo(19 * k, 21 * k)
      ..lineTo(12 * k, 17 * k)
      ..lineTo(5 * k, 21 * k)
      ..lineTo(5 * k, 5 * k)
      ..arcToPoint(Offset(7 * k, 3 * k), radius: Radius.circular(2 * k))
      ..lineTo(17 * k, 3 * k)
      ..arcToPoint(Offset(19 * k, 5 * k), radius: Radius.circular(2 * k))
      ..close();
    canvas.drawPath(p, Paint()..color = color..style = PaintingStyle.fill);
    // pinggirnya sedikit dibulatkan biar mirip ikon aslinya
    canvas.drawPath(
        p,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2 * k
          ..strokeJoin = StrokeJoin.round);
  }

  @override
  bool shouldRepaint(_LukisBookmark old) => old.color != color;
}
