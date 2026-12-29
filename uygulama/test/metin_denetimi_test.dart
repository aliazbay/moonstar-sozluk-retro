import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:moonstar_retro/dil/dil_motoru.dart';
import 'package:moonstar_retro/dil/metin_denetimi.dart';
import 'package:moonstar_retro/dil/metin_dosyasi.dart';
import 'package:moonstar_retro/dil/metin_islemleri.dart';

/// Türkçe Denetim'in açılıştaki ayarları (MTU.INI).
const ayarlar = DilAyarlari(ozelIsimYumusama: true, sapka: 1);

void main() {
  oku(String ad) => File('assets/veri/MTU.$ad').readAsBytesSync();
  late DilMotoru motor;
  setUp(() {
    motor = DilMotoru(tur: oku('TUR'), tes: oku('TES'), ing: oku('ING'), soz: oku('SOZ'))..ayarlar = ayarlar;
  });

  bool dogru(String onceki, String sozcuk) {
    motor.oncekiSozcuk(onceki);
    return motor.denetle(sozcuk);
  }

  Oneriler oneriler(String onceki, String sozcuk) {
    expect(dogru(onceki, sozcuk), isFalse, reason: sozcuk);
    return motor.oneriler();
  }

  /// Metindeki bütün duraklar; her birinde Devam denir.
  List<String> duraklar(String metin, {bool paragrafBasi = true}) {
    final d = MetinDenetimi(motor, metin, 0, paragrafBasi: paragrafBasi);
    final sonuc = <String>[];
    for (var s = d.ilerle(); s != null; s = d.ilerle()) {
      sonuc.add(metin.substring(s.bas, s.son));
      d.devam(s);
    }
    return sonuc;
  }

  group('sözcük denetimi', () {
    test('ekli, özel ve kısaltma sözcükler doğru', () {
      for (final s in ['okuldan', 'geliyorum', 'kitabı', 'Ankara', "Ankara'da", 'TÜRKİYE', 'Prof.', 'XIV']) {
        expect(dogru('ev', s), isTrue, reason: s);
      }
      for (final s in ['kitab', 'ankara', 'geliyorm', 'tÜrk', 'XIB']) {
        expect(dogru('ev', s), isFalse, reason: s);
      }
    });

    test('da / de / mi önceki sözcüğe uyar', () {
      expect(dogru('ev', 'de'), isTrue);
      expect(dogru('okul', 'da'), isTrue);
      expect(dogru('okul', 'mu'), isTrue);
      final o = oneriler('ev', 'da');
      expect(o.liste[o.secili], 'de');
    });

    test('nasilsin: orijinal penceredeki dokuz öneri', () {
      expect(DilMotoru.turkceSirala(oneriler('Haber', 'nasilsin').liste), [
        'asilsin', 'basilsin', 'gasilsin', 'nailsin', 'nâkilsin', 'nakilsin', 'nasipsin', 'nazilsin', 'nesilsin', //
      ]);
    });

    test('öneriler', () {
      expect(oneriler('', 'nasılsın').liste, ['Nasılsın']);
      expect(motor.yalnizBuyukHarf, isTrue);
      expect(oneriler('ev', 'herşey').liste, contains('her şey'));
      expect(oneriler('ev', 'Ahmetin').liste, contains("Ahmet'in"));
      expect(oneriler('ev', 'kagıt').liste, contains('kâğıt'));
      expect(oneriler('ev', 'xqz').liste, isEmpty);
    });

    test('ayarlar', () {
      // Şapka denetimi: Yok, Var, Tam
      for (final (sapka, kagit, ilave) in [(0, true, true), (1, false, true), (2, false, false)]) {
        motor.ayarlar = DilAyarlari(ozelIsimYumusama: true, sapka: sapka);
        expect((dogru('ev', 'kağıt'), dogru('ev', 'ilave')), (kagit, ilave), reason: '$sapka');
      }
      motor.ayarlar = const DilAyarlari(oneriGetirme: false);
      expect(oneriler('ev', 'geliyorm').liste, isEmpty);
    });
  });

  group('metin taraması', () {
    test('orijinal programın deneme metninde yalnız gerçek hatalarda durur', () {
      final metin = MetinDosyasi.coz(File('../orijinal/TEST').readAsBytesSync())!.metin;
      expect(duraklar(metin), ['Akat', 'Göceçlik', 'Emsan', 'Ofas', 'dir', 'gibi']);
    });

    test('cümle ve paragraf başı büyük harf ister', () {
      expect(duraklar('eve geldi. sonra gitti\ngitti'), ['eve', 'sonra', 'gitti']);
      expect(duraklar('eve geldi. sonra gitti\ngitti', paragrafBasi: false), ['eve', 'sonra']);
    });

    test('Devam denen sözcük bir daha sorulmaz', () {
      expect(duraklar('Eve xqz geldi xqz gitti'), ['xqz']);
    });

    test('noktalama hatası: Devam sözcüğü denetler, Değiştir boşluk koyar', () {
      final d = MetinDenetimi(motor, 'Eve geldi,gitti', 0);
      final n = d.ilerle()! as NoktalamaHatasi;
      expect((n.hatali, n.dogru), ('geldi,g', 'geldi, g'));
      d.degistir(n);
      expect(d.metin, 'Eve geldi, gitti');
      expect(d.ilerle(), isNull);
      expect(duraklar('Eve geldi,gitti'), ['geldi,g']);
      expect(duraklar('Sultan II.Murat geldi'), isEmpty);
    });

    test('Değiştir cümlenin noktasını korur', () {
      final d = MetinDenetimi(motor, 'Eve geldim xqz. Sonra gittim', 0);
      final h = d.ilerle()! as HataliSozcuk;
      expect(h.yazilis, 'xqz.');
      d.degistir(h, 'dün');
      expect(d.metin, 'Eve geldim dün. Sonra gittim');
      expect(d.ilerle(), isNull);
    });

    test('imleçten önceki sözcükten başlar', () {
      const metin = 'Xqz geldi xqz gitti';
      final d = MetinDenetimi(motor, metin, 12);
      expect(d.ilerle()!.bas, 10);
    });

    test('biçim kodları atlanır', () {
      expect(duraklar('<BL>Ankara<BL> <IT>Eve geldi'), isEmpty);
    });

    test('kontrol sözlüğündeki sözcükte durur', () {
      final kontrol = <SozlukKaydi>[];
      motor.sozcukEkle(kontrol, 'kitap', SozcukTipi.cinsIsim, ek: 7, yumusar: true);
      final d = MetinDenetimi(motor, 'Evde kitabı okudum', 0, kontrol: kontrol);
      expect((d.ilerle()! as KontrolSozcugu).bas, 5);
      expect(d.ilerle(), isNull);
    });

    test('yazarken denetim', () {
      YazarkenHata? hata(String m) => yazarkenDenetle(motor, m, m.length, paragrafBasi: true);
      expect(hata('Eve geldi'), isNull);
      expect(hata('Eve geldy'), YazarkenHata.yanlis);
      expect(hata('eve'), YazarkenHata.buyukHarf);
      expect(hata('Eve,geldi'), YazarkenHata.buyukHarf);
    });
  });

  group('kullanıcı sözlüğü', () {
    test('programla gelen sözlük: orijinal penceredeki toplam ve sıra', () {
      final o = motor.sozlukOgeleri(motor.kullanici);
      expect(o, hasLength(2021));
      expect(o.take(7).map((e) => e.$1), ['Abant(d)', 'Abbas', 'ABC', 'ABD', 'Abdi', 'Abdioğlu', 'Abdulkerim']);
      expect(motor.tipi(motor.kullanici[o.first.$2]), SozcukTipi.ozelIsimCansiz);
    });

    test('ek sorusu sözcüğün son hecesine göre açılır', () {
      final s = motor.ekSorusu('kontrat', SozcukTipi.cinsIsim)!;
      expect(s.ornekler, hasLength(12));
      expect(s.ornekler[s.secili], 'kontrattı ');
      expect(s.yumusamis, 'kontrat, kontrad');
      final o = motor.ekSorusu('ofas', SozcukTipi.ozelIsimCansiz)!;
      expect(o.ornekler[o.secili], "Ofas'tı ");
      expect(o.yumusamis, isNull);
      expect(motor.ekSorusu('blogla', SozcukTipi.fiil), isNull);
    });

    test('eklenen sözcük ekleriyle tanınır, silinince unutulur', () {
      expect(dogru('ev', 'plotlar'), isFalse);
      final yer = motor.sozcukEkle(motor.kullanici, 'plot', SozcukTipi.cinsIsim, ek: 5);
      expect(motor.sozlukOgeleri(motor.kullanici), contains(('plot', yer)));
      for (final s in ['plot', 'plotlar', 'plottan', 'plotu']) {
        expect(dogru('ev', s), isTrue, reason: s);
      }
      expect(motor.sozcukEkle(motor.kullanici, 'plot', SozcukTipi.cinsIsim, ek: 5), -1);
      motor.sozcukSil(motor.kullanici, yer);
      expect(dogru('ev', 'plotlar'), isFalse);
    });

    test('yumuşayan sözcük iki kayıt tutar, birlikte silinir', () {
      final once = motor.kullanici.length;
      final yer = motor.sozcukEkle(motor.kullanici, 'zıplak', SozcukTipi.cinsIsim, ek: 7, yumusar: true);
      expect(motor.kullanici.length, once + 2);
      expect(motor.sozlukOgeleri(motor.kullanici).map((o) => o.$1), contains('zıplak(ğ)'));
      expect(dogru('ev', 'zıplağı'), isTrue);
      expect(dogru('ev', 'zıplaklar'), isTrue);
      expect(dogru('ev', 'zıplakı'), isFalse);
      motor.sozcukSil(motor.kullanici, yer);
      expect(motor.kullanici.length, once);
    });

    test('fiil', () {
      motor.sozcukEkle(motor.kullanici, 'blogla', SozcukTipi.fiil);
      for (final s in ['blogladım', 'bloglamak', 'blogluyor']) {
        expect(dogru('ev', s), isTrue, reason: s);
      }
    });

    test('dosyaya yazılıp okununca aynı', () {
      motor.sozcukEkle(motor.kullanici, 'plot', SozcukTipi.cinsIsim, ek: 5);
      final metin = motor.sozlukYaz(motor.kullanici);
      final okunan = motor.sozlukOku(metin);
      expect(motor.sozlukYaz(okunan), metin);
      expect(okunan.length, motor.kullanici.length);
      expect(motor.sozlukOgeleri(okunan), motor.sozlukOgeleri(motor.kullanici));
    });
  });

  test('Leb demeden: önce kullanıcı sözlüğü, sonra ana sözlük', () {
    expect(motor.tamamla('ok').take(10), [
      'Okan', 'Okay', 'Okmeydanı', 'Okşan', 'Oktay', 'ok', 'okaliptüs', 'okka', 'oklava', 'oklukirpi', //
    ]);
    expect(motor.tamamla('leb'), contains('leblebi'));
    expect(motor.tamamla('o'), isEmpty);
  });

  group('metin işlemleri', () {
    test('Türkçe büyük ve küçük harf', () {
      expect(buyukHarf('ışık için kâğıt 3'), 'IŞIK İÇİN KÂĞIT 3');
      expect(kucukHarf('IŞIK İÇİN KÂĞIT 3'), 'ışık için kâğıt 3');
    });

    test('imleçteki sözcük', () {
      String? al(String m, int yer) {
        final a = imlectekiSozcuk(m, yer);
        return a == null ? null : m.substring(a.bas, a.son);
      }

      expect(al("Ankara'da nasılsın?", 3), "Ankara'da");
      expect(al("Ankara'da nasılsın?", 18), 'nasılsın');
      expect(al('ev  ok', 3), isNull);
    });

    test('bul ve değiştir', () {
      const metin = 'Isı ısı IŞIK ısıtma';
      const hepsi = BulmaSecenekleri();
      expect(metindeBul(metin, 'ısı', 0, hepsi), (bas: 0, son: 3));
      expect(metindeBul(metin, 'ısı', 0, const BulmaSecenekleri(buyukKucuk: false)), (bas: 4, son: 7));
      expect(metindeBul(metin, 'ısı', 8, hepsi), (bas: 13, son: 16));
      expect(metindeBul(metin, 'ısı', 8, const BulmaSecenekleri(tekKelime: true)), isNull);
      expect(hepsiniDegistir(metin, 'ısı', 'iki', 0, hepsi)!.metin, 'İki iki IŞIK ikitma');
      expect(hepsiniDegistir(metin, 'xyz', 'iki', 0, hepsi), isNull);
      expect(yerineKonacak('IŞIK', 'iki', hepsi), 'İKİ');
    });

    test('tek paragraf yap', () {
      expect(tekParagrafYap('bir\niki \nüç bö-\nlük\n\nson\nsatır'), 'bir iki üç bölük\n\nson satır');
    });

    test('paragraf sıralama', () {
      expect(paragraflariSirala('şeker\nzil\nçay\nsu\ncam\nıslak\nin'), 'cam\nçay\nıslak\nin\nsu\nşeker\nzil');
      expect(paragraflariSirala('a\t2\nb\t1\nc', alan: 2), 'c\nb\t1\na\t2');
    });

    test('paragraf aralığı', () {
      const m = 'bir\niki\nüç';
      expect(paragrafAraligi(m, 5, 5), (bas: 4, son: 7));
      expect(paragrafAraligi(m, 1, 8), (bas: 0, son: 7));
    });

    test('istatistik: orijinal penceredeki sayılar', () {
      final i = MetinIstatistigi('naber nasilsin nasılsın?\nffdkl\nfdslfkdsklf\nşn\n\nnasılsın\n\n');
      expect((i.paragraf, i.kelime, i.harf, i.dosyaBoyu), (8, 7, 50, 67));
    });
  });

  test('metin dosyası açıldığı kodlamayla kaydedilir', () {
    final asil = File('../orijinal/TEST').readAsBytesSync();
    final d = MetinDosyasi.coz(asil)!;
    expect(d.kodlama, MetinKodlamasi.dos857);
    expect(d.yaz(), asil.sublist(0, asil.length - 1), reason: 'sondaki 0x1a dışında');
    final w = MetinDosyasi.coz(const MetinDosyasi('ışık şey', kodlama: MetinKodlamasi.windows1254).yaz())!;
    expect((w.metin, w.kodlama), ('ışık şey', MetinKodlamasi.windows1254));
    expect(const MetinDosyasi('ышı', kodlama: MetinKodlamasi.windows1254).yaz().length, 6);
    expect(MetinDosyasi.coz(asil.sublist(0)..[5] = 0), isNull);
  });
}
