/// Adam Asma'nın kuralları. MTU.EXE'deki oyun penceresinin kodundan okundu ve
/// orijinal oynanarak doğrulandı (referans/DENEME.md).
library;

/// Pencerenin sol sütunundaki harfler (DLG 2203, 800-828), "?" hariç.
const oyunHarfleri = 'ABCÇDEFGĞHIİJKLMNOÖPRSŞTUÜVYZ';

/// Bir harf açma hakkı veren düğme (829).
const soruIsareti = '?';

/// Sesler; [no] orijinal dosya numarası (MT1.WAV ... MT4.WAV). Kazanınca ayrı
/// ses yok, son doğru harfin sesi duyulur.
enum OyunSesi {
  basla(1),
  dogru(2),
  kaybetti(3),
  yanlis(4);

  const OyunSesi(this.no);

  final int no;
}

class AdamAsmaOyunu {
  static const baslangicPuani = 10000;

  /// Bu kadar yanlışta adam asılır.
  static const sonCizim = 9;

  int _puan = baslangicPuani;
  int _cizim = 0;
  bool _suruyor = false;
  String _sozcuk = '';
  Set<int> _acik = {};
  Set<String> _denenen = {};

  int get puan => _puan;

  /// Darağacı resminin sırası: 0 boş, 9 tamamlanmış adam (7600-7609).
  int get cizim => _cizim;

  bool get suruyor => _suruyor;

  bool harfEtkin(String harf) => _suruyor && !_denenen.contains(harf);

  /// Sözcük kutusundaki yazı: "T E K _ N".
  String get gorunenSozcuk => [for (var i = 0; i < _sozcuk.length; i++) _acik.contains(i) ? _sozcuk[i] : '_'].join(' ');

  OyunSesi basla(String sozcuk) {
    assert(sozcuk.isNotEmpty);
    _sozcuk = sozcuk;
    _puan = baslangicPuani;
    _cizim = 0;
    _acik = {};
    _denenen = {};
    _suruyor = true;
    return OyunSesi.basla;
  }

  OyunSesi harfSec(String secilen) {
    assert(harfEtkin(secilen));
    _denenen.add(secilen);

    var harf = secilen;
    if (secilen == soruIsareti) {
      // En soldaki kapalı harfi açar, puanı yarıya indirir, çizim eklemez.
      harf = _sozcuk[[for (var i = 0; i < _sozcuk.length; i++) i].firstWhere((i) => !_acik.contains(i))];
      _denenen.add(harf);
      _puan ~/= 2;
    }

    final yerler = [
      for (var i = 0; i < _sozcuk.length; i++)
        if (_sozcuk[i] == harf) i,
    ];
    if (yerler.isNotEmpty) {
      _acik.addAll(yerler);
      if (_acik.length == _sozcuk.length) {
        _cizim = 0;
        _suruyor = false;
      }
      return OyunSesi.dogru;
    }

    _cizim++;
    if (_cizim < sonCizim) {
      _puan ~/= 2;
      return OyunSesi.yanlis;
    }
    _puan = 0;
    _acik = {for (var i = 0; i < _sozcuk.length; i++) i};
    _suruyor = false;
    return OyunSesi.kaybetti;
  }
}
