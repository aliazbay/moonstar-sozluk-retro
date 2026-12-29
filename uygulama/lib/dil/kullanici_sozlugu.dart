/// Kullanıcı ve kontrol sözlükleri: listeleme, ekleme, silme. MTU.EXE'nin 3.
/// kod kesiminden (0x3ece-0x4b29) aktarıldı.
///
/// Son harfi yumuşayan sözcük iki kayıt tutar ("kitap" ve "kitab"): listede
/// yalnız ikincisi, "kitap(b)" olarak görünür; ikisi birlikte silinir.
part of 'dil_motoru.dart';

typedef SozlukKaydi = ({Uint8List harfler, int sinif});

/// DLG 2211'deki "Sözcük Tipleri", {K1}-{K6}.
enum SozcukTipi {
  cinsIsim,
  ozelIsimCanli,
  ozelIsimCansiz,
  fiil,
  kisaltma,
  noktaliKisaltma;

  String get kisaAd => '{K${index + 1}}';
}

/// Eklenen sözcüğün ekleri nasıl alacağını soran iki pencerenin içeriği.
class EkSorusu {
  const EkSorusu(this.ornekler, this.secili, this.yumusamis);

  /// DLG 2212: "kitapdü" ... "kitapydı". Son üç harf ektir.
  final List<String> ornekler;
  final int secili;

  /// DLG 701: "kitap, kitab"; son harf yumuşayamıyorsa null.
  final String? yumusamis;
}

const _ekOrnekleri = ['dü ', 'du ', 'di ', 'dı ', 'tü ', 'tu ', 'ti ', 'tı ', 'ydü', 'ydu', 'ydi', 'ydı'];

/// Yumuşamış son harf -> asıl harf (0x4002, 0x4255). Fiilde daralan ünlü de öyle.
const _asilSonHarf = {0x01: 0x13, 0x02: 0x03, 0x04: 0x18, 0x08: 0x0d, 0x0a: 0x00, 0x19: 0x00};

extension KullaniciSozlugu on DilMotoru {
  /// Programla gelen sözlüğün (MTU.SOZ) kopyası.
  List<SozlukKaydi> asilKullanici() => List.of(_asilKullanici);

  /// Listede görünenler ve kayıt yerleri (0x3ece).
  List<(String, int)> sozlukOgeleri(List<SozlukKaydi> sozluk) => [
    for (final (i, k) in sozluk.indexed)
      if (_eslikBiti(k.sinif) != 1) (_ogeMetni(k), i),
  ];

  /// 1 ise yumuşayan bir sözcüğün asıl, 2 ise yumuşamış kaydı.
  int _eslikBiti(int sinif) {
    final c = _siniflar[4 * sinif + 2], isim = (c >> 2) & 3;
    return isim != 0 ? isim : (c >> 4) & 3;
  }

  String _ogeMetni(SozlukKaydi k) {
    final metin = _kayitMetni(k);
    if (_eslikBiti(k.sinif) != 2) return metin;
    final asil = DilMotoru.metneCevir([_asilSonHarf[k.harfler.last & 0x7f] ?? 0x05]);
    return '${metin.substring(0, metin.length - 1)}$asil(${metin[metin.length - 1]})';
  }

  /// 0x38cd: özel ismin baş harfi büyük, noktalı kısaltmanın sonu noktalı.
  String _kayitMetni(SozlukKaydi k, [List<int> on = const []]) {
    final a = _siniflar[4 * k.sinif], b = _siniflar[4 * k.sinif + 1];
    final kod = [...on, ...k.harfler];
    if (a & 0x40 != 0) {
      for (var i = 0; i < 2 && i < kod.length; i++) {
        if (kod[i] == 0 || kod[i] == 0xb || kod[i] == 0x1a) kod[i] |= 0x20;
      }
    }
    if (b & 1 != 0) kod[0] |= 0x80;
    return DilMotoru.metneCevir(kod) + (b & 0x84 == 0x84 ? '.' : '');
  }

  /// 0x40a7
  SozcukTipi tipi(SozlukKaydi k) {
    final a = _siniflar[4 * k.sinif], b = _siniflar[4 * k.sinif + 1];
    if (b & 0x80 != 0) return b & 4 != 0 ? SozcukTipi.noktaliKisaltma : SozcukTipi.kisaltma;
    if (b & 0x40 == 0) return SozcukTipi.fiil;
    if (b & 1 == 0) return SozcukTipi.cinsIsim;
    return a & 4 != 0 ? SozcukTipi.ozelIsimCansiz : SozcukTipi.ozelIsimCanli;
  }

  static bool eklenebilir(String metin) =>
      metin.isNotEmpty && metin.length <= 23 && metin.split('').every(harfKodlari.containsKey);

  static List<int> _kucuk(String metin) => [for (final ch in metin.split('')) harfKodlari[ch]! & 0x7f];

  /// Sondan ilk ünlünün uyum sınıfı (ü, u, i, ı).
  static int _uyumSinifi(List<int> kod) {
    for (final k in kod.reversed) {
      final s = sesBilgisi[k & 31];
      if (s & 0x80 == 0) return s & 3;
    }
    return 0;
  }

  /// Fiilde ve noktalı kısaltmada sorulmaz: null.
  EkSorusu? ekSorusu(String metin, SozcukTipi tip) {
    if (tip == SozcukTipi.fiil || tip == SozcukTipi.noktaliKisaltma) return null;
    final kod = _kucuk(metin), son = sesBilgisi[kod.last & 31];
    final sesGrubu = son & 0x80 == 0
        ? 2
        : son & 0x40 != 0
        ? 1
        : 0;
    var yazilis = metin;
    if (tip != SozcukTipi.kisaltma) {
      final ozel = tip != SozcukTipi.cinsIsim;
      yazilis = DilMotoru.metneCevir([for (final (i, k) in kod.indexed) ozel && i == 0 ? k | 0x80 : k]);
    }
    final yumusak = _yumusakHarf(son);
    final kesme = tip == SozcukTipi.cinsIsim ? '' : "'";
    return EkSorusu(
      [for (final ek in _ekOrnekleri) '$yazilis$kesme$ek'],
      4 * sesGrubu + _uyumSinifi(kod),
      tip == SozcukTipi.kisaltma || yumusak == null
          ? null
          : '$yazilis, ${yazilis.substring(0, yazilis.length - 1)}${DilMotoru.metneCevir([yumusak])}',
    );
  }

  /// p, ç, t, k -> b, c, d, ğ (0x44b2)
  static int? _yumusakHarf(int son) => son & 0x80 != 0 && son & 0x3f != 0 ? son & 0x3f : null;

  /// 0x42fc. [ek], [ekSorusu] örneklerinden seçilen; [yumusar], ikinci sorunun
  /// yanıtı. Sözcüğün listede görünen kaydının yerini, zaten varsa -1 döndürür.
  int sozcukEkle(List<SozlukKaydi> sozluk, String metin, SozcukTipi tip, {int ek = 0, bool yumusar = false}) {
    final kod = tip.index >= SozcukTipi.kisaltma.index
        ? [for (final ch in metin.split('')) harfKodlari[ch]!]
        : _kucuk(metin);
    final son = sesBilgisi[kod.last & 31];
    var a = kod.take(2).any((k) => k & 0x20 != 0 && k & 0x5f != 0x40) ? 0x40 : 0;
    var b = 0, c = _uyumSinifi(kod);
    if (son & 0x80 == 0) {
      b |= 8;
    } else if (son & 0x40 != 0) {
      b |= 0x10;
    }

    int? ikinciSon;
    if (tip == SozcukTipi.fiil) {
      // Sondaki a / e, -yor'dan önce daralır: anla- -> anlı-. Orijinal t ile
      // biten fiilde de aynı işi yapıyor ("yut" -> "yuu"); burada yapılmaz.
      final onceki = kod.reversed.skip(1).where((k) => sesBilgisi[k & 31] & 0x80 == 0);
      if (son & 0x84 == 4 && onceki.isNotEmpty) {
        final ince = son & 8 != 0, duz = sesBilgisi[onceki.first & 31] & 0x10 != 0;
        ikinciSon = ince ? (duz ? 0x0b : 0x1a) : (duz ? 0x0a : 0x19);
        c |= 0x10;
      }
    } else {
      b |= 0x40;
      a |= 0x0b;
      switch (tip) {
        case SozcukTipi.noktaliKisaltma:
          b |= 0x84;
          a &= 0xf4;
        case SozcukTipi.kisaltma:
          b |= 0x80;
          a &= 0xf4;
        case SozcukTipi.ozelIsimCansiz:
          a |= 4;
          b |= 1;
        case SozcukTipi.ozelIsimCanli:
          b |= 1;
        case SozcukTipi.cinsIsim || SozcukTipi.fiil:
      }
      if (tip != SozcukTipi.noktaliKisaltma) {
        b &= 0xe7;
        c = (c & 0xfc) | (ek & 3);
        if (ek >> 2 == 1) b |= 0x10;
        if (ek >> 2 == 2) b |= 8;
        if (yumusar && tip != SozcukTipi.kisaltma && _yumusakHarf(son) != null) {
          ikinciSon = _yumusakHarf(son);
          c = (c & 0xf3) | 4;
        }
      }
    }

    var yer = _kaydiYerlestir(sozluk, kod, a, b, c);
    if (ikinciSon != null && yer >= 0) {
      if (b & 0x40 == 0) {
        c ^= 0x30;
      } else {
        c ^= 0xc;
        b ^= 0x10;
      }
      final ikinci = _kaydiYerlestir(sozluk, [...kod.take(kod.length - 1), ikinciSon], a, b, c | 0x80);
      if (ikinci >= 0) yer = ikinci;
    }
    return yer;
  }

  int _kaydiYerlestir(List<SozlukKaydi> sozluk, List<int> kod, int a, int b, int c) {
    final sinif = _sinifBul(a, b, c, 0);
    var i = 0;
    while (i < sozluk.length && _kodKarsilastir(sozluk[i].harfler, kod) < 0) {
      i++;
    }
    for (var j = i; j < sozluk.length && _kodKarsilastir(sozluk[j].harfler, kod) == 0; j++) {
      if (sozluk[j].sinif == sinif) return -1;
    }
    sozluk.insert(i, (harfler: Uint8List.fromList(kod), sinif: sinif));
    return i;
  }

  static int _kodKarsilastir(List<int> x, List<int> y) {
    for (var i = 0; i < x.length && i < y.length; i++) {
      final fark = (x[i] & 0x5f) - (y[i] & 0x5f);
      if (fark != 0) return fark;
    }
    return x.length - y.length;
  }

  /// 0x4b29
  int _sinifBul(int a, int b, int c, int d) {
    for (var i = 0; i < _siniflar.length; i += 4) {
      if (_siniflar[i] == a && _siniflar[i + 1] == b && _siniflar[i + 2] == c && _siniflar[i + 3] == d) return i ~/ 4;
    }
    _siniflar.addAll([a, b, c, d]);
    return _siniflar.length ~/ 4 - 1;
  }

  /// 0x415d
  void sozcukSil(List<SozlukKaydi> sozluk, int yer) {
    final k = sozluk.removeAt(yer);
    if (_eslikBiti(k.sinif) != 2) return;
    final asil = [...k.harfler.take(k.harfler.length - 1), _asilSonHarf[k.harfler.last & 0x7f] ?? 0x05];
    final es = sozluk.indexWhere((x) => _eslikBiti(x.sinif) == 1 && _kodKarsilastir(x.harfler, asil) == 0);
    if (es >= 0) sozluk.removeAt(es);
  }

  /// Dosyaya: her satırda harfler ve dört baytlık sınıf kaydı.
  String sozlukYaz(List<SozlukKaydi> sozluk) => [
    for (final k in sozluk)
      '${DilMotoru.metneCevir(k.harfler)}\t'
          '${[for (var i = 0; i < 4; i++) _siniflar[4 * k.sinif + i].toRadixString(16).padLeft(2, '0')].join()}\n',
  ].join();

  List<SozlukKaydi> sozlukOku(String metin) {
    final sozluk = <SozlukKaydi>[];
    for (final satir in metin.split('\n')) {
      final alan = satir.trimRight().split('\t');
      final sinif = alan.length == 2 && alan[1].length == 8 ? int.tryParse(alan[1], radix: 16) : null;
      if (sinif == null || !eklenebilir(alan[0])) continue;
      sozluk.add((
        harfler: Uint8List.fromList([for (final ch in alan[0].split('')) harfKodlari[ch]!]),
        sinif: _sinifBul(sinif >> 24, (sinif >> 16) & 0xff, (sinif >> 8) & 0xff, sinif & 0xff),
      ));
    }
    return sozluk;
  }

  // ---- Leb demeden (0x3648) ----

  /// [onek]le başlayan sözcükler: önce kullanıcı sözlüğünden, sonra ana
  /// sözlükten. İki harften kısaysa boş.
  List<String> tamamla(String onek) {
    _kip = 0;
    final n = _yazilaniAl(onek);
    if (n < 2) return const [];
    final aranan = [for (final k in _harf) k & 0x5f];
    final sonuc = <String>[];
    void ekle(SozlukKaydi k, [List<int> on = const []]) {
      if (_siniflar[4 * k.sinif + 2] & 0xc0 != 0) return;
      final metin = _kayitMetni(k, on);
      if (sonuc.isEmpty || sonuc.last != metin) sonuc.add(metin);
    }

    bool baslar(Uint8List harfler, int atla) {
      if (harfler.length < n - atla) return false;
      for (var i = atla; i < n; i++) {
        if (harfler[i - atla] & 0x5f != aranan[i]) return false;
      }
      return true;
    }

    for (final k in kullanici) {
      if (baslar(k.harfler, 0)) ekle(k);
    }
    if (_isaret & 0x10 != 0 || aranan[0] == 0x40 || aranan[1] == 0x40) return sonuc;
    final ilkIki = aranan[0] << 5 | aranan[1];
    _kullaniciMi = false;
    for (var no = _dizin(ilkIki); no < _dizin(ilkIki + 1); no++) {
      final govde = _govde(no);
      if (baslar(govde, 2)) ekle((harfler: govde, sinif: _sinifNo(no)), [aranan[0], aranan[1]]);
    }
    return sonuc;
  }
}
