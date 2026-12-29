/// Windows 3.x görünümüyle ilgili ortak sabitler: renkler ve ölçek.
///
/// Orijinal MTU.EXE kaynaklarındaki pencere/kontrol koordinatları piksel değil
/// "dialog unit" (DLU) cinsinden (bkz. cikti/arayuz.txt başı). 1 DLU'nun kaç
/// piksel ettiği kaynakta yazmıyor; cikti/bitmap/499.png (StBm, DLG 700,
/// kutu 24x32 DLU) tam olarak 48x64 piksel çıktığından 1 DLU = 2 piksel
/// olduğu ölçülerek bulundu. Düğme resimleri (ör. 1501.png, 32x20 DLU kutusu
/// için 63x39 piksel) bu değere 1 piksel farkla yaklaşıyor; bu küçük fark
/// orijinal çizimlerin kendi yuvarlamasından kaynaklanıyor, resimler kendi
/// gerçek boyutlarıyla kullanılıyor (yeniden ölçeklenmiyor).
library;

import 'package:flutter/widgets.dart';

/// 1 dialog unit = bu kadar "doğal" piksel (yukarıdaki ölçümle doğrulandı).
const double dluPiksel = 2.0;

/// Ekranda keskin görünmesi için uygulanan tam sayı büyütme katsayısı.
const int goruntuKatsayisi = 2;

/// Bir DLU'yu nihai ekran pikseline çevirir.
double dlu(num deger) => deger * dluPiksel * goruntuKatsayisi;

/// Bir orijinal piksel kalınlığında kenar çizgisi.
BorderSide win31Cizgi(Color renk) => BorderSide(color: renk, width: goruntuKatsayisi.toDouble());

const renkZemin = Color(0xFFC0C0C0); // klasik Windows 3.x gri (COLOR_BTNFACE)
const renkAcikKenar = Color(0xFFFFFFFF);
const renkKoyuKenar = Color(0xFF808080);
const renkKaraKenar = Color(0xFF000000);
const renkListeZemin = Color(0xFFFFFFFF);
const renkSecili = Color(0xFF000080); // klasik Windows 3.x seçim lacivert
const renkSeciliYazi = Color(0xFFFFFFFF);
const renkYazi = Color(0xFF000000);

/// Orijinal pencerelerin yazı satırı yüksekliği: 16 piksel = 8 DLU
/// (referans/ingilizce-turkce.jpg'de liste satırlarından ölçüldü).
const double satirYuksekligiDlu = 8;

/// Orijinal pencereler Windows'un kalın "System" bitmap fontunu kullanıyor
/// (16 piksel satır, 1 DLU = 2 piksel de buradan geliyor). Font Windows'a ait
/// ve elimizde yok; en yakın olarak kalın Arial kullanılıyor. Harf biçimleri
/// bu yüzden orijinaliyle birebir aynı değil: bilinen eksik.
const TextStyle win31YaziStili = TextStyle(
  color: renkYazi,
  fontSize: 14.0 * goruntuKatsayisi,
  height: 16 / 14,
  letterSpacing: 0,
  fontWeight: FontWeight.bold,
  fontFamily: 'Arial',
  fontFamilyFallback: ['Helvetica'],
);

/// Sabit satır yüksekliği: yazı, orijinaldeki gibi 16 piksellik satıra oturur.
const StrutStyle win31Satir = StrutStyle(
  fontSize: 14.0 * goruntuKatsayisi,
  height: 16 / 14,
  fontWeight: FontWeight.bold,
  fontFamily: 'Arial',
  fontFamilyFallback: ['Helvetica'],
  forceStrutHeight: true,
);
