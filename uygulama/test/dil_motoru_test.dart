import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:moonstar_retro/dil/dil_motoru.dart';

/// Beklenenler orijinal programın ekranından (referans/windows98, DENEME.md).
void main() {
  oku(String ad) => File('assets/veri/MTU.$ad').readAsBytesSync();
  final motor = DilMotoru(tur: oku('TUR'), tes: oku('TES'), ing: oku('ING'), soz: oku('SOZ'));

  String? tiSecili(String s) {
    final r = motor.turkceIngilizce(s);
    return r?.terimler[r.secili].metin;
  }

  group('Türkçe / İngilizce', () {
    test('kökün kaydındaki terimler kayıttaki sırayla gelir', () {
      final r = motor.turkceIngilizce('geliyorum')!;
      expect(r.terimler.map((t) => t.metin), [
        'gelecek', 'gelecek hafta', 'gelecek zaman', 'gelişmek', 'gelişmiş', 'geliştirmek', 'gelmek', 'gelip geçici',
        'gelip gitmek', //
      ]);
      expect(r.terimler[r.secili].karsiliklar, [
        ' 1.to grow up', ' 2.to grow healthy', ' 3.to mature', ' 4.to take progress', '   to develop', //
      ]);
    });

    test('seçili gelen terim, yazılanla baştan en çok harfi tutan', () {
      expect(tiSecili('geliyorum'), 'gelişmek');
      expect(tiSecili('okulda'), 'okuldan kaçmak');
      expect(tiSecili('okuldan'), 'okuldan kaçmak');
      expect(tiSecili('okumak'), 'okumak');
      expect(tiSecili('göz'), 'göz');
      expect(tiSecili('GÖZ'), 'göz');
    });

    test('geçersiz ek ya da boşluk sonucu boşaltır', () {
      for (final s in ['', 'o', 'okuld', 'okuldan ka', 'xyz']) {
        expect(motor.turkceIngilizce(s), isNull, reason: s);
      }
    });

    test('birbirini gösteren kayıtlarda takılmaz', () {
      expect(motor.turkceIngilizce('ahfat'), isNull);
      expect(motor.turkceIngilizce('itburun'), isNull);
    });

    test('alttaki kutuda numara ve girinti yok', () {
      expect(DilMotoru.numarasiz(' 1.to grow up'), 'to grow up');
      expect(DilMotoru.numarasiz('   to develop'), 'to develop');
      expect(DilMotoru.numarasiz('school'), 'school');
    });
  });

  group('Eş anlamlılar', () {
    List<String> adlar(String s) => [for (final g in motor.esAnlamlilar(s)!.gruplar) g.ad];

    test('grup adları ve sırası', () {
      expect(adlar('acı'), ['1.Anlam', '2.Anlam', 'Mecaz', '3.Anlam', 'Mecaz', 'Türemiş']);
      expect(adlar('öz'), ['1.Anlam', '2.Anlam', '3.Anlam', 'Türemiş']);
    });

    test('sözcükler Türk alfabesiyle sıralı', () {
      expect(motor.esAnlamlilar('acı')!.gruplar.first.sozcukler, [
        'acılı', 'acımsı', 'acımtırak', 'acırak', 'baharatlı', 'baharlı', 'biberli', 'buruk', 'keskin', 'zehir gibi', //
      ]);
    });

    test('ekli sözcüğün kökü bulunur', () {
      expect(motor.esAnlamlilar('gözlerin')!.kok, 'göz');
      expect(motor.esAnlamlilar('nasılsın')!.kok, 'nasıl');
      expect(motor.esAnlamlilar('ağacın')!.kok, 'ağaç');
    });

    test('yönlendirmede kök aranan sözcük, listede onun yerine asıl başlık', () {
      final r = motor.esAnlamlilar('okul')!;
      expect(r.kok, 'okul');
      expect(r.gruplar.single.sozcukler.take(14), [
        'akademi', 'anaokulu', 'darülfünun', 'dershane', 'enstitü', 'fakülte', 'idadî', 'ilkokul', 'kolej',
        'konservatuar', 'lise', 'medrese', 'mektep', 'ortaokul', //
      ]);
      expect(r.gruplar.single.sozcukler, isNot(contains('okul')));
    });

    test('iki adımlı yönlendirme izlenir, kendini gösteren boş kalır', () {
      expect(motor.esAnlamlilar('bavul')!.gruplar, isNotEmpty);
      expect(motor.esAnlamlilar('deminden')!.gruplar, isEmpty);
    });
  });
}
