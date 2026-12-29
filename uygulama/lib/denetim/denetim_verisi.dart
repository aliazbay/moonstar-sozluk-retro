/// Editörün ve pencerelerinin ortak verisi: dil motoru, ayarlar, açık olan
/// kullanıcı ve kontrol sözlükleri.
library;

import '../dil/dil_deposu.dart';
import '../dil/dil_motoru.dart';
import 'denetim_ayarlari.dart';
import 'veri_klasoru.dart';

const _ayarDosyasi = 'ayarlar.json';
const _sozlukUzantisi = '.sozluk.txt';

/// Programla gelen kullanıcı sözlüğü.
const _asilAd = 'MTU';

/// Açık bir sözlük (DLG 2209).
class AcikSozluk {
  AcikSozluk(this.ad, this.kayitlar);

  /// Boşsa henüz adı yok.
  String ad;
  List<SozlukKaydi> kayitlar;
  bool degisti = false;
}

class DenetimVerisi {
  DenetimVerisi._(this.motor, this._klasor);

  static Future<DenetimVerisi> yukle([VeriKlasoru? klasor]) async {
    final v = DenetimVerisi._(await DilDeposu.yukle(), klasor ?? VeriKlasoru.varsayilan());
    final ayarlar = await v._klasor.oku(_ayarDosyasi);
    if (ayarlar != null) v.ayarlar.oku(ayarlar);
    v
      ..kullanici = await v._ac(v.ayarlar.kullaniciSozluk)
      ..kontrol = await v._ac(v.ayarlar.kontrolSozluk)
      ..uygula();
    return v;
  }

  final DilMotoru motor;
  final VeriKlasoru _klasor;
  final ayarlar = DenetimAyarlari();
  late AcikSozluk kullanici;
  late AcikSozluk kontrol;

  /// Ayarları ve kullanıcı sözlüğünü motora verir.
  void uygula() {
    motor
      ..ayarlar = ayarlar.dilAyarlari
      ..kullanici = kullanici.kayitlar;
  }

  Future<void> ayarlariSakla() {
    ayarlar
      ..kullaniciSozluk = kullanici.ad
      ..kontrolSozluk = kontrol.ad;
    return _klasor.yaz(_ayarDosyasi, ayarlar.yaz());
  }

  /// Kayıtlı sözlükler ve programla gelen.
  Future<List<String>> sozlukAdlari() async => DilMotoru.turkceSirala(
    {
      _asilAd,
      for (final ad in await _klasor.adlar())
        if (ad.endsWith(_sozlukUzantisi)) ad.substring(0, ad.length - _sozlukUzantisi.length),
    }.toList(),
  );

  Future<AcikSozluk> _ac(String ad) async {
    final metin = ad.isEmpty ? null : await _klasor.oku('$ad$_sozlukUzantisi');
    if (metin != null) return AcikSozluk(ad, motor.sozlukOku(metin));
    return AcikSozluk(ad, ad == _asilAd ? motor.asilKullanici() : []);
  }

  /// Adı verilen sözlüğü açar; yoksa o adla boş sözlük başlar.
  Future<void> sozlukAc(AcikSozluk sozluk, String ad) async {
    final yeni = await _ac(ad);
    sozluk
      ..ad = yeni.ad
      ..kayitlar = yeni.kayitlar
      ..degisti = false;
    uygula();
    await ayarlariSakla();
  }

  Future<void> sozlukKaydet(AcikSozluk sozluk) async {
    await _klasor.yaz('${sozluk.ad}$_sozlukUzantisi', motor.sozlukYaz(sozluk.kayitlar));
    sozluk.degisti = false;
    await ayarlariSakla();
  }
}
