/// Oyunun sözcükleri. Listeleri araclar/oyun_sozcukleri.py orijinal programın
/// seçme kuralıyla çıkarır.
library;

import 'dart:math';

import 'package:flutter/services.dart';

import '../pencereler/pencere_yonetimi.dart';

/// "Oyun Kelimeleri" penceresindeki seçenekler (DLG 2213).
enum OyunKaynagi {
  anaSozluk('Ana Sözlükten', 'oyun-ana'),
  kullaniciSozlugu('Kullanıcı Sözlükten', 'oyun-kullanici');

  const OyunKaynagi(this.yazi, this.dosya);

  final String yazi;
  final String dosya;
}

final _rastgele = Random();

Future<String> oyunSozcuguSec(OyunKaynagi kaynak) async {
  final metin = await rootBundle.loadString('assets/veri/${kaynak.dosya}.txt');
  final sozcukler = metin.trimRight().split('\n');
  return sozcukler[_rastgele.nextInt(sozcukler.length)];
}

const _kaynakAnahtari = 'oyunKaynagi';

/// Seçilen kaynak, oyun penceresi kapansa da program açık kaldıkça geçerlidir.
Future<OyunKaynagi> oyunKaynaginiOku() async =>
    OyunKaynagi.values[await saklananiOku(_kaynakAnahtari) ?? OyunKaynagi.anaSozluk.index];

Future<void> oyunKaynaginiSakla(OyunKaynagi kaynak) => sakla(_kaynakAnahtari, kaynak.index);
