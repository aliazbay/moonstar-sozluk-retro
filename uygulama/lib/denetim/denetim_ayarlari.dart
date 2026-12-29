/// Editörün ayarları (orijinalde MTU.INI). Başlangıç değerleri orijinal
/// dosyadakilerdir.
library;

import 'dart:convert';

import '../dil/dil_motoru.dart';

class DenetimAyarlari {
  // Denetim Opsiyonlar, DLG 2216
  bool paragrafBasi = true;
  bool bilesikIsim = false;
  bool ozelIsimYumusama = true;
  bool cinsIsimKesme = false;
  bool oneriGetirme = true;
  bool yazarkenDenetim = true;
  int sapka = 1;
  int enAzHarf = 2;

  // Genel Tanımlar, DLG 2219
  bool paragrafIsareti = false;
  bool heceleme = true;
  bool sagdanDuzenleme = true;

  // Font, DLG 2
  String font = 'Times New Roman';
  bool kalin = false;
  bool italik = false;
  int punto = 12;

  // Açık sözlükler
  String kullaniciSozluk = 'MTU';
  String kontrolSozluk = '';

  DilAyarlari get dilAyarlari => DilAyarlari(
    ozelIsimYumusama: ozelIsimYumusama,
    bilesikIsimHata: bilesikIsim,
    cinsIsimKesmeHata: cinsIsimKesme,
    sapka: sapka,
    oneriGetirme: oneriGetirme,
    enAzHarf: enAzHarf,
  );

  String yaz() => const JsonEncoder.withIndent('  ').convert({
    'paragrafBasi': paragrafBasi,
    'bilesikIsim': bilesikIsim,
    'ozelIsimYumusama': ozelIsimYumusama,
    'cinsIsimKesme': cinsIsimKesme,
    'oneriGetirme': oneriGetirme,
    'yazarkenDenetim': yazarkenDenetim,
    'sapka': sapka,
    'enAzHarf': enAzHarf,
    'paragrafIsareti': paragrafIsareti,
    'heceleme': heceleme,
    'sagdanDuzenleme': sagdanDuzenleme,
    'font': font,
    'kalin': kalin,
    'italik': italik,
    'punto': punto,
    'kullaniciSozluk': kullaniciSozluk,
    'kontrolSozluk': kontrolSozluk,
  });

  /// Bozuk ya da eksik değerlerin yerinde başlangıç değeri kalır.
  void oku(String metin) {
    final Object? veri;
    try {
      veri = jsonDecode(metin);
    } on FormatException {
      return;
    }
    if (veri is! Map<String, Object?>) return;
    T al<T>(String ad, T eski, [bool Function(T)? uygun]) {
      final deger = (veri as Map<String, Object?>)[ad];
      return deger is T && (uygun == null || uygun(deger)) ? deger : eski;
    }

    paragrafBasi = al('paragrafBasi', paragrafBasi);
    bilesikIsim = al('bilesikIsim', bilesikIsim);
    ozelIsimYumusama = al('ozelIsimYumusama', ozelIsimYumusama);
    cinsIsimKesme = al('cinsIsimKesme', cinsIsimKesme);
    oneriGetirme = al('oneriGetirme', oneriGetirme);
    yazarkenDenetim = al('yazarkenDenetim', yazarkenDenetim);
    sapka = al('sapka', sapka, (n) => n >= 0 && n <= 2);
    enAzHarf = al('enAzHarf', enAzHarf, (n) => n >= 1 && n <= 4);
    paragrafIsareti = al('paragrafIsareti', paragrafIsareti);
    heceleme = al('heceleme', heceleme);
    sagdanDuzenleme = al('sagdanDuzenleme', sagdanDuzenleme);
    font = al('font', font);
    kalin = al('kalin', kalin);
    italik = al('italik', italik);
    punto = al('punto', punto, (n) => n >= 6 && n <= 127);
    kullaniciSozluk = al('kullaniciSozluk', kullaniciSozluk);
    kontrolSozluk = al('kontrolSozluk', kontrolSozluk);
  }
}
