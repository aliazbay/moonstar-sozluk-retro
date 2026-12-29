/// Editörün açıp kaydettiği düz metin dosyaları. Eski Türkçe dosyalar da
/// açılır: Windows (1254) ve DOS (857) kod sayfaları Türkçe harflerin sıklığından
/// ayırt edilir. Dosya, açıldığı kodlamayla kaydedilir.
library;

import 'dart:convert';
import 'dart:typed_data';

enum MetinKodlamasi { utf8, windows1254, dos857 }

const _windows1254 =
    '€\u0081‚ƒ„…†‡ˆ‰Š‹Œ\u008d\u008e\u008f\u0090‘’“”•–—˜™š›œ\u009d\u009eŸ'
    '\u00a0¡¢£¤¥¦§¨©ª«¬\u00ad®¯°±²³´µ¶·¸¹º»¼½¾¿ÀÁÂÃÄÅÆÇÈÉÊËÌÍÎÏĞÑÒÓÔÕÖ×ØÙÚÛÜİŞßàáâãäåæçèéêëìíîïğñòóôõö÷øùúûüışÿ';
const _dos857 =
    'ÇüéâäàåçêëèïîıÄÅÉæÆôöòûùİÖÜø£ØŞşáíóúñÑĞğ¿®¬½¼¡«»░▒▓│┤ÁÂÀ©╣║╗╝¢¥┐└┴┬├─┼ãÃ╚╔╩╦╠═╬¤ºªÊËÈ\ue000ÍÎÏ┘┌█▄¦Ì▀'
    'ÓßÔÒõÕµ\ue001×ÚÛÙìÿ¯´\u00ad±\ue002¾¶§÷¸°¨·¹³²■\u00a0';

/// indexOf bulamadığında (-1 + 0x80).
const _yok = 0x7f;

const _turkce = 'çğıöşüÇĞİÖŞÜ';

String _tablo(MetinKodlamasi k) => k == MetinKodlamasi.dos857 ? _dos857 : _windows1254;

class MetinDosyasi {
  const MetinDosyasi(this.metin, {this.kodlama = MetinKodlamasi.utf8, this.crlf = false});

  /// Paragraflar '\n' ile ayrılır.
  final String metin;
  final MetinKodlamasi kodlama;

  /// Dosyada paragraf sonu CR LF mi?
  final bool crlf;

  /// Düz metin değilse (Word belgesi, resim) null.
  static MetinDosyasi? coz(Uint8List veri) {
    var bayt = veri;
    // Eski DOS programları metnin sonuna 0x1a koyar.
    if (bayt.isNotEmpty && bayt.last == 0x1a) bayt = Uint8List.sublistView(bayt, 0, bayt.length - 1);
    if (bayt.contains(0)) return null;
    String metin;
    var kodlama = MetinKodlamasi.utf8;
    try {
      metin = utf8.decode(bayt);
    } on FormatException {
      int turkceSayisi(MetinKodlamasi k) =>
          bayt.where((b) => b >= 0x80 && _turkce.contains(_tablo(k)[b - 0x80])).length;
      kodlama = turkceSayisi(MetinKodlamasi.dos857) > turkceSayisi(MetinKodlamasi.windows1254)
          ? MetinKodlamasi.dos857
          : MetinKodlamasi.windows1254;
      final tablo = _tablo(kodlama);
      metin = [for (final b in bayt) b < 0x80 ? String.fromCharCode(b) : tablo[b - 0x80]].join();
    }
    return MetinDosyasi(
      metin.replaceAll('\r\n', '\n').replaceAll('\r', '\n'),
      kodlama: kodlama,
      crlf: metin.contains('\r\n'),
    );
  }

  /// Kodlamada karşılığı olmayan harf varsa dosya UTF-8 yazılır.
  Uint8List yaz() {
    final cikan = crlf ? metin.replaceAll('\n', '\r\n') : metin;
    if (kodlama != MetinKodlamasi.utf8) {
      final tablo = _tablo(kodlama);
      final yerler = [for (final c in cikan.codeUnits) c < 0x80 ? c : tablo.indexOf(String.fromCharCode(c)) + 0x80];
      if (!yerler.contains(_yok)) return Uint8List.fromList(yerler);
    }
    return utf8.encode(cikan);
  }
}
