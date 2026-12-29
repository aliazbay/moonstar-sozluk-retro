/// Hecelenen metnin satırlara dizilişi (Genel Tanımlar > Heceleme).
///
/// Yazı alanı satırları kendi böler, tire koyamaz. Bu yüzden ona metnin aynı
/// uzunlukta bir kopyası verilir: satır sonundaki boşluğun yerinde satır sonu
/// işareti, bölünen sözcükte tireden önceki harfin yerinde satırın kalanını
/// dolduran görünmez bir tire (U+00AD) durur; sözcük böylece tek sözcük kalır.
/// Harfle tireyi yazı alanının üstüne [kesikler] çizer. Belgenin metni değişmez.
library;

import 'package:flutter/widgets.dart';

import '../dil/dil_tablolari.dart';
import '../dil/heceleme.dart';

/// Yazı alanında yeri boş bırakılan harf: metindeki yeri ve tiresiyle yazısı.
typedef Kesik = ({int yer, String yazi, bool secili});

class HeceliDuzen {
  HeceliDuzen({required this.yazi, required this.genislik, required this.ikiYanaYasla, required this.secimStili});

  final TextStyle yazi;

  /// En uzun satırın genişliği.
  final double genislik;
  final bool ikiYanaYasla;
  final TextStyle secimStili;

  /// Son [diz]'in çizilecek harfleri, metindeki sırayla.
  final kesikler = <Kesik>[];

  bool ayni(TextStyle yazi, double genislik, bool ikiYanaYasla) =>
      this.yazi == yazi && this.genislik == genislik && this.ikiYanaYasla == ikiYanaYasla;

  final _enler = <String, double>{};
  late final double _nn = _olc('nn');

  double _olc(String s) => TextPainter.computeWidth(
    text: TextSpan(text: s, style: yazi),
    textDirection: TextDirection.ltr,
  );

  /// Boşluğun eni satır sonunda ölçülmediği için harf iki n arasında ölçülür.
  double _en(String harf) => _enler[harf] ??= _olc('n${harf}n') - _nn;

  /// Yalnız değişen paragraf yeniden bölünür.
  var _satirlar = <String, List<Satir>>{};

  List<Satir> _bol(String paragraf) => _satirlar[paragraf] ??= satirlaraBol(paragraf, genislik, _en);

  int satirSayisi(String metin) => metin.split('\n').fold(0, (t, p) => t + _bol(p).length);

  TextSpan diz(String metin, TextSelection secim, TextStyle? stil) {
    kesikler.clear();
    final parcalar = <InlineSpan>[];
    final kullanilan = <String, List<Satir>>{};
    var yer = 0;
    for (final paragraf in metin.split('\n')) {
      if (yer > 0) parcalar.add(const TextSpan(text: '\n'));
      final satirlar = kullanilan[paragraf] = _bol(paragraf);
      for (final s in satirlar) {
        _SatirDizici(this, paragraf, s, yer, secim, parcalar).diz();
      }
      yer += paragraf.length + 1;
    }
    _satirlar = kullanilan;
    return TextSpan(style: stil, children: parcalar);
  }
}

class _SatirDizici {
  _SatirDizici(this.duzen, this.paragraf, this.satir, this.yer, this.secim, this.parcalar);

  final HeceliDuzen duzen;
  final String paragraf;
  final Satir satir;

  /// Paragrafın metindeki yeri.
  final int yer;
  final TextSelection secim;
  final List<InlineSpan> parcalar;

  double _olc(int bas, int son) => paragraf.substring(bas, son).characters.fold(0, (t, h) => t + duzen._en(h));

  bool _secili(int i) => secim.isValid && yer + i >= secim.start && yer + i < secim.end;

  /// Paragrafın [bas]-[son] arasını, seçimin sınırlarından keserek ekler.
  void _ekle(int bas, int son, [TextStyle? stil]) {
    for (var i = bas; i < son;) {
      final secili = _secili(i);
      final sinir = secim.isValid ? (secili ? secim.end : secim.start) - yer : son;
      final j = sinir > i && sinir < son ? sinir : son;
      parcalar.add(TextSpan(text: paragraf.substring(i, j), style: secili ? duzen.secimStili.merge(stil) : stil));
      i = j;
    }
  }

  void diz() {
    final (:bas, :son, :tire) = satir;
    final sonSatir = son == paragraf.length;
    // Bölünmüş satır ya boşlukta ya bir harfin ardından biter.
    final boslukta = !sonSatir && satirBoslugu(paragraf[son - 1]);
    final kesik = sonSatir || boslukta ? '' : paragraf.substring(bas, son).characters.last;
    final kesme = son - (boslukta ? 1 : kesik.length);

    var yaziSonu = kesme;
    while (yaziSonu > bas && satirBoslugu(paragraf[yaziSonu - 1])) {
      yaziSonu--;
    }
    if (kesik.isNotEmpty) yaziSonu = kesme;

    var x = _olc(bas, yaziSonu);
    final cizilen = kesik + (tire ? '-' : '');
    final bosluk = duzen.genislik - x - cizilen.characters.fold(0, (t, h) => t + duzen._en(h));
    x += _yazi(bas, yaziSonu, sonSatir || !duzen.ikiYanaYasla ? 0 : bosluk);

    // Satır sonundaki boşluklar sığmıyorsa yer tutmaz.
    for (var i = yaziSonu; i < kesme; i++) {
      final en = duzen._en(paragraf[i]);
      final sigar = x + en <= duzen.genislik;
      _ekle(i, i + 1, sigar ? null : TextStyle(letterSpacing: -en));
      if (sigar) x += en;
    }

    if (boslukta) parcalar.add(const TextSpan(text: '\n'));
    if (kesik.isEmpty) return;
    duzen.kesikler.add((yer: yer + kesme, yazi: cizilen, secili: _secili(kesme)));
    // Görünmez tireden sonra ancak harf varsa satır bölünür.
    final harfArasi =
        kesik.length == 1 && kesme > bas && _harf(paragraf[kesme - 1]) && _harf(kesik) && _harf(paragraf[son]);
    parcalar.add(
      TextSpan(
        text: harfArasi ? '\u00AD' : '${'\u00AD' * (kesik.length - 1)}\n',
        // Saydam: motor da satır sonunda bir tire çiziyor.
        style: TextStyle(color: const Color(0x00000000), letterSpacing: harfArasi ? duzen.genislik - x : 0),
      ),
    );
  }

  static bool _harf(String c) => heceUnluleri.contains(c) || heceUnsuzleri.contains(c);

  /// Satırın yazısı; [bosluk] sözcük aralarına eşit dağıtılır. Orijinaldeki
  /// gibi satır başındaki boşluklar ve son sekmeden öncekiler açılmaz.
  double _yazi(int bas, int son, double bosluk) {
    var ilk = bas;
    while (ilk < son && satirBoslugu(paragraf[ilk])) {
      ilk++;
    }
    final acilan = paragraf.substring(ilk, son);
    final sekme = acilan.lastIndexOf('\t');
    if (sekme >= 0) ilk += sekme + 1;

    final sayi = ' '.allMatches(paragraf.substring(ilk, son)).length;
    if (bosluk <= 0 || sayi == 0) {
      _ekle(bas, son);
      return 0;
    }
    _ekle(bas, ilk);
    final pay = bosluk / sayi;
    if (!paragraf.substring(ilk, son).contains('  ')) {
      _ekle(ilk, son, TextStyle(wordSpacing: pay));
      return bosluk;
    }
    // wordSpacing yan yana boşlukların yalnız birini açıyor.
    for (final m in RegExp(' +|[^ ]+').allMatches(paragraf.substring(ilk, son))) {
      _ekle(ilk + m.start, ilk + m.end, m[0]!.startsWith(' ') ? TextStyle(letterSpacing: pay) : null);
    }
    return bosluk;
  }
}
