/// Orijinal resimlerin noktaları yalnız tam sayı katlarında düzgün büyür.
library;

import 'dart:math';

import 'package:flutter/widgets.dart';

import 'win31.dart';

/// Ekranın ölçeği, içerik ([goruntuKatsayisi]) tam sayı kat çizilecek kadar
/// küçültülür: Windows'un %125'inde 1, %150'sinde 1,5. Aynısı pencere boyları
/// için windows/runner/pencere_yoneticisi.cpp'de. macOS'un 1 ve 2'si değişmez.
double tamKatOlcek(double olcek) =>
    max((olcek * goruntuKatsayisi + 1e-6).floorToDouble(), goruntuKatsayisi) / goruntuKatsayisi;

class TamKatOlcek extends StatelessWidget {
  const TamKatOlcek({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final ekran = MediaQuery.of(context);
    final olcek = tamKatOlcek(ekran.devicePixelRatio);
    final boyut = ekran.size * (ekran.devicePixelRatio / olcek);
    return MediaQuery(
      data: ekran.copyWith(size: boyut, devicePixelRatio: olcek),
      child: FittedBox(
        child: SizedBox.fromSize(size: boyut, child: child),
      ),
    );
  }
}
