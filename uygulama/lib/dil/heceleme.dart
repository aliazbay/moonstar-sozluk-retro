/// Satır sonunda heceleme: MTU.EXE'nin kendi kuralı (4. kesim 0x981) ve satır
/// bölmesi (5. kesim 0x1d73). Dilbilgisine uymayan sonuçlar da orijinaldeki
/// gibidir: "dikkat-in", "e-lekt-rik" (satır sonunda tek harf kalmaz).
library;

import 'package:characters/characters.dart';

import 'dil_tablolari.dart';

/// Tireden önce ve sonra en az bu kadar harf kalır (MTU.INI 0x10).
const _enAzHarf = 2;

const _unlu = 1, _unsuz = 0, _harfDegil = 2;

final _turler = <String, int>{
  for (final c in heceUnluleri.split('')) c: _unlu,
  for (final c in heceUnsuzleri.split('')) c: _unsuz,
};

String _kucuk(String harf) => kodHarfleri[(harfKodlari[harf] ?? -1) & 0x7f] ?? harf;

/// Sözcüğün bölünebileceği yerler (baştan harf sayısı), sondan başa.
List<int> heceYerleri(String sozcuk) {
  final harfler = sozcuk.split('');
  if (harfler.length >= 50) return const [];
  final istisna = heceIstisnalari[harfler.map(_kucuk).join()];
  if (istisna != null) return istisna;

  final tur = [for (final h in harfler) _turler[h] ?? _harfDegil];
  final yerler = <int>[];
  var son = tur.length - 1;
  while (son > 2) {
    // Orijinal burada PR, TR ve WR'yi ayırmamak istiyor ama harfleri kendi
    // kodlarına çevirdikten sonra karşılaştırdığı için hiç tutmuyor.
    final yer = switch ((tur[son - 2], tur[son - 1], tur[son])) {
      (_unsuz, _unlu, _unsuz) =>
        son < 5 || tur[son - 3] == _unsuz
            ? son - 2
            : tur[son - 4] != _unsuz
            ? son - 3
            : _kucuk(harfler[son - 5]) == _kucuk(harfler[son - 4])
            ? son - 1
            : son - 2,
      (_unlu, _unlu, _unsuz) || (_unsuz, _unsuz, _unlu) => son - 1,
      (_unlu, _unsuz, _unlu) => tur[son - 3] == _unlu ? son - 2 : son - 1,
      (_unsuz, _unlu, _unlu) => son - 2,
      _ => null,
    };
    if (yer == null) {
      son--;
      continue;
    }
    yerler.add(yer);
    son = yer - 1;
  }
  return yerler;
}

/// [son], sonraki satırın başı; [tire] ise satır bölünmüş bir sözcükle biter.
typedef Satir = ({int bas, int son, bool tire});

bool satirBoslugu(String harf) => harf == ' ' || harf == '\t';

/// Satır sonu içermeyen [paragraf]'ı [genislik]'e böler. [en], bir karakterin
/// genişliğidir. Boşluklar taşabilir, satıra sığmayan sözcük hecelenir.
///
/// Sekme, orijinalden farklı olarak, boşluk gibi bölünme yeri sayılır.
List<Satir> satirlaraBol(String paragraf, double genislik, double Function(String harf) en) {
  double olc(int bas, int son) => paragraf.substring(bas, son).characters.fold(0, (t, h) => t + en(h));

  /// [bas]'ta başlayan sözcüğün, tiresiyle birlikte sığan en uzun parçası.
  int hece(int bas, double x, int sigan) {
    var son = bas;
    while (son < paragraf.length && !satirBoslugu(paragraf[son])) {
      son++;
    }
    for (final yer in heceYerleri(paragraf.substring(bas, son))) {
      if (yer < _enAzHarf || son - bas - yer < _enAzHarf || yer >= sigan) continue;
      final parca = x + olc(bas, bas + yer);
      if (parca < genislik && parca + en('-') <= genislik) return yer;
    }
    return 0;
  }

  final satirlar = <Satir>[];
  var bas = 0, sozcukBasi = 0, i = 0;
  var x = 0.0, sozcukX = 0.0;
  for (final h in paragraf.characters) {
    final onceki = i;
    i += h.length;
    final w = en(h);
    x += w;
    if (satirBoslugu(h)) {
      sozcukBasi = i;
      sozcukX = x;
      continue;
    }
    if (x <= genislik || onceki == bas) continue;

    var kesme = sozcukBasi > bas ? sozcukBasi : onceki;
    final sigan = onceki - sozcukBasi;
    final yer = x - w <= genislik && sigan >= _enAzHarf ? hece(sozcukBasi, sozcukX, sigan) : 0;
    if (yer > 0) kesme = sozcukBasi + yer;
    satirlar.add((bas: bas, son: kesme, tire: yer > 0));
    bas = sozcukBasi = kesme;
    sozcukX = 0;
    x = olc(kesme, i);
  }
  satirlar.add((bas: bas, son: paragraf.length, tire: false));
  return satirlar;
}
