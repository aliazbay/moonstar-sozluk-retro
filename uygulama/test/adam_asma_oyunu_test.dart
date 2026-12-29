import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:moonstar_retro/oyun/adam_asma_oyunu.dart';

void main() {
  late AdamAsmaOyunu oyun;
  setUp(() => oyun = AdamAsmaOyunu());

  test('başlamadan önce puan 10000, harfler kapalı, kutu boş', () {
    expect(oyun.puan, 10000);
    expect(oyun.suruyor, isFalse);
    expect(oyun.gorunenSozcuk, '');
    expect(oyun.harfEtkin('A'), isFalse);
    expect(oyun.harfEtkin(soruIsareti), isFalse);
  });

  test('doğru harf bütün yerlerinde açılır, puan değişmez', () {
    expect(oyun.basla('ABAJUR'), OyunSesi.basla);
    expect(oyun.gorunenSozcuk, '_ _ _ _ _ _');
    expect(oyun.harfSec('A'), OyunSesi.dogru);
    expect(oyun.gorunenSozcuk, 'A _ A _ _ _');
    expect(oyun.puan, 10000);
    expect(oyun.cizim, 0);
    expect(oyun.harfEtkin('A'), isFalse);
  });

  test('her yanlış puanı yarıya indirir, dokuzuncusunda oyun biter', () {
    oyun.basla('TEKİN');
    final puanlar = <int>[];
    for (final harf in 'ABCÇDFGĞ'.split('')) {
      expect(oyun.harfSec(harf), OyunSesi.yanlis);
      puanlar.add(oyun.puan);
    }
    expect(puanlar, [5000, 2500, 1250, 625, 312, 156, 78, 39]);
    expect(oyun.cizim, 8);
    expect(oyun.suruyor, isTrue);

    expect(oyun.harfSec('H'), OyunSesi.kaybetti);
    expect(oyun.puan, 0);
    expect(oyun.cizim, 9);
    expect(oyun.gorunenSozcuk, 'T E K İ N');
    expect(oyun.suruyor, isFalse);
  });

  test('? en soldaki kapalı harfi açar, puanı yarıya indirir, bir kez kullanılır', () {
    oyun.basla('ABAJUR');
    oyun.harfSec('A');
    expect(oyun.harfSec(soruIsareti), OyunSesi.dogru);
    expect(oyun.gorunenSozcuk, 'A B A _ _ _');
    expect(oyun.puan, 5000);
    expect(oyun.cizim, 0);
    expect(oyun.harfEtkin('B'), isFalse);
    expect(oyun.harfEtkin(soruIsareti), isFalse);
  });

  test('kazanınca puan kalır, darağacı silinir, yeni oyun her şeyi sıfırlar', () {
    oyun.basla('TEKİN');
    oyun.harfSec('A');
    for (final harf in 'TEKİ'.split('')) {
      oyun.harfSec(harf);
    }
    expect(oyun.cizim, 1);
    expect(oyun.harfSec('N'), OyunSesi.dogru);
    expect(oyun.suruyor, isFalse);
    expect(oyun.puan, 5000);
    expect(oyun.cizim, 0);
    expect(oyun.gorunenSozcuk, 'T E K İ N');
    expect(oyun.harfEtkin('B'), isFalse);

    oyun.basla('ABAJUR');
    expect(oyun.puan, 10000);
    expect(oyun.gorunenSozcuk, '_ _ _ _ _ _');
    expect(oyun.harfEtkin('T'), isTrue);
    expect(oyun.harfEtkin(soruIsareti), isTrue);
  });

  test('I ile İ ayrı harftir', () {
    oyun.basla('ALIŞKI');
    expect(oyun.harfSec('İ'), OyunSesi.yanlis);
    expect(oyun.harfSec('I'), OyunSesi.dogru);
    expect(oyun.gorunenSozcuk, '_ _ I _ _ I');
  });

  test('sözcük listeleri 5-15 harfli ve oyundaki harflerden', () {
    for (final (ad, sayi, dugmesiz) in [('oyun-ana', 17104, 7), ('oyun-kullanici', 1859, 0)]) {
      final sozcukler = File('assets/veri/$ad.txt').readAsStringSync().trimRight().split('\n');
      expect(sozcukler.length, sayi, reason: ad);
      expect(sozcukler.every((s) => s.length >= 5 && s.length <= 15), isTrue, reason: ad);
      // TEXAS, BORDEAUX gibi X ve W'li sözcükler orijinalde de var; bu
      // harflerin düğmesi yok, ancak ? ile açılabilirler.
      final eksik = sozcukler.where((s) => s.split('').any((h) => !oyunHarfleri.contains(h)));
      expect(eksik.length, dugmesiz, reason: '$ad: $eksik');
    }
  });
}
