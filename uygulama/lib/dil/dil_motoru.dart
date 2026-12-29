/// MoonStar'ın dil motoru: sözcüğü kök ve eklere ayırır, Türkçe / İngilizce ve
/// Eş Anlamlılar kayıtlarını okur.
///
/// MTU.EXE'nin 3. kod kesiminden aktarıldı; parantez içindeki adresler oradaki
/// işlevlerdir. Veri, orijinal MTU.TUR / TES / ING / SOZ dosyalarının kendisi.
///
/// Harf kodu: alt 5 bit alfabe sırası (a=0 ... z=31), 0x20 şapka, 0x40 yabancı
/// harf, 0x80 büyük harf; 0x60 kesme işareti.
library;

import 'dart:typed_data';

import 'dil_tablolari.dart';

part 'kullanici_sozlugu.dart';
part 'yazim_denetimi.dart';

const _sozcukSayisi = 26775;
const _ekSayisi = 3218;
const _ekYeri = 2128;
const _sozcukYeri = _ekYeri + _ekSayisi * 14;
const _havuzYeri = _sozcukYeri + _sozcukSayisi * 4;
const _sinifYeri = _havuzYeri + 62800;
const _kesme = 0x60;

/// Denetim Opsiyonlar'ın motoru etkileyenleri (0x7a1b).
class DilAyarlari {
  const DilAyarlari({
    this.ozelIsimYumusama = false,
    this.bilesikIsimHata = false,
    this.cinsIsimKesmeHata = false,
    this.sapka = 0,
    this.oneriGetirme = true,
    this.enAzHarf = 2,
  });

  final bool ozelIsimYumusama;
  final bool bilesikIsimHata;
  final bool cinsIsimKesmeHata;

  /// 0 Yok, 1 Var (sözlükte isteğe bağlı sayılanlar dışında), 2 Tam.
  final int sapka;

  /// Kapalıysa yalnız doğru yazılışı bilinen (büyük harf, ses uyumu) önerilir.
  final bool oneriGetirme;

  /// Daha kısa sözcükler denetlenmez (0x9f).
  final int enAzHarf;
}

/// Bir terim ve İngilizce karşılıkları.
class TurkceTerim {
  TurkceTerim(this.metin);

  final String metin;

  /// Listede göründüğü gibi: anlamlar numaralı (" 1.x"), eşleri girintili.
  final List<String> karsiliklar = [];
}

class TurkceIngilizceSonucu {
  const TurkceIngilizceSonucu(this.terimler, this.secili);

  final List<TurkceTerim> terimler;

  /// Açılışta seçili gelen terim.
  final int secili;
}

class AnlamGrubu {
  const AnlamGrubu(this.ad, this.sozcukler);

  final String ad;
  final List<String> sozcukler;
}

class EsAnlamSonucu {
  const EsAnlamSonucu(this.kok, this.gruplar);

  final String kok;
  final List<AnlamGrubu> gruplar;
}

/// Sözcüğün o anki dilbilgisi durumu (0x8b91-0x8b96): kökte sınıf kaydından,
/// her ekten sonra ek kaydından gelir.
typedef _Durum = (int a, int b, int c, int d, int e, int f);

class DilMotoru {
  DilMotoru({required this._tur, required this._tes, required this._ing, required Uint8List soz}) {
    assert(String.fromCharCodes(_tur, 0, 3) == 'MG2' && _soz16(_tur, 4) == _sozcukSayisi);
    for (var i = 0; i < _ekSayisi; i++) {
      final kod = _ekOku(i);
      _ekler.add(kod);
      (_ekDizini[String.fromCharCodes(kod)] ??= []).add(i);
    }
    _kullaniciOku(soz);
    kullanici = asilKullanici();
  }

  final Uint8List _tur, _tes, _ing;
  final _ekler = <Uint8List>[];
  final _ekDizini = <String, List<int>>{};
  final _govdeler = <int, Uint8List>{};

  /// Sınıf kayıtları (4 bayt). Kullanıcı sözlüğüne eklenen sözcük yeni bir
  /// sınıf gerektirirse sona eklenir (0x4b29).
  late final _siniflar = _tur.sublist(_sinifYeri).toList();

  final _asilKullanici = <SozlukKaydi>[];

  /// Denetimde kullanılan kullanıcı sözlüğü, sıralı.
  List<SozlukKaydi> kullanici = [];

  DilAyarlari ayarlar = const DilAyarlari();

  static int _soz16(Uint8List d, int o) => d[o] | d[o + 1] << 8;

  // ---- Veri okuma ----

  static Uint8List _harfOku(Uint8List d, int kayit, Uint8List havuz, int havuzBasi, {required bool sonHarf}) {
    final boy = d[kayit + 1] >> 3;
    if (boy <= 2) return Uint8List.fromList(d.sublist(kayit + 2, kayit + 2 + boy));
    final yer = havuzBasi + _soz16(d, kayit + 2);
    if (boy < 23) {
      final h = Uint8List.fromList(havuz.sublist(yer, yer + boy));
      if (sonHarf) h[boy - 1] = sonHarfDegisimi[h[boy - 1] & 31];
      return h;
    }
    final n = 3 + (boy - 23) ~/ 3;
    final h = havuz.sublist(yer, yer + n);
    return Uint8List.fromList(switch ((boy - 23) % 3) {
      0 => [h.last, ...h.take(n - 1)],
      1 => [...h.skip(1), h.first],
      _ => h.reversed.toList(),
    });
  }

  Uint8List _ekOku(int no) {
    final r = _ekYeri + 14 * no;
    final boy = _tur[r] & 0x7f;
    if (boy < 3) return _tur.sublist(r + 1, r + 1 + boy);
    final yer = _havuzYeri + _soz16(_tur, r + 1);
    final h = Uint8List.fromList(_tur.sublist(yer, yer + boy));
    if (_tur[r] & 0x80 != 0) h[boy - 1] = sonHarfDegisimi[h[boy - 1] & 31];
    return h;
  }

  void _kullaniciOku(Uint8List soz) {
    final sayi = _soz16(soz, 4), boy = _soz16(soz, 6);
    for (var i = 0; i < sayi; i++) {
      final k = 8 + boy + 4 * i;
      final kendi = soz[k + 1] & 4 != 0;
      _asilKullanici.add((
        harfler: _harfOku(soz, k, kendi ? soz : _tur, kendi ? 8 : _havuzYeri, sonHarf: false),
        sinif: _soz16(soz, k) & 0x3ff,
      ));
    }
  }

  /// Sözcüğün ilk iki harften sonrası (0x1bc4). İlk ikisi dizinden gelir.
  Uint8List _govde(int no) => _kullaniciMi
      ? kullanici[no].harfler
      : _govdeler[no] ??= _harfOku(
          _tur,
          _sozcukYeri + 4 * no,
          _tur,
          _havuzYeri,
          sonHarf: _tur[_sozcukYeri + 4 * no + 1] & 4 != 0,
        );

  int _sinifNo(int no) => _kullaniciMi ? kullanici[no].sinif : _soz16(_tur, _sozcukYeri + 4 * no) & 0x3ff;

  int _dizin(int ilkIki) => _soz16(_tur, 78 + 2 * ilkIki);

  static String metneCevir(Iterable<int> kodlar) => kodlar.map((k) => kodHarfleri[k] ?? '').join();

  /// Ana sözlükteki sözcüğün yazılışı (0x2e73): sınıf şapkayı ve özel isimde
  /// büyük harfi belirler.
  String _sozcukMetni(int no) {
    var alt = 0, ust = 1023;
    while (alt < ust) {
      final orta = (alt + ust + 1) >> 1;
      _dizin(orta) <= no ? alt = orta : ust = orta - 1;
    }
    final s = 4 * (_soz16(_tur, _sozcukYeri + 4 * no) & 0x3ff);
    final kod = [
      alt >> 5,
      alt & 31,
      ..._harfOku(_tur, _sozcukYeri + 4 * no, _tur, _havuzYeri, sonHarf: _tur[_sozcukYeri + 4 * no + 1] & 4 != 0),
    ];
    if (_siniflar[s] & 0x40 != 0) {
      for (var i = 0; i < 2; i++) {
        if (kod[i] == 0 || kod[i] == 0xb || kod[i] == 0x1a) kod[i] |= 0x20;
      }
    }
    if (_siniflar[s + 1] & 1 != 0) kod[0] |= 0x80;
    return metneCevir(kod);
  }

  // ---- Çözümleme durumu ----

  /// Yazılanın harf kodları: şapkasız ve küçük (0x8b10), olduğu gibi (0x8b42).
  List<int> _harf = [], _ham = [];

  int _a = 0, _b = 0, _c = 0, _d = 0, _e = 0, _f = 0;
  bool _kullaniciMi = false;
  int _on = 2; // 0x8b90: dizinden gelen harf sayısı
  int _boy = 0; // 0x8b88: denenen kökün boyu
  int _toplam = 0; // 0x8b78
  int _no = 0; // 0x8b7e
  int _sinif = 0; // 0x8b7c
  Uint8List _kok = Uint8List(0); // 0x8ade
  int _ekBoyu = 0; // 0x8b84

  /// 0x8b8a: 0 küçük, 1 baş harfi büyük, 2 tamamı büyük; 4 karışık, 8 geçersiz.
  int _buyukluk = 0;

  /// 0x8b8b: önceki sözcüğün uyum sınıfı, 0x80 cümle başı.
  int _uyum = 0;

  /// 0x8b8c: 4 noktayla bitti, 8 '?' ister, 0x40 yazılış aranmaz, 0x80 öneri hazır.
  int _kip = 0;

  /// 0x8b8d: kök bulundu ama yazılışı yanlış. 2 büyük harf, 4 yazılış,
  /// 8 özel isim yumuşaması, 0x10 ünlü uyumu.
  int _hata = 0;

  int _kokBitleri = 0; // 0x8b8e
  int _isaret = 0; // 0x8b8f
  int _yumusamaYeri = 0; // 0x8b82

  // Öneriler (yazim_denetimi.dart)
  String _denetlenen = '';
  List<int> _asil = []; // 0x8b42
  List<String> _oneriler = [];
  int _oneriYeri = 0, _enYakin = 0, _uzaklik = 0; // 0x8ada, 0x8adc, 0x8add

  _Durum get _durum => (_a, _b, _c, _d, _e, _f);
  set _durum(_Durum d) {
    _a = d.$1;
    _b = d.$2;
    _c = d.$3;
    _d = d.$4;
    _e = d.$5;
    _f = d.$6;
  }

  /// Yazılanı harf kodlarına çevirir, harf sayısını döndürür (0x18f3).
  int _yazilaniAl(String metin) {
    var buyuk = 0, harfSayisi = 0, kesmeVar = false;
    _harf = [];
    _ham = [];
    _buyukluk = 0;
    _isaret = 0;
    for (final ch in metin.split('')) {
      if (ch == '.') {
        _kip |= 4;
        break;
      }
      var kod = harfKodlari[ch] ?? 0xff;
      final ham = kod;
      if (kod & 0x80 != 0) {
        kod &= 0x7f;
        buyuk++;
        if (_harf.isEmpty) _buyukluk = 1;
      }
      if (kod == _kesme) {
        if (ch == '`') kesmeVar = true;
      } else {
        if (kod & 0x20 != 0) {
          kod ^= 0x20;
          _isaret |= _harf.length < 2 ? 8 : 0x40;
        }
        if (kod & 0x40 != 0) _isaret |= 0x10;
        harfSayisi++;
      }
      _harf.add(kod);
      _ham.add(ham);
    }
    if (buyuk == harfSayisi) {
      _buyukluk = 2;
    } else if (buyuk != _buyukluk) {
      _buyukluk |= 4;
    }
    if (kesmeVar) _buyukluk |= 8;
    return _harf.length;
  }

  // ---- Kök arama ----

  /// 0x1b3e: 0 ise kökün harfleri yazılanla aynı ve boyu [_boy].
  int _karsilastir(int no) {
    _kok = _govde(no);
    _sinif = _sinifNo(no);
    final n = _kok.length < _boy ? _kok.length : _boy;
    var fark = 0, bitler = 0;
    for (var i = 0; i < n && fark == 0; i++) {
      bitler |= _kok[i];
      fark = (_kok[i] & 0x5f) - (_harf[_on + i] & 0x5f);
    }
    _kokBitleri = bitler & 0xa0;
    return fark != 0 ? fark : _kok.length - _boy;
  }

  /// 0x1ac5: [alt]..[ust] arasında eşleşen ilk kayıt, yoksa -1.
  int _ara(int alt, int ust) {
    while (alt <= ust) {
      var orta = (alt + ust) >> 1;
      final fark = _karsilastir(orta);
      if (fark == 0) {
        final bitler = _kokBitleri;
        while (orta > 0 && _karsilastir(orta - 1) == 0) {
          orta--;
        }
        _kokBitleri = bitler;
        _kok = _govde(orta);
        _sinif = _sinifNo(orta);
        return orta;
      }
      fark < 0 ? alt = orta + 1 : ust = orta - 1;
    }
    return -1;
  }

  /// 0xa0e: [n] harfli yazılanı kök + ek olarak çözer. Kök [_no]'da kalır.
  bool _coz(int n, {bool kullaniciyla = true}) {
    _kullaniciMi = false;
    _on = 2;
    _toplam = _boy = n - 2;
    if (n >= 2 && _isaret & 0x10 == 0 && _harf[0] != _kesme && _harf[1] != _kesme) {
      final ilkIki = _harf[0] << 5 | _harf[1];
      final alt = _dizin(ilkIki), ust = _dizin(ilkIki + 1) - 1;
      if (alt <= ust) {
        for (; _boy >= 0; _boy--) {
          if (_boy > 0) {
            _no = _ara(alt, ust);
            if (_no < 0) continue;
          } else {
            _no = alt;
            _kok = _govde(alt);
            _sinif = _sinifNo(alt);
            if (_kok.isNotEmpty) continue;
          }
          do {
            if (_dene(_on + _boy, _toplam - _boy)) {
              _toplam = n;
              return true;
            }
            _no++;
          } while (_no < _sozcukSayisi && _karsilastir(_no) == 0);
        }
      }
    }
    _toplam = n;
    if (!kullaniciyla || kullanici.isEmpty) return false;

    _on = 0;
    // "o" zamiri tek harfli olduğu için dizinde yok: onu, ona, onlar...
    if (n > 0 && _harf[0] == 0x11) {
      _boy = 1;
      _kok = Uint8List.fromList([0x11]);
      for (final (sinif, bitler) in const [(0x373, 0), (0x28d, 0x80)]) {
        _sinif = sinif;
        _kokBitleri = bitler;
        if (_dene(1, n - 1)) return true;
      }
    }
    _kullaniciMi = true;
    for (_boy = n; _boy > 0; _boy--) {
      _no = _ara(0, kullanici.length - 1);
      if (_no < 0) continue;
      do {
        if (_dene(_boy, n - _boy)) return true;
        _no++;
      } while (_no < kullanici.length && _karsilastir(_no) == 0);
    }
    return false;
  }

  /// 0x1d8b: bulunan kök, kalan [boy] harflik ekle birlikte geçerli mi?
  bool _dene(int yer, int boy) {
    if (!_kokuBaslat()) return false;
    if (_toplam != _boy) {
      if (_b & 4 != 0) return false;
      if (_b & 0x80 != 0) {
        if (_harf[yer] != _kesme) return false;
        _b &= 0x7f;
      }
      if (!_ekleriCoz(yer, boy) || !_sonDenetim()) return false;
    } else if (!_eksizDenetim()) {
      return false;
    }
    return _hata == 0 || _kip & 0x40 != 0;
  }

  /// 0x1e22
  bool _kokuBaslat() {
    _hata = 0;
    _isaret = ((_isaret & 0x58) | _kokBitleri) & 0xf8;
    final s = 4 * _sinif;
    _a = _siniflar[s];
    _b = _siniflar[s + 1];
    _c = _siniflar[s + 2];
    _d = _siniflar[s + 3];
    final isim = _b & 0x40 != 0;
    _e = isim ? 0x53 : 0xac;
    _f = isim ? 0xbf : 0;
    if (_b & 0x80 != 0) {
      _isaret |= 4;
      return true;
    }
    if (ayarlar.bilesikIsimHata && !_yaziliSerbest && _a & 0x80 != 0) return false;
    if (_b & 1 == 0) return true;
    // Özel isim
    _isaret |= 1;
    if (_kip & 0x40 == 0 && _ham[0] & 0x80 == 0) _hata |= 2;
    if ((_c >> 2) & 3 == 2) {
      if (ayarlar.ozelIsimYumusama && !_yaziliSerbest && _c & 0x80 != 0) {
        _yumusamaYeri = _on + _boy - 1;
        _hata |= 8;
      }
      _b &= ~1;
    } else {
      _c &= ~0xc;
    }
    return true;
  }

  /// Sözlük pencereleri kökü ararken ayarları yok sayar (0x25ab-0x25d3).
  bool _yaziliSerbest = false;

  /// 0x1f1e: ek yoksa. "de", "da" ve "mi" önceki sözcüğe uymalı.
  bool _eksizDenetim() {
    if (_c & 0x40 == 0) return _sonDenetim();
    if (_uyum & 0x80 != 0) return false;
    if (_harf[0] == 4 && _harf.length > 1) {
      if (_harf[1] == 5) return _uyum & 1 == 0;
      if (_harf[1] == 0) return _uyum & 1 != 0;
    }
    if (_c & 3 != _uyum) _hata |= 0x10;
    if (_kip & 4 != 0) {
      _hata |= 4;
      _kip |= 8;
    }
    return true;
  }

  /// 0x1f9c: sözcük burada bitebilir mi, yazılışı (şapka, büyük harf) doğru mu?
  bool _sonDenetim() {
    if (_c & 0x80 != 0) return false;
    if (_isaret & 4 != 0) {
      if (_b & 4 != 0 && _kip & 4 == 0) {
        _hata |= 4;
        _kip |= 4;
      }
      return _yazilisAyni();
    }
    if (_isaret & 8 != 0 && _a & 0x40 == 0) return _yazilisAyni();
    if (_isaret & 0x40 != 0 && _isaret & 0x20 == 0) return _yazilisAyni();
    final sapka = _yaziliSerbest ? 0 : ayarlar.sapka;
    if (sapka == 0 || sapka != 2 && _a & 0x20 != 0) return true;
    if (_a & 0x40 != 0 && _isaret & 8 == 0) {
      _hata |= 4;
      for (var i = 0; i < 2 && i < _harf.length; i++) {
        if (_harf[i] == 0 || _harf[i] == 0xb || _harf[i] == 0x1a) _harf[i] |= 0x20;
      }
    }
    return _isaret & 0x20 == 0 || _yazilisAyni();
  }

  /// 0x1fe4
  bool _yazilisAyni() {
    for (var i = 0; i < _kok.length; i++) {
      if (_kip & 0x40 != 0) {
        _harf[_on + i] = _kok[i];
      } else if (_kok[i] != _ham[_on + i]) {
        _hata |= 4;
        return false;
      }
    }
    return true;
  }

  // ---- Ekler ----

  /// 0x20de: [yer]den başlayan [boy] harf, art arda gelebilen eklere ayrılıyor mu?
  bool _ekleriCoz(int yer, int boy, [List<int>? harfler]) {
    final harf = harfler ?? _harf;
    final once = _durum;
    if (harf[yer] == _kesme) {
      if (_b & 0x40 == 0) return false;
      if (_b & 1 == 0 && ayarlar.cinsIsimKesmeHata && !_yaziliSerbest) return false;
      if (_b & 0x80 != 0 || (_c >> 2) & 3 == 2) return false;
      yer++;
      boy--;
      if (boy == 0) return false;
      _b |= 0x80;
    }
    for (_ekBoyu = boy; _ekBoyu > 0; _ekBoyu--) {
      for (final no in _ekDizini[String.fromCharCodes(harf, yer, yer + _ekBoyu)] ?? const <int>[]) {
        if (!_ekUyar(no)) continue;
        _ekiAl(no);
        if (_ekBoyu >= boy) return true;
        final denenen = _ekBoyu;
        if (_ekleriCoz(yer + denenen, boy - denenen, harf)) return true;
        _durum = once;
        _ekBoyu = denenen;
      }
    }
    return false;
  }

  void _ekiAl(int no) {
    final r = _ekYeri + 14 * no;
    _d = 0;
    _a &= 0xf0;
    _e = _tur[r + 9];
    _f = _tur[r + 11];
    _b = (_b & 0xc0) | (_tur[r + 12] & 0x18);
    _c = _tur[r + 13];
  }

  /// 0x234d: ek, sözcüğün şu anki durumuna gelebilir mi?
  bool _ekUyar(int no) {
    final r = _ekYeri + 14 * no;
    final kosul = _soz16(_tur, r + 7), ses = _tur[r + 10];
    if (_soz16(_tur, r + 5) & 1 << (_a & 15) == 0) return false;
    final f = _tur[r + 3] & 15, e = (_tur[r + 3] >> 4) - 1, d = _tur[r + 4] & 15;
    if (f != 0 && _f & 1 << (f - 1) == 0) return false;
    if (e < 0 || _e & 1 << e == 0) return false;
    if (d != 0 && _d & 1 << (d - 1) == 0) return false;
    // Son sesin türü ve ünlü uyumu
    final tur = _b & 8 != 0
        ? 1
        : _b & 0x10 != 0
        ? 4
        : 2;
    if (ses & tur == 0) return false;
    if (ses & 0x10 << (_c & 3) == 0) return false;
    if (_b & 2 != 0 && kosul & 0x10 == 0) return false;
    // Özel isim: kesmeli ya da kesmesiz gelen ekler
    if (_b & 1 != 0 && kosul & (_b & 0x80 != 0 ? 0x20 : 0x40) == 0) return false;
    final isim = (_c >> 2) & 3, fiil = (_c >> 4) & 3;
    if (isim == 1 && kosul & 0x400 == 0 || isim == 2 && kosul & 0x800 == 0) return false;
    if (fiil == 1 && kosul & 0x1000 == 0 || fiil == 2 && kosul & 0x2000 == 0) return false;
    if (kosul & (_b & 0x20 != 0 ? 0x4000 : 0x8000) == 0) return false;
    return _tur[r + 12] & (_c & 0x40 != 0 ? 2 : 1) != 0;
  }

  // ---- Sözlük kayıtları ----

  /// 0x2fec: [_no] sözcüğünün kaydı. Yönlendirme varsa [_no] hedefe geçer.
  Uint8List _kayit(Uint8List d) {
    int ofset(int no) => d[3 * no] | d[3 * no + 1] << 8 | d[3 * no + 2] << 16;
    final gidilen = <int>{};
    var yonlendi = false;
    while (true) {
      final r = Uint8List.sublistView(d, ofset(_no), ofset(_no + 1));
      if (r.length == 3 && r[0] == 0xff) {
        // MTU.ING'de iki kayıt birbirini gösteriyor (356, 11677); orijinal
        // program orada sonsuz döngüye girer.
        if (!gidilen.add(_no)) return Uint8List(0);
        _no = _soz16(r, 1);
        yonlendi = true;
      } else if (r.isEmpty && yonlendi) {
        _no++;
        yonlendi = false;
      } else {
        return r;
      }
    }
  }

  /// Yazılanın kökünü ve onun kaydını bulur; harf sayısını ya da null döndürür.
  (int harfSayisi, int ilkNo, Uint8List kayit)? _kaydiBul(String metin, Uint8List d) {
    _kip = 0x40;
    _yaziliSerbest = true;
    try {
      final n = _yazilaniAl(metin);
      if (!_coz(n, kullaniciyla: false)) return null;
      // Şapkalı yazıldıysa, şapkasızdan sonra gelen şapkalı eşi
      if (_isaret & 0x48 != 0 && _no + 1 < _sozcukSayisi && _karsilastir(_no + 1) == 0) _no++;
      final ilk = _no;
      final r = _doluKayit(d);
      return r.isEmpty ? null : (n, ilk, r);
    } finally {
      _yaziliSerbest = false;
    }
  }

  /// Eş yazılışlı kökler arasında kaydı dolu olan ilki.
  Uint8List _doluKayit(Uint8List d) {
    while (_no + 1 < _sozcukSayisi) {
      final r = _kayit(d);
      if (r.isNotEmpty) return r;
      _no++;
      if (_karsilastir(_no) != 0) break;
    }
    return Uint8List(0);
  }

  /// Kayıttaki bir sözcük: u16 kök numarası, bit 15 varsa ardından ek numaraları.
  (String, int) _zincir(Uint8List r, int p) {
    final metin = StringBuffer();
    var ilk = true;
    while (true) {
      final w = _soz16(r, p);
      p += 2;
      metin.write(ilk ? _sozcukMetni(w & 0x7fff) : metneCevir(_ekler[w & 0x7fff]));
      ilk = false;
      if (w & 0x8000 == 0) return (metin.toString(), p);
    }
  }

  (String, int) _ekZinciri(Uint8List r, int p) {
    final metin = StringBuffer();
    while (true) {
      final w = _soz16(r, p);
      p += 2;
      metin.write(metneCevir(_ekler[w & 0x7fff]));
      if (w & 0x8000 == 0) return (metin.toString(), p);
    }
  }

  /// Arada boşlukla [sayi] sözcük.
  (String, int) _terim(Uint8List r, int p, int sayi) {
    final sozcukler = <String>[];
    for (var i = 0; i < sayi; i++) {
      final (s, q) = _zincir(r, p);
      sozcukler.add(s);
      p = q;
    }
    return (sozcukler.join(' '), p);
  }

  static int _temel(String ch) => (harfKodlari[ch] ?? 0xff) & 0x1f;

  // ---- Türkçe / İngilizce (0x3114) ----

  static const _isaretler = {
    0x03: ' ', 0x08: ',', 0x0a: '?', 0x12: '/', 0x17: '(', 0x37: ')', 0x28: "'", 0x32: '-', 0x23: '.', 0x2b: '!',
    0x3a: 'é', //
  };

  TurkceIngilizceSonucu? turkceIngilizce(String metin) {
    final bulunan = _kaydiBul(metin, _ing);
    if (bulunan == null) return null;
    final (n, _, r) = bulunan;
    final yazilan = _harf;
    final terimler = <TurkceTerim>[];
    var p = 0, anlam = 0;
    while (p < r.length) {
      final f = r[p++];
      if (f & 0x80 == 0) {
        final (t, q) = _terim(r, p, 1 + ((f >> 4) & 3));
        p = q;
        terimler.add(TurkceTerim(t));
        anlam = 0;
        continue;
      }
      // Kullanım (0x10) ve alan (0x20) kodları pencerede gösterilmiyor.
      if (f & 0x10 != 0) p++;
      if (f & 0x20 != 0) p++;
      final s = StringBuffer();
      if (f & 0x40 != 0) {
        s.write('${'${++anlam}'.padLeft(2)}.');
      } else if (anlam != 0) {
        s.write('   ');
      }
      int b;
      do {
        b = r[p++];
        final k = b & 0x3f;
        s.write(b & 0x40 != 0 ? kisaltmalar[k] : _isaretler[k] ?? kodHarfleri[k & 0x20 != 0 ? k ^ 0xa0 : k] ?? '');
      } while (b & 0x80 == 0);
      terimler.last.karsiliklar.add(s.toString());
    }
    return TurkceIngilizceSonucu(terimler, _seciliTerim(terimler, yazilan, n));
  }

  /// Yazılanla başlayan ilk terim; o ilk sıradaysa ya da yoksa, baştan en çok
  /// harfi tutan ilk terim.
  static int _seciliTerim(List<TurkceTerim> terimler, List<int> yazilan, int n) {
    int tutan(String t) {
      var i = 0;
      while (i < n && i < t.length && _temel(t[i]) == yazilan[i]) {
        i++;
      }
      return i;
    }

    final tam = terimler.indexWhere((t) => tutan(t.metin) == n);
    if (tam > 0) return tam;
    var enCok = 0, secili = 0;
    for (var i = 0; i < terimler.length; i++) {
      final k = tutan(terimler[i].metin);
      if (k > enCok) (enCok, secili) = (k, i);
    }
    return secili;
  }

  /// Seçili karşılığın alttaki kutuda görünen hâli: numarasız.
  static String numarasiz(String karsilik) {
    final numarali = RegExp(r'^( |[1-8])').hasMatch(karsilik) && karsilik.length >= 3;
    return numarali ? karsilik.substring(3) : karsilik;
  }

  // ---- Türkçe Eş Anlamlılar (0x256c) ----

  /// Liste ögesinin türü: 0-4 anlam, 5-6 mecaz, 7-8 argo, 9 renk, 10 türemiş,
  /// 16+ uzmanlık alanı. 0x80 varsa öge yeni bir alt başlıktır ("acı" kaydında
  /// "acımak") ve alt 4 bit, seçilmesi için yazılanda tutması gereken harf sayısı.
  EsAnlamSonucu? esAnlamlilar(String metin) {
    final bulunan = _kaydiBul(metin, _tes);
    if (bulunan == null) return null;
    var (n, ilkNo, r) = bulunan;
    final yazilan = _harf;
    // Yumuşamış gövde (ağac-) asıl biçimin kaydına gider ama kök yine o yazılır.
    final s = 4 * _sinifNo(_no);
    final tur = _siniflar[s + 1] & 0x40 != 0 ? _siniflar[s + 2] >> 2 : _siniflar[s + 2] >> 4;
    if (tur & 3 == 2) _no = ilkNo;

    var kokMetni = _sozcukMetni(_no);
    final aranan = kokMetni;
    var ogeler = <String>[], turler = <int>[0];
    String? hedef;
    var hedefEkli = false;
    // Başka sözcüğün kaydına yönlendirme. 30 kadar sözcükte hedef de yönlendirme
    // (bavul -> celbe -> çanta); orijinal orada anlamsız harfler gösteriyor,
    // burada izlenir. Kendini gösterenlerde liste boş kalır.
    final gidilen = <int>{};
    while (r[0] == 0xc0) {
      if (hedef == null) {
        ogeler.add(kokMetni);
        turler.add(0);
      }
      _no = _soz16(r, 1) & 0x7fff;
      hedefEkli = r[2] & 0x80 != 0;
      hedef = _zincir(r, 1).$1;
      if (!gidilen.add(_no)) return EsAnlamSonucu(aranan, const []);
      r = _doluKayit(_tes);
      if (r.isEmpty) return EsAnlamSonucu(aranan, const []);
      kokMetni = _sozcukMetni(_no);
    }
    var acik = kokMetni;
    var p = 0;
    if (r[0] & 0x80 == 0) ogeler.add(acik);

    var sonAlan = 0, sonAlanTuru = 0;
    while (p < r.length) {
      final f = r[p++];
      var t = f & 15;
      if (f & 0xc0 != 0) {
        final (ek, q) = _ekZinciri(r, p);
        p = q;
        if (f & 0x80 == 0) {
          acik = kokMetni;
          t |= 0x80;
          sonAlan = 0;
        }
        acik += ek;
      } else {
        if (t > 11) {
          if (t != sonAlan) {
            sonAlan = t;
            sonAlanTuru = r[p++] + 0x10;
          }
          t = sonAlanTuru;
        }
        (acik, p) = _terim(r, p, 1 + ((f >> 4) & 3));
      }
      if (hedef != null && acik == aranan) continue;
      // Türü olmayan tek öge, kaydın ilk başlığıdır.
      if (turler.length > ogeler.length) turler.length = ogeler.length;
      while (turler.length < ogeler.length) {
        turler.add(0);
      }
      ogeler.add(acik);
      turler.add(t);
    }
    // Yönlendirmede hedefin başlığı da ilk grubun ögesi olur.
    if (hedef != null && turler.length > 2) turler[1] = turler[2];

    var kok = ogeler.first, basla = 1;
    for (var i = 0; i < ogeler.length; i++) {
      if (turler[i] & 0x80 == 0) continue;
      if (hedef != null) {
        if (!hedefEkli || ogeler[i] != hedef) continue;
        if (i + 1 < turler.length) turler[i] = turler[i + 1];
        basla = i;
        break;
      }
      final gerekli = turler[i] & 15 == 0 ? ogeler[i].length : turler[i] & 15;
      if (gerekli > n) continue;
      if (Iterable<int>.generate(gerekli).every((k) => _temel(ogeler[i][k]) == yazilan[k] & 0x1f)) {
        kok = ogeler[i];
        basla = i + 1;
        break;
      }
    }

    final gruplar = <AnlamGrubu>[];
    var anlam = 0;
    for (var i = basla; i < ogeler.length && turler[i] & 0x80 == 0;) {
      final t = turler[i];
      final sozcukler = <String>[];
      while (i < ogeler.length && turler[i] == t) {
        sozcukler.add(ogeler[i++]);
      }
      final ad = switch (t) {
        < 5 => '${++anlam}.Anlam',
        < 7 => grupAdlari[0],
        < 9 => grupAdlari[1],
        9 => grupAdlari[2],
        10 => grupAdlari[3],
        _ => alanAdlari[t - 16],
      };
      gruplar.add(AnlamGrubu(ad, turkceSirala(sozcukler)));
    }
    return EsAnlamSonucu(kok, gruplar);
  }

  /// 0x2e13: Türk alfabesine göre, şapka ve büyük harf ayrımı olmadan. Boşluk
  /// en önde.
  static int turkceKarsilastir(String x, String y) {
    for (var i = 0; i < x.length && i < y.length; i++) {
      final a = harfKodlari.containsKey(x[i]) ? _temel(x[i]) : -1;
      final b = harfKodlari.containsKey(y[i]) ? _temel(y[i]) : -1;
      if (a != b) return a - b;
    }
    return x.length - y.length;
  }

  static List<String> turkceSirala(List<String> sozcukler) {
    final sirali = [for (final (i, s) in sozcukler.indexed) (i, s)]
      ..sort((x, y) {
        final fark = turkceKarsilastir(x.$2, y.$2);
        return fark != 0 ? fark : x.$1 - y.$1;
      });
    return [for (final (_, s) in sirali) s];
  }
}
