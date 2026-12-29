/// Denetim editörünün metin işlemleri: Türkçe büyük/küçük harf, bulma ve
/// değiştirme, paragraf işlemleri, istatistik. MTU.EXE'nin 5. kod kesiminden;
/// parantez içindeki adresler oradaki işlevlerdir. Metinde paragraflar '\n' ile
/// ayrılır, yerler harf sırasıdır.
library;

import 'dil_tablolari.dart';

typedef Aralik = ({int bas, int son});

final _koddanHarf = {for (final MapEntry(:key, :value) in harfKodlari.entries) value: key};

String _harfiCevir(String ch, bool buyuk) {
  final kod = harfKodlari[ch];
  if (kod == null) return ch;
  return _koddanHarf[buyuk ? kod | 0x80 : kod & 0x7f] ?? ch;
}

String buyukHarf(String metin) => [for (final ch in metin.split('')) _harfiCevir(ch, true)].join();
String kucukHarf(String metin) => [for (final ch in metin.split('')) _harfiCevir(ch, false)].join();

/// Harf ya da kesme; [sozcukBul] ve denetim bunları sözcüğe katar.
bool harfMi(String ch) => harfKodlari.containsKey(ch) && ch != "'";

/// İmlecin üzerinde ya da hemen sağında durduğu sözcük. Kesme yalnız harfler
/// arasındaysa sözcüğe girer.
Aralik? imlectekiSozcuk(String metin, int yer) {
  bool icinde(int i) =>
      i >= 0 &&
      i < metin.length &&
      (harfMi(metin[i]) ||
          metin[i] == "'" && i > 0 && i + 1 < metin.length && harfMi(metin[i - 1]) && harfMi(metin[i + 1]));
  var bas = yer, son = yer;
  while (icinde(bas - 1)) {
    bas--;
  }
  while (icinde(son)) {
    son++;
  }
  return bas == son ? null : (bas: bas, son: son);
}

// ---- Bul ve Değiştir (0x43e8) ----

class BulmaSecenekleri {
  const BulmaSecenekleri({this.tekKelime = false, this.buyukKucuk = true, this.buldugunGibi = true});

  final bool tekKelime;

  /// Büyük ve küçük harf ayrımı yapılmaz.
  final bool buyukKucuk;

  /// Yerine konan, bulunanın büyük harf düzenini alır.
  final bool buldugunGibi;
}

/// Bulmada sözcüğün parçası sayılanlar (0x4833): rakam, a-z ve ASCII dışı.
bool _sozcukHarfi(int c) => c >= 0x30 && c <= 0x39 || c >= 0x41 && c <= 0x5a || c >= 0x61 && c <= 0x7a || c >= 0x80;

/// [yer]den sona doğru ilk bulunan (0x47b5); başa dönmez.
Aralik? metindeBul(String metin, String aranan, int yer, BulmaSecenekleri secenek) {
  if (aranan.isEmpty) return null;
  if (secenek.buyukKucuk) {
    metin = buyukHarf(metin);
    aranan = buyukHarf(aranan);
  }
  for (var i = metin.indexOf(aranan, yer); i >= 0; i = metin.indexOf(aranan, i + 1)) {
    final son = i + aranan.length;
    if (secenek.tekKelime) {
      if (i > 0 && _sozcukHarfi(metin.codeUnitAt(i - 1))) continue;
      if (son < metin.length && _sozcukHarfi(metin.codeUnitAt(son))) continue;
    }
    return (bas: i, son: son);
  }
  return null;
}

/// 0x490b: "Bulduğun gibi değiştir" seçiliyse bulunan tamamı büyükse büyük, baş
/// harfi büyükse baş harfi büyük, değilse küçük yazılır.
String yerineKonacak(String bulunan, String yeni, BulmaSecenekleri secenek) {
  if (!secenek.buldugunGibi || yeni.isEmpty || bulunan.isEmpty) return yeni;
  final buyuk = buyukHarf(bulunan);
  if (buyuk == bulunan) return buyukHarf(yeni);
  if (buyuk[0] != bulunan[0]) return kucukHarf(yeni);
  return buyukHarf(yeni[0]) + kucukHarf(yeni.substring(1));
}

/// [yer]den sona kadar hepsini değiştirir. Son değiştirileni de döndürür;
/// hiçbiri bulunamazsa null.
({String metin, Aralik son})? hepsiniDegistir(
  String metin,
  String aranan,
  String yeni,
  int yer,
  BulmaSecenekleri secenek,
) {
  final sonuc = StringBuffer(metin.substring(0, yer));
  Aralik? son;
  var islenen = yer;
  for (var b = metindeBul(metin, aranan, yer, secenek); b != null; b = metindeBul(metin, aranan, b.son, secenek)) {
    sonuc.write(metin.substring(islenen, b.bas));
    final konan = yerineKonacak(metin.substring(b.bas, b.son), yeni, secenek);
    son = (bas: sonuc.length, son: sonuc.length + konan.length);
    sonuc.write(konan);
    islenen = b.son;
  }
  if (son == null) return null;
  sonuc.write(metin.substring(islenen));
  return (metin: sonuc.toString(), son: son);
}

// ---- Paragraflar ----

/// Seçimin değdiği paragrafların tamamı.
Aralik paragrafAraligi(String metin, int bas, int son) {
  final b = bas == 0 ? 0 : metin.lastIndexOf('\n', bas - 1) + 1;
  final s = metin.indexOf('\n', son > bas && metin[son - 1] == '\n' ? son - 1 : son);
  return (bas: b, son: s < 0 ? metin.length : s);
}

/// Tek paragraf yap (0x5a29): boş paragrafa kadar olanlar birleşir; satır
/// sonunda bölünmüş sözcüğün tiresi kalkar.
String tekParagrafYap(String metin) {
  final sonuc = <String>[];
  var acik = '';
  void bitir() {
    if (acik.isEmpty) return;
    sonuc.add(acik.endsWith(' ') ? acik.substring(0, acik.length - 1) : acik);
    acik = '';
  }

  for (final p in metin.split('\n')) {
    if (p.isEmpty) {
      bitir();
      sonuc.add('');
    } else if (p.endsWith(' ')) {
      acik += p;
    } else if (p.length > 4 && p.endsWith('-') && harfMi(p[p.length - 2])) {
      acik += p.substring(0, p.length - 1);
    } else {
      acik += '$p ';
    }
  }
  bitir();
  return sonuc.join('\n');
}

/// Paragraf sıralama (0x5bdb): [alan]ıncı (1'den) sıralama alanından başlayarak,
/// Türk alfabesine göre. Alanı olmayan paragraflar öne geçer.
String paragraflariSirala(String metin, {int alan = 1, String ayirac = '\t'}) {
  String anahtar(String p) {
    for (var i = 1; i < alan; i++) {
      final yer = p.indexOf(ayirac);
      if (yer < 0) return '';
      p = p.substring(yer + ayirac.length);
    }
    return p;
  }

  final sirali = [for (final (i, p) in metin.split('\n').indexed) (i, anahtar(p), p)]
    ..sort((x, y) {
      final fark = _duzenKarsilastir(x.$2, y.$2);
      return fark != 0 ? fark : x.$1 - y.$1;
    });
  return [for (final (_, _, p) in sirali) p].join('\n');
}

int _duzenKarsilastir(String x, String y) {
  for (var i = 0; i < x.length && i < y.length; i++) {
    final fark = siralamaDuzeni.indexOf(x[i]) - siralamaDuzeni.indexOf(y[i]);
    if (fark != 0) return fark;
  }
  return x.length - y.length;
}

// ---- Metin İstatistik (0x562b) ----

class MetinIstatistigi {
  MetinIstatistigi(String metin)
    : paragraf = '\n'.allMatches(metin).length + 1,
      harf = metin.length - '\n'.allMatches(metin).length,
      kelime = RegExp(r'[^ \t\n]+').allMatches(metin).length;

  final int paragraf, harf, kelime;

  /// Dosyada her paragrafın sonunda iki bayt (CR LF), sonunda bir bayt var.
  int get dosyaBoyu => harf + 2 * paragraf + 1;
}
