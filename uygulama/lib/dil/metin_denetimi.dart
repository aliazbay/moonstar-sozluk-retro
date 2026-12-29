/// Türkçe Denetim'in metni tarayışı (F5 ve Shift+F5). MTU.EXE'nin 4. kod
/// kesiminden; parantez içindeki adresler oradaki işlevlerdir. Pencerelerden
/// bağımsızdır: editör, [MetinDenetimi.ilerle] nerede durursa onu gösterir.
library;

import 'dil_motoru.dart';
import 'dil_tablolari.dart';
import 'metin_islemleri.dart';

/// Metinden alınan bir sözcük (0xf58).
class TarananSozcuk {
  const TarananSozcuk(this.bas, this.son, this.yazilis, {this.noktalama, required this.paragrafBasi});

  final int bas, son;

  /// Sonunda nokta varsa onunla birlikte.
  final String yazilis;

  /// "geldi,gitti"deki virgül: ardından boşluksuz harf gelen işaret.
  final String? noktalama;

  /// Paragrafın ilk sözcüğü mü?
  final bool paragrafBasi;
}

const _noktalama = {'!', ',', '.', ':', ';', '?', '¿', '¡'};

bool _bosluk(String ch) => ch.codeUnitAt(0) <= 0x20 || ch == '\u00a0';

/// [yer]den sonraki ilk sözcük. Rakamlar, işaretler ve `<BL>` gibi biçim kodları
/// atlanır.
TarananSozcuk? siradakiSozcuk(String metin, int yer) {
  final n = metin.length;
  for (var i = yer; i < n; i++) {
    if (metin[i] == '<' && i + 3 < n && bicimKodlari.contains(buyukHarf(metin.substring(i + 1, i + 3)))) {
      i += 2;
      continue;
    }
    if (!harfMi(metin[i])) continue;

    final bas = i;
    while (i < n && (harfMi(metin[i]) || metin[i] == "'" && i + 1 < n && harfMi(metin[i + 1]))) {
      i++;
    }
    final sozcuk = metin.substring(bas, i);
    final isaret = i < n && _noktalama.contains(metin[i]) ? metin[i] : null;
    final paragraf = metin.lastIndexOf('\n', bas) + 1;
    return TarananSozcuk(
      bas,
      i,
      isaret == '.' ? '$sozcuk.' : sozcuk,
      noktalama: isaret != null && sozcuk.length > 1 && i + 1 < n && harfMi(metin[i + 1]) ? isaret : null,
      paragrafBasi: metin.substring(paragraf, bas).split('').every((ch) => !harfMi(ch)),
    );
  }
  return null;
}

/// [yer]den önceki sözcüğün başı: boşlukla ayrılmış son parça. Aynı paragrafta
/// yoksa [yer]in paragrafının başı.
int oncekiParcaBasi(String metin, int yer) {
  var i = yer;
  while (i > 0 && metin[i - 1] != '\n' && _bosluk(metin[i - 1])) {
    i--;
  }
  while (i > 0 && !_bosluk(metin[i - 1])) {
    i--;
  }
  return i;
}

sealed class DenetimDuragi {
  const DenetimDuragi(this.bas, this.son);

  /// Editörde seçilecek yer.
  final int bas, son;
}

/// DLG 2217
class HataliSozcuk extends DenetimDuragi {
  const HataliSozcuk(super.bas, super.son, this.yazilis, this.oneriler);

  final String yazilis;
  final Oneriler oneriler;
}

/// DLG 2218
class NoktalamaHatasi extends DenetimDuragi {
  const NoktalamaHatasi(super.bas, super.son, this.hatali, this.dogru);

  final String hatali, dogru;
}

/// Shift+F5: kontrol sözlüğünde bulunan sözcük.
class KontrolSozcugu extends DenetimDuragi {
  const KontrolSozcugu(super.bas, super.son);
}

class MetinDenetimi {
  /// Orijinal gibi imleçten önceki sözcükten başlar. Orijinal ona cümle başı
  /// gibi davranıp doğru yazılmış küçük harfli sözcüğü yanlış sayabiliyor;
  /// burada ondan önceki sözcüğe bakılır.
  ///
  /// [kontrol] verilirse taraması tam imleçten başlar; yoksa durduğu sözcükten
  /// ileri gidemezdi.
  MetinDenetimi(this._motor, this.metin, int imlec, {this.paragrafBasi = true, this.kontrol}) {
    _yer = kontrol == null ? oncekiParcaBasi(metin, imlec) : imlec;
    final onceki = oncekiParcaBasi(metin, _yer);
    var yazilis = '';
    for (var s = siradakiSozcuk(metin, onceki); s != null && s.son <= _yer; s = siradakiSozcuk(metin, s.son)) {
      yazilis = s.yazilis;
    }
    _motor.oncekiSozcuk(yazilis);
    _baglam = _motor.baglam;
  }

  final DilMotoru _motor;

  /// "Paragraf başı kontrol": paragrafın ilk sözcüğü büyük harfle başlamalı.
  final bool paragrafBasi;

  /// Verilirse yazım denetlenmez, yalnız bu sözlükteki sözcüklerde durulur.
  final List<SozlukKaydi>? kontrol;

  String metin;

  /// Tarama nereye geldi.
  int get yer => _yer;
  late int _yer;
  late int _baglam;

  TarananSozcuk? _duran;
  bool _noktalamaGecildi = false;

  /// "Devam" denen sözcükler; metin bitene kadar bir daha sorulmaz.
  final _gecilenler = <String>{};

  /// Sıradaki durağa kadar gider; metin bittiyse null.
  DenetimDuragi? ilerle() {
    while (true) {
      final s = siradakiSozcuk(metin, _yer);
      if (s == null) {
        _yer = metin.length;
        return null;
      }
      if (kontrol case final kontrol?) {
        _yer = s.son;
        if (_motor.kontroldeVar(s.yazilis, kontrol)) return KontrolSozcugu(s.bas, s.son);
        continue;
      }
      if (s.paragrafBasi && paragrafBasi && !_noktalamaGecildi) {
        _motor.oncekiSozcuk('');
        _baglam = _motor.baglam;
      }
      final duz = metin.substring(s.bas, s.son);
      var yazilis = s.yazilis;
      if (s.noktalama != null && !_motor.romaRakami(duz)) {
        if (!_noktalamaGecildi) {
          _duran = s;
          final harf = metin[s.son + 1];
          return NoktalamaHatasi(s.bas, s.son + 2, '$duz${s.noktalama}$harf', '$duz${s.noktalama} $harf');
        }
        yazilis = duz;
      }
      _noktalamaGecildi = false;

      _motor.baglam = _baglam;
      if (_motor.denetle(yazilis)) {
        _baglam = _motor.baglam;
      } else if (_gecilenler.contains(yazilis)) {
        _gec(yazilis);
      } else {
        _duran = s;
        return HataliSozcuk(s.bas, s.son, yazilis, _motor.oneriler());
      }
      _yer = s.son;
    }
  }

  void _gec(String yazilis) {
    _motor.oncekiSozcuk(yazilis);
    _baglam = _motor.baglam;
  }

  /// Devam: sözcük olduğu gibi kalır. Noktalama durağında işarete bakılmadan
  /// sözcüğün kendisi denetlenir.
  void devam(DenetimDuragi durak) {
    switch (durak) {
      case NoktalamaHatasi():
        _noktalamaGecildi = true;
      case HataliSozcuk(:final yazilis):
        _gecilenler.add(yazilis);
        _gec(yazilis);
        _yer = _duran!.son;
      case KontrolSozcugu():
    }
  }

  /// Değiştir. Noktalamada işaretten sonra boşluk konur ve sözcük yeniden
  /// denetlenir; [yeni] yalnız yanlış sözcükte kullanılır.
  void degistir(DenetimDuragi durak, [String yeni = '']) {
    final s = _duran!;
    if (durak is NoktalamaHatasi) {
      metin = metin.replaceRange(s.son + 1, s.son + 1, ' ');
      return;
    }
    // Cümlenin noktası korunur; öneri kendi noktasını ya da "?" getirdiyse o.
    final noktali = s.yazilis.endsWith('.');
    final kendiIsareti = yeni.endsWith('.') || yeni.endsWith('?');
    final son = noktali && kendiIsareti ? s.son + 1 : s.son;
    metin = metin.replaceRange(s.bas, son, yeni);
    _yer = s.bas + yeni.length;
    _gec(noktali && !kendiIsareti ? '$yeni.' : yeni);
  }
}

enum YazarkenHata { buyukHarf, yanlis }

/// Yazarken denetim: [yer]de biten sözcük (boşluk, Enter ya da TAB'dan önceki).
YazarkenHata? yazarkenDenetle(DilMotoru motor, String metin, int yer, {required bool paragrafBasi}) {
  final denetim = MetinDenetimi(motor, metin.substring(0, yer), yer, paragrafBasi: paragrafBasi);
  return switch (denetim.ilerle()) {
    null || KontrolSozcugu() => null,
    NoktalamaHatasi() => YazarkenHata.buyukHarf,
    HataliSozcuk() => motor.yalnizBuyukHarf ? YazarkenHata.buyukHarf : YazarkenHata.yanlis,
  };
}
