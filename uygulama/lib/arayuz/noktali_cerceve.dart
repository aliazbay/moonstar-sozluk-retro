/// Windows'un odaktaki öğenin çevresine çizdiği noktalı çerçeve.
library;

import 'package:flutter/widgets.dart';

import 'win31.dart';

const double _k = 1.0 * goruntuKatsayisi;

class NoktaliCerceve extends CustomPainter {
  const NoktaliCerceve();

  @override
  void paint(Canvas canvas, Size size) {
    final en = (size.width / _k).floor(), boy = (size.height / _k).floor();
    final boya = Paint()
      ..color = renkKaraKenar
      ..isAntiAlias = false;
    for (var y = 0; y < boy; y++) {
      for (var x = 0; x < en; x++) {
        final kenar = x == 0 || y == 0 || x == en - 1 || y == boy - 1;
        if (kenar && (x + y).isOdd) canvas.drawRect(Rect.fromLTWH(x * _k, y * _k, _k, _k), boya);
      }
    }
  }

  @override
  bool shouldRepaint(NoktaliCerceve eski) => false;
}
