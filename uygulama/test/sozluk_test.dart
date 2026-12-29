import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:moonstar_retro/sozluk/anlam_bicimlendirici.dart';
import 'package:moonstar_retro/sozluk/kelime_girdisi.dart';
import 'package:moonstar_retro/sozluk/sozluk_deposu.dart';

void main() {
  late List<KelimeGirdisi> girdiler;

  setUpAll(() {
    final icerik = File('assets/veri/ingilizce-turkce.tsv').readAsStringSync();
    girdiler = KelimeGirdisi.tsvDen(icerik);
  });

  KelimeGirdisi ilkEslesen(String soz) => girdiler.firstWhere((g) => g.ingilizce == soz);
  List<KelimeGirdisi> tumEslesenler(String soz) => girdiler.where((g) => g.ingilizce == soz).toList();

  test('TSV 17.988 madde içeriyor', () {
    expect(girdiler.length, 17988);
  });

  test('apple -> elma, tek anlam numarasız gösterilir', () {
    final g = ilkEslesen('apple');
    expect(g.karsiliklar, ['elma']);
    final satirlar = anlamSatirlariOlustur(g.karsiliklar);
    expect(satirlar, hasLength(1));
    expect(satirlar.single.gorunenMetin, 'elma');
    expect(satirlar.single.temizMetin, 'elma');
  });

  test('zoo -> hayvanat bahçesi', () {
    final g = ilkEslesen('zoo');
    expect(g.karsiliklar, ['hayvanat bahçesi']);
    expect(anlamSatirlariOlustur(g.karsiliklar).single.gorunenMetin, 'hayvanat bahçesi');
  });

  test('book: birden çok anlam numaralanır, eş karşılıklar girintili', () {
    final g = ilkEslesen('book');
    final satirlar = anlamSatirlariOlustur(g.karsiliklar);
    expect(satirlar, hasLength(12));
    expect(satirlar.first.gorunenMetin, ' 1.kitap');
    expect(satirlar.first.temizMetin, 'kitap');

    final deste = satirlar.firstWhere((s) => s.temizMetin == 'deste');
    expect(deste.gorunenMetin, ' 3.deste');
    final paket = satirlar.firstWhere((s) => s.temizMetin == 'paket');
    expect(paket.gorunenMetin, '   paket');

    expect(satirlar.last.gorunenMetin, '   rezerve etmek');
    expect(satirlar.last.temizMetin, 'rezerve etmek');
  });

  test('Christ: eş anlamlı ünlemler aynı grupta girintili kalır', () {
    final g = ilkEslesen('Christ');
    final satirlar = anlamSatirlariOlustur(g.karsiliklar);
    expect(satirlar.map((s) => s.gorunenMetin), [
      ' 1.İsa',
      ' 2.Hay Allah!',
      '   Vay canına!',
      '   Amanın!',
      '   Eyvah!',
    ]);
    // Alt kutuda numarasız/girintisiz gösterilecek temiz metinler:
    expect(satirlar.map((s) => s.temizMetin), ['İsa', 'Hay Allah!', 'Vay canına!', 'Amanın!', 'Eyvah!']);
  });

  test('auction: aynı adda biri dolu biri tanımı boş iki ayrı madde', () {
    final tumu = tumEslesenler('auction');
    expect(tumu, hasLength(2));
    expect(tumu.any((g) => g.karsiliklar.isEmpty), isTrue);
    expect(tumu.any((g) => g.karsiliklar.isNotEmpty), isTrue);

    final bosOlan = tumu.firstWhere((g) => g.karsiliklar.isEmpty);
    expect(anlamSatirlariOlustur(bosOlan.karsiliklar), isEmpty);
  });

  test('live: süzülen sözcükler ve anlamlar referans/ingilizce-turkce.jpg ile aynı', () {
    final indeksler = SozlukDeposu.onekeGoreSuz(girdiler, 'live');
    expect(indeksler.map((i) => girdiler[i].ingilizce), [
      'live',
      'liveable',
      'livelihood',
      'lively',
      'liven',
      'liver',
      'livery',
      'livestock',
    ]);
    // Görüntüde ilk 11 satır görünüyor, kalanı kaydırma çubuğunun altında.
    final satirlar = anlamSatirlariOlustur(girdiler[indeksler.first].karsiliklar);
    expect(satirlar.take(11).map((s) => s.gorunenMetin), [
      ' 1.yaşamak',
      ' 2.oturmak',
      '   yaşamak',
      ' 3.gereksinimlerini karşılamak',
      '   geçinmek',
      ' 4.diri',
      '   canlı',
      ' 5.(bomba,vb.) patlamamış',
      '   canlı',
      ' 6.elektrikle yüklü',
      '   cereyanlı',
    ]);
  });

  test('önekle süzme: büyük/küçük harf duyarsız, orijinal sırayı korur', () {
    final indeksler = SozlukDeposu.onekeGoreSuz(girdiler, 'APP');
    expect(indeksler, isNotEmpty);
    for (final i in indeksler) {
      expect(girdiler[i].ingilizce.toLowerCase().startsWith('app'), isTrue);
    }
    final sirali = List<int>.from(indeksler)..sort();
    expect(indeksler, sirali);
    expect(indeksler.any((i) => girdiler[i].ingilizce == 'apple'), isTrue);
  });

  test('boş önek tüm listeyi aynı sırayla döndürür', () {
    final indeksler = SozlukDeposu.onekeGoreSuz(girdiler, '');
    expect(indeksler, List<int>.generate(girdiler.length, (i) => i));
  });
}
