/// Türkçe Denetim'in sözcük denetimi ve önerileri. MTU.EXE'nin 3. kod
/// kesiminden aktarıldı; parantez içindeki adresler oradaki işlevlerdir.
part of 'dil_motoru.dart';

class Oneriler {
  const Oneriler(this.liste, this.secili);

  final List<String> liste;

  /// Açılışta seçili gelen: yazılana klavyede en yakın olan.
  final int secili;
}

extension YazimDenetimi on DilMotoru {
  static const _enCokHarf = 64;

  /// Son denetlenen sözcüğün yalnız büyük harfi yanlıştı.
  bool get yalnizBuyukHarf => _kip & 0x80 != 0;

  /// Sıradaki sözcüğün uyacağı bağlam. Motoru arada başka bir iş kullanacaksa
  /// saklanıp geri verilir.
  int get baglam => _uyum;
  set baglam(int deger) => _uyum = deger;

  /// "II.Murat"taki nokta noktalama hatası değildir (0x7a0).
  bool romaRakami(String metin) {
    _kip = 0;
    return _romaRakami(_yazilaniAl(metin));
  }

  /// Önceki sözcük: sıradaki "de / da / mi" ona uymalı. Boş ya da noktayla
  /// biten sözcükten sonra cümle başıdır (0x723).
  void oncekiSozcuk(String metin) {
    _kip = 0;
    _baglamAl(_yazilaniAl(metin));
  }

  /// 0x746. Tek harften sonraki nokta (A.) cümleyi bitirmez.
  void _baglamAl(int n) {
    if (n == 0 || n > 1 && _kip & 4 != 0) {
      _uyum = 0x80;
      return;
    }
    var ses = 0;
    for (var i = n - 1; i >= 0; i--) {
      final s = sesBilgisi[_harf[i] & 31];
      if (s & 0x80 == 0) {
        ses = s;
        break;
      }
    }
    _uyum = ses & 3;
  }

  /// Sözcük doğru yazılmış mı (0x842)? Yanlışsa [oneriler] çağrılabilir.
  bool denetle(String metin) {
    _kip = 0;
    final n = _yazilaniAl(metin);
    if (n < ayarlar.enAzHarf) {
      _baglamAl(n);
      return true;
    }
    _denetlenen = metin;
    if (!_coz(n)) return _romaRakami(n);
    if (_isaret & 4 != 0) {
      if (_buyukluk & 8 == 0) {
        _uyum = _c & 3;
        return true;
      }
    } else {
      final onceki = _uyum;
      _uyum = _kip & 4 != 0 ? 0x80 : _c & 3;
      if (onceki & 0x80 != 0 && _buyukluk == 0) {
        _buyukluk = 1;
      } else if (_buyukluk & 0xc == 0) {
        return true;
      }
      _kokuYaz(_harf);
    }
    // Yalnız büyük harfi yanlış: tek öneri doğru yazılışı.
    _kip |= 0x80;
    _oneriler = [];
    _oneriYeri = 0;
    _uzaklik = 0;
    _ekle(_harf, _toplam);
    return false;
  }

  /// 0x7bf. ı yalnız büyük (I), i yalnız küçük yazılırsa rakam sayılır.
  bool _romaRakami(int n) {
    if (_buyukluk & 0xc != 0) return false;
    for (var i = 0; i < n; i++) {
      final uygun = switch (_harf[i]) {
        0x02 || 0x0e || 0x0f || 0x1b || 0x1d => true,
        0x0a => _buyukluk != 0,
        0x0b => _buyukluk == 0,
        _ => false,
      };
      if (!uygun) return false;
    }
    return true;
  }

  /// Sözcük [kontrol] sözlüğünde var mı (0x929)?
  bool kontroldeVar(String metin, List<SozlukKaydi> kontrol) {
    final asil = kullanici;
    kullanici = kontrol;
    try {
      return _kullanicidaVar(metin);
    } finally {
      kullanici = asil;
    }
  }

  bool _kullanicidaVar(String metin) {
    _kip = 0;
    final n = _yazilaniAl(metin);
    _kip = 0x40;
    _buyukluk = 0;
    _toplam = n;
    _on = 0;
    _kullaniciMi = true;
    for (_boy = n; _boy > 0; _boy--) {
      _no = _ara(0, kullanici.length - 1);
      if (_no < 0) continue;
      do {
        if (_dene(_boy, n - _boy)) return _a & 0x10 == 0;
        _no++;
      } while (_no < kullanici.length && _karsilastir(_no) == 0);
    }
    return false;
  }

  /// Son yanlış bulunan sözcüğün önerileri (0xba3).
  Oneriler oneriler() {
    if (_kip & 0x80 == 0) _onerileriBul();
    return Oneriler(List.of(_oneriler), _oneriYeri);
  }

  void _onerileriBul() {
    final n = _toplam, ilkIsaret = _isaret;
    _enYakin = 0xff;
    _oneriler = [];
    _oneriYeri = 0;
    _uzaklik = 0;
    _kip = 0x40;
    _yazilaniAl(_denetlenen);
    _harf = [..._harf, ...List.filled(_enCokHarf, 0)];

    if (_coz(n) && _hata & 8 == 0) {
      if (_isaret & 1 != 0) _harf[0] |= 0x80;
      if (_hata & 0x10 != 0) {
        for (var i = 0; i < n; i++) {
          if (sesBilgisi[_harf[i] & 31] & 0x80 == 0) _harf[i] = uyumUnluleri[_uyum & 3];
        }
        _hata &= ~0x10;
      }
      return _ekle(_harf, n);
    }
    if (!ayarlar.oneriGetirme) return;

    if (_hata & 8 != 0) {
      const sert = {1: 0x13, 2: 0x03, 4: 0x18, 8: 0x0d};
      _harf[_yumusamaYeri] = sert[_harf[_yumusamaYeri]] ?? _harf[_yumusamaYeri];
    }
    // Yazılan metin aynı tamponda durduğu için sözcükten sonraki bayt metnin
    // devamıdır: nokta ya da 0.
    _asil = [..._harf.take(n), _kip & 4 != 0 ? 0x2e : 0, ...List.filled(_enCokHarf, 0)];
    if (n == 1) _ekle([0x11], 1);

    // Fazla harf
    _uzaklik = 8;
    for (var i = 0; i < n; i++) {
      _harf.setRange(0, i, _asil);
      _harf.setRange(i, n - 1, _asil, i + 1);
      if (_coz(n - 1)) _ekle(_harf, n - 1);
    }
    // Yer değiştirmiş iki harf
    for (var i = 0; i < n - 1; i++) {
      _harf.setRange(0, n, _asil);
      _harf[i] = _asil[i + 1];
      _harf[i + 1] = _asil[i];
      if (_coz(n)) _ekle(_harf, n);
    }
    // İlk iki harfte eksik ya da yanlış harf
    _harf[0] = 0x1d;
    _harf.setRange(1, n + 1, _asil);
    _harfDene(0, n + 1);
    _harf[0] = _asil[0];
    _harf[1] = 0x1d;
    _harf.setRange(2, n + 1, _asil, 1);
    _harfDene(1, n + 1);
    _harf.setRange(0, n, _asil);
    _harfDene(0, n);
    _harf.setRange(0, n, _asil);
    _harfDene(1, n);
    if (n <= 2) return;

    // İlk iki harfi doğru, kökünde bir harfi eksik ya da yanlış
    _isaret = ilkIsaret;
    _harf.setRange(0, n, _asil);
    final (alt, ust) = _ilkIkiAraligi();
    _kullaniciMi = false;
    _on = 2;
    _toplam = n - 2;
    for (_no = alt; _no <= ust; _no++) {
      _kokBenzet();
    }
    _kullaniciMi = true;
    _on = 0;
    _toplam = n;
    for (_no = 0; _no < kullanici.length; _no++) {
      _kokBenzet();
    }

    // Kökü doğru, eki yanlış; kesmesi eksik ya da fazla; bitişik iki sözcük
    var m = 0;
    for (var i = 0; i < n; i++) {
      if (_asil[i] != _kesme) _asil[m++] = _asil[i];
    }
    if (m <= 3) return;
    _kullaniciMi = false;
    _on = 2;
    _toplam = m - 2;
    for (_boy = m - 2; _boy >= 0 && alt <= ust; _boy--) {
      _asildaAra(alt, ust, _sozcukSayisi - 1);
    }
    _kullaniciMi = true;
    _on = 0;
    _toplam = m;
    for (_boy = m; _boy >= 2; _boy--) {
      _asildaAra(0, kullanici.length - 1, kullanici.length);
    }
  }

  /// 0x19c7: [_harf]'in ilk iki harfiyle başlayan sözcüklerin aralığı.
  (int, int) _ilkIkiAraligi() {
    if (_isaret & 0x10 != 0 || _harf[0] == _kesme || _harf[1] == _kesme) return (0, -1);
    final ilkIki = _harf[0] << 5 | _harf[1];
    return (_dizin(ilkIki), _dizin(ilkIki + 1) - 1);
  }

  /// [_asil]'ın başındaki [_boy] harflik kökü arar, bulduklarının ekini onarır.
  void _asildaAra(int alt, int ust, int son) {
    final harf = _harf;
    int ara(int Function() islem) {
      _harf = _asil;
      final r = islem();
      _harf = harf;
      return r;
    }

    if (_boy > 0) {
      _no = ara(() => _ara(alt, ust));
      if (_no < 0) return;
    } else {
      _no = alt;
      _kok = _govde(alt);
      _sinif = _sinifNo(alt);
      if (_kok.isNotEmpty) return;
    }
    do {
      _kokunEkiniOnar();
      _no++;
    } while (_no < son && ara(() => _karsilastir(_no)) == 0);
  }

  static int _yer(int kod) => klavyeYerleri[kod & 31];

  /// 0x10e4: [yer]deki harfin yerine sırayla bütün harfler.
  void _harfDene(int yer, int n) {
    final asilYer = _yer(_harf[yer]);
    for (var k = 0; k < 32; k++) {
      _harf[yer] = k;
      if (_coz(n)) {
        _uzaklik = (_yer(k) - asilYer).abs();
        _ekle(_harf, n);
      }
      for (var i = 0; i < n; i++) {
        _harf[i] &= 0x1f;
      }
    }
  }

  /// 0x116c: [_no] kökü, yazılandan bir harf farklıysa.
  void _kokBenzet() {
    final kok = _kok = _govde(_no);
    _sinif = _sinifNo(_no);
    final boy = kok.length, t = _toplam;
    if (boy == 0 || t + 1 < boy) return;

    var fark = 0, yer = 0, w = _on;
    for (var i = 0; i < boy && fark < 2; i++) {
      if (kok[i] & 0x5f != _asil[w]) {
        fark++;
        yer = i;
      } else {
        w++;
      }
    }
    if (fark == 1) {
      _harf.setRange(0, _on + yer, _asil);
      _harf[_on + yer] = kok[yer];
      _harf.setRange(_on + yer + 1, _on + t + 1, _asil, _on + yer);
      _boy = boy - 1;
      if (_dene(_on + boy, t - _boy)) {
        _uzaklik = 8;
        _ekle(_harf, _on + t + 1);
      }
    }

    if (t < boy) return;
    fark = 0;
    for (var i = 0; i < boy && fark < 2; i++) {
      if (kok[i] & 0x5f != _asil[_on + i]) {
        fark++;
        yer = i;
      }
    }
    if (fark != 1) return;
    _harf.setRange(0, _on + t, _asil);
    _harf[_on + yer] = kok[yer];
    _boy = boy;
    if (_dene(_on + boy, t - boy)) {
      _uzaklik = (_yer(kok[yer]) - _yer(_asil[_on + yer])).abs();
      _ekle(_harf, _on + t);
    }
  }

  /// 0x1396: bulunan kökün ardındaki eki onarır ya da iki sözcüğe ayırır.
  void _kokunEkiniOnar() {
    var yer = _on + _boy;
    final p = yer, boy = _toplam - _boy;
    if (!_kokuBaslat()) return;
    _harf.setRange(0, yer, _asil);
    if (_isaret & 1 != 0) _harf[0] |= 0x80;
    if (_sonDenetim()) {
      _uzaklik = 0;
      _ikiyeAyir(yer, boy, p);
    }
    if (_b & 4 != 0) return;
    if (_isaret & 5 != 0) {
      if (_isaret & 1 != 0) _ekiOnar(yer, p, boy);
      _b |= 0x80;
      _harf[yer++] = _kesme;
    }
    _ekiOnar(yer, p, boy);
  }

  /// 0x144d: [_harf]'in ilk [yer] harfi bir sözcük, [_asil]'da [p]'den sonraki
  /// [boy] harf ikinci sözcük mü?
  void _ikiyeAyir(int yer, int boy, int p) {
    final (durum, toplam, kokBoyu, no, on, uyum, isaret, kip, hata, kullaniciMi) = (
      _durum,
      _toplam,
      _boy,
      _no,
      _on,
      _uyum,
      _isaret,
      _kip,
      _hata,
      _kullaniciMi,
    );
    _uyum = _c & 3;
    final gecici = _harf.sublist(0, yer);
    _harf.setRange(0, boy, _asil, p);
    _kip &= ~8;
    _isaret &= ~1;
    if (_coz(boy) && _hata & 0x18 == 0) {
      if (_isaret & 1 != 0) _harf[0] |= 0x80;
      final iki = [...gecici, _bosluk, ..._harf.take(boy)];
      _isaret = isaret;
      _hata = hata;
      _uyum = uyum;
      _ekle(iki, iki.length);
    }
    _harf.setRange(0, yer, gecici);
    _durum = durum;
    _toplam = toplam;
    _boy = kokBoyu;
    _no = no;
    _on = on;
    _uyum = uyum;
    _isaret = isaret;
    _kip = kip;
    _hata = hata;
    _kullaniciMi = kullaniciMi;
  }

  /// 0x158a: [_asil]'da [p]'den başlayan [boy] harflik eki, bir harfi eksik ya
  /// da yanlış eklerle dener; sonucu [_harf]'e [yer]den başlayarak yazar.
  void _ekiOnar(int yer, int p, int boy) {
    for (var no = 0; no < _ekSayisi; no++) {
      final ek = _ekler[no], n = ek.length;
      if (n > boy + 1) continue;

      var fark = 0, farkYeri = 0, w = p;
      for (var i = 0; i < n && fark < 2; i++) {
        _asil[w] != ek[i] ? fark++ : w++;
      }
      if (fark == 1) {
        final once = _durum;
        _harf.setRange(yer, yer + n, ek);
        _harf.setRange(yer + n, yer + boy + 1, _asil, p + n - 1);
        if (_ekleriCoz(yer, boy + 1) && _c & 0x80 == 0) {
          _uzaklik = 8;
          _ekle(_harf, yer + boy + 1);
        }
        _durum = once;
      }

      if (boy < n) continue;
      fark = 0;
      for (var i = 0; i < n && fark < 2; i++) {
        if (_asil[p + i] != ek[i]) {
          fark++;
          farkYeri = i;
        }
      }
      if (fark >= 2 || !_ekUyar(no)) continue;
      final once = _durum;
      _ekiAl(no);
      _b &= 0x18;
      _harf.setRange(yer, yer + n, ek);
      final kalan = boy - n;
      if ((kalan == 0 || _ekleriCoz(p + n, kalan, _asil)) && _c & 0x80 == 0) {
        _uzaklik = fark == 0 ? 0 : (_yer(ek[farkYeri]) - _yer(_asil[p + farkYeri])).abs();
        _harf.setRange(yer + n, yer + boy, _asil, p + n);
        _ekle(_harf, yer + boy);
      }
      if (fark == 0 && kalan != 0) {
        if (_c & 0x80 == 0) {
          _uzaklik = 1;
          _ikiyeAyir(yer + n, kalan, p + n);
        }
        _ekiOnar(yer + n, p + n, kalan);
      }
      _durum = once;
    }
  }

  /// Kökü sözlükteki yazılışıyla (şapkalı) yazar.
  void _kokuYaz(List<int> hedef) {
    final kok = _govde(_no);
    for (var i = 0; i < kok.length; i++) {
      hedef[_on + i] = kok[i];
    }
  }

  static const _bosluk = 0x21;

  /// 0xf93: öneriyi büyük harfi ve noktasıyla listeye ekler. [harfler] değişir;
  /// arama aynı tamponla sürer.
  void _ekle(List<int> harfler, int n) {
    final soruIsareti = _kip & 8 != 0;
    _kip &= ~8;
    if (_hata & 0x58 != 0) return;
    var buyuk = 0;
    if (_isaret & 4 != 0) {
      _kokuYaz(harfler);
    } else {
      buyuk = _buyukluk;
      if (_hata & 2 != 0 || _uyum & 0x80 != 0) buyuk |= 1;
      if (_buyukluk & 4 != 0) buyuk = 1;
    }
    final s = StringBuffer();
    for (var i = 0; i < n; i++) {
      if (buyuk & 1 != 0 && i == 0 || buyuk & 2 != 0) harfler[i] |= 0x80;
      final k = harfler[i];
      s.write(k & 0x7f == _bosluk ? ' ' : kodHarfleri[k] ?? '');
    }
    if (soruIsareti) s.write('?');
    if (_b & 0x84 == 0x84) s.write('.');

    final metin = s.toString(), eski = _oneriler.indexOf(metin);
    if (eski >= 0) {
      if (_enYakin == 0) return;
      _enYakin = _uzaklik == 0 ? 0 : 1;
      _oneriYeri = eski;
      return;
    }
    if (_uzaklik < _enYakin) {
      _enYakin = _uzaklik;
      _oneriYeri = _oneriler.length;
    }
    _oneriler.add(metin);
  }
}
