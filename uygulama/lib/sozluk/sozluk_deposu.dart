import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import 'kelime_girdisi.dart';

class SozlukDeposu {
  static List<KelimeGirdisi>? _onbellek;

  static Future<List<KelimeGirdisi>> yukle() async {
    final onbellek = _onbellek;
    if (onbellek != null) return onbellek;
    // rootBundle.loadString, 50 KB'tan büyük dosyalarda çözmeyi ayrı bir
    // isolate'e taşıyor (compute()); bu hem gereksiz hem de flutter test'in
    // sahte zaman akışıyla kilitlenebiliyor. TSV ~925 KB olduğundan baytları
    // kendimiz okuyup burada çözüyoruz.
    final veri = await rootBundle.load('assets/veri/ingilizce-turkce.tsv');
    final icerik = utf8.decode(veri.buffer.asUint8List(veri.offsetInBytes, veri.lengthInBytes));
    final girdiler = KelimeGirdisi.tsvDen(icerik);
    _onbellek = girdiler;
    return girdiler;
  }

  /// Verilen önekle (büyük/küçük harf duyarsız) başlayan girdilerin, orijinal
  /// sıraları korunarak, `girdiler` listesindeki indekslerini döndürür.
  /// Önek boşsa tüm liste döner. Sözcükler İngilizce olduğundan standart
  /// toLowerCase burada güvenli (Türkçe I/ı, İ/i sorunu yalnızca Türkçe
  /// başlıklı listelerde geçerli).
  static List<int> onekeGoreSuz(List<KelimeGirdisi> girdiler, String onek) {
    if (onek.isEmpty) {
      return List<int>.generate(girdiler.length, (i) => i);
    }
    final aranan = onek.toLowerCase();
    final sonuc = <int>[];
    for (var i = 0; i < girdiler.length; i++) {
      if (girdiler[i].ingilizce.toLowerCase().startsWith(aranan)) {
        sonuc.add(i);
      }
    }
    return sonuc;
  }
}
