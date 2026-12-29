/// Denetim Opsiyonlar (DLG 2216), Genel Tanımlar (DLG 2219) ve Font (DLG 2).
library;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../arayuz/dlg.dart';
import '../../arayuz/onay_kutusu.dart';
import '../../arayuz/radyo_dugmesi.dart';
import '../../arayuz/win31.dart';
import '../../arayuz/win31_acilir_liste.dart';
import '../../arayuz/win31_iletisim.dart';
import '../../arayuz/win31_liste.dart';
import '../../arayuz/yazili_dugme.dart';
import '../denetim_ayarlari.dart';
import '../dosya_islemleri.dart';

Future<bool> denetimOpsiyonlarAc(BuildContext context, DenetimAyarlari ayarlar) async =>
    await win31IletisimAc<bool>(
      context,
      baslik: 'Denetim Opsiyonlar',
      icBoyut: const Size(143 * dluPiksel, 172 * dluPiksel),
      konum: const Offset(24, 60),
      icerik: (_) => _DenetimOpsiyonlar(ayarlar),
    ) ??
    false;

class _DenetimOpsiyonlar extends StatefulWidget {
  const _DenetimOpsiyonlar(this.ayarlar);

  final DenetimAyarlari ayarlar;

  @override
  State<_DenetimOpsiyonlar> createState() => _DenetimOpsiyonlarState();
}

class _DenetimOpsiyonlarState extends State<_DenetimOpsiyonlar> {
  late bool _paragrafBasi = widget.ayarlar.paragrafBasi;
  late bool _bilesikIsim = widget.ayarlar.bilesikIsim;
  late bool _ozelIsim = widget.ayarlar.ozelIsimYumusama;
  late bool _cinsIsim = widget.ayarlar.cinsIsimKesme;
  late bool _oneri = widget.ayarlar.oneriGetirme;
  late bool _yazarken = widget.ayarlar.yazarkenDenetim;
  late int _sapka = widget.ayarlar.sapka;
  late int _enAzHarf = widget.ayarlar.enAzHarf;
  final _sapkaOdaklari = [for (var i = 0; i < 3; i++) FocusNode()];

  @override
  void dispose() {
    for (final odak in _sapkaOdaklari) {
      odak.dispose();
    }
    super.dispose();
  }

  void _tamam() {
    widget.ayarlar
      ..paragrafBasi = _paragrafBasi
      ..bilesikIsim = _bilesikIsim
      ..ozelIsimYumusama = _ozelIsim
      ..cinsIsimKesme = _cinsIsim
      ..oneriGetirme = _oneri
      ..yazarkenDenetim = _yazarken
      ..sapka = _sapka
      ..enAzHarf = _enAzHarf;
    Navigator.of(context).pop(true);
  }

  void _sapkaSec(int i) {
    setState(() => _sapka = i);
    _sapkaOdaklari[i].requestFocus();
  }

  Widget _onay(String yazi, int y, bool secili, ValueChanged<bool> degisti, {int en = 115, bool ilkOdak = false}) =>
      dlgKonum(
        16,
        y,
        en,
        12,
        OnayKutusu(
          key: Key(yazi),
          yazi: yazi,
          secili: secili,
          ilkOdak: ilkOdak,
          onDegisti: (d) => setState(() => degisti(d)),
        ),
      );

  @override
  Widget build(BuildContext context) => EnterIsler(
    onEnter: _tamam,
    child: Stack(
      children: [
        dlgCerceve('', 6, -3, 131, 102),
        _onay('Paragraf başı kontrol', 10, _paragrafBasi, (d) => _paragrafBasi = d, en: 97, ilkOdak: true),
        _onay('Bileşik isim denetimi', 25, _bilesikIsim, (d) => _bilesikIsim = d, en: 97),
        _onay('Özel isim yumuşama denetimi', 40, _ozelIsim, (d) => _ozelIsim = d),
        _onay('Cins isim apostrof denetimi', 55, _cinsIsim, (d) => _cinsIsim = d),
        _onay('Öneri getirme', 70, _oneri, (d) => _oneri = d),
        _onay('Yazarken denetim', 85, _yazarken, (d) => _yazarken = d),
        dlgCerceve('Şapka denetimi', 6, 104, 58, 62),
        for (final (i, yazi) in const ['Yok', 'Var', 'Tam'].indexed)
          dlgKonum(
            16,
            120 + 14 * i,
            // Kaynakta 28; kalın Arial biraz daha geniş.
            40,
            12,
            RadyoDugmesi(
              key: Key(yazi),
              yazi: yazi,
              secili: _sapka == i,
              odak: _sapkaOdaklari[i],
              onSecildi: () => _sapkaSec(i),
              onOkTusu: (yon) => _sapkaSec((i + yon) % 3),
            ),
          ),
        dlgCerceve('En az harf', 82, 104, 44, 27),
        dlgKonum(
          86,
          116,
          36,
          12,
          Win31AcilirListe(
            key: const Key('enAzHarf'),
            genislik: dlu(36),
            acikYukseklik: dlu(50),
            ogeler: const ['1', '2', '3', '4'],
            secili: _enAzHarf - 1,
            onSecildi: (i) => setState(() => _enAzHarf = i + 1),
          ),
        ),
        dlgDugme(501, 68, 146, onBasildi: _tamam),
        dlgDugme(2, 105, 146, onBasildi: () => Navigator.of(context).pop(false)),
      ],
    ),
  );
}

Future<bool> genelTanimlarAc(BuildContext context, DenetimAyarlari ayarlar) async =>
    await win31IletisimAc<bool>(
      context,
      baslik: 'Genel Tanımlar',
      icBoyut: const Size(124 * dluPiksel, 94 * dluPiksel),
      konum: const Offset(118, 60),
      icerik: (_) => _GenelTanimlar(ayarlar),
    ) ??
    false;

typedef _Font = ({String ad, bool kalin, bool italik, int punto});

class _GenelTanimlar extends StatefulWidget {
  const _GenelTanimlar(this.ayarlar);

  final DenetimAyarlari ayarlar;

  @override
  State<_GenelTanimlar> createState() => _GenelTanimlarState();
}

class _GenelTanimlarState extends State<_GenelTanimlar> {
  late bool _paragraf = widget.ayarlar.paragrafIsareti;
  late bool _hecele = widget.ayarlar.heceleme;
  late bool _sagdan = widget.ayarlar.sagdanDuzenleme;
  late _Font _font = (
    ad: widget.ayarlar.font,
    kalin: widget.ayarlar.kalin,
    italik: widget.ayarlar.italik,
    punto: widget.ayarlar.punto,
  );

  void _tamam() {
    widget.ayarlar
      ..paragrafIsareti = _paragraf
      ..heceleme = _hecele
      ..sagdanDuzenleme = _sagdan
      ..font = _font.ad
      ..kalin = _font.kalin
      ..italik = _font.italik
      ..punto = _font.punto;
    Navigator.of(context).pop(true);
  }

  Future<void> _fontSec() async {
    final adlar = await fontAdlari();
    if (!mounted) return;
    final secilen = await win31IletisimAc<_Font>(
      context,
      baslik: 'F o n t',
      icBoyut: const Size(218 * dluPiksel, 128 * dluPiksel),
      konum: const Offset(60, 80),
      icerik: (_) => _FontPenceresi(adlar: adlar, font: _font),
    );
    if (secilen != null) _font = secilen;
  }

  @override
  Widget build(BuildContext context) => EnterIsler(
    onEnter: _tamam,
    child: Stack(
      children: [
        dlgCerceve('', 8, -2, 108, 60),
        dlgKonum(
          21,
          13,
          90,
          12,
          OnayKutusu(
            yazi: 'Paragraf işareti',
            secili: _paragraf,
            ilkOdak: true,
            onDegisti: (d) => setState(() => _paragraf = d),
          ),
        ),
        dlgKonum(
          21,
          28,
          90,
          12,
          OnayKutusu(yazi: 'Heceleme', secili: _hecele, onDegisti: (d) => setState(() => _hecele = d)),
        ),
        dlgKonum(
          21,
          43,
          90,
          12,
          OnayKutusu(yazi: 'Sağdan düzenleme', secili: _sagdan, onDegisti: (d) => setState(() => _sagdan = d)),
        ),
        dlgDugme(514, 8, 67, onBasildi: _fontSec),
        dlgDugme(501, 46, 67, onBasildi: _tamam),
        dlgDugme(2, 84, 67, onBasildi: () => Navigator.of(context).pop(false)),
      ],
    ),
  );
}

/// Yazı tipinin ekrandaki hâli; [punto] 96 dpi'de piksele çevrilir.
TextStyle fontStili({required String ad, required bool kalin, required bool italik, required int punto}) => TextStyle(
  color: renkYazi,
  fontFamily: ad,
  fontFamilyFallback: const ['Times New Roman', 'Times'],
  fontSize: (punto * 96 / 72).round() * 1.0 * goruntuKatsayisi,
  fontWeight: kalin ? FontWeight.bold : FontWeight.normal,
  fontStyle: italik ? FontStyle.italic : FontStyle.normal,
  letterSpacing: 0,
  // Windows 3.x harfleri yan yana dizer, birbirine yaklaştırmaz.
  fontFeatures: const [FontFeature.disable('kern'), FontFeature.disable('liga')],
);

const _bicimler = [
  ('Normal', false, false),
  ('İtalik', false, true),
  ('Kalın', true, false),
  ('Kalın İtalik', true, true),
];
const _puntolar = [8, 9, 10, 11, 12, 14, 16, 18, 20, 22, 24, 26, 28, 36, 48, 72];

/// DLG 2: Windows'un kendi font penceresinin çevirisi.
class _FontPenceresi extends StatefulWidget {
  const _FontPenceresi({required this.adlar, required this.font});

  final List<String> adlar;
  final _Font font;

  @override
  State<_FontPenceresi> createState() => _FontPenceresiState();
}

class _FontPenceresiState extends State<_FontPenceresi> {
  late final _adlar = [if (!widget.adlar.contains(widget.font.ad)) widget.font.ad, ...widget.adlar];
  late int _ad = _adlar.indexOf(widget.font.ad);
  late int _bicim = _bicimler.indexWhere((b) => b.$2 == widget.font.kalin && b.$3 == widget.font.italik);
  late int _punto = _puntolar.indexOf(widget.font.punto).clamp(0, _puntolar.length - 1);
  final _kaydirmalar = [for (var i = 0; i < 3; i++) ScrollController()];

  /// Ok tuşlarının gezdirdiği liste: son tıklanan.
  int _liste = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      listedeGoster(_kaydirmalar[0], _ad);
      listedeGoster(_kaydirmalar[2], _punto);
    });
  }

  @override
  void dispose() {
    for (final k in _kaydirmalar) {
      k.dispose();
    }
    super.dispose();
  }

  _Font get _secilen =>
      (ad: _adlar[_ad], kalin: _bicimler[_bicim].$2, italik: _bicimler[_bicim].$3, punto: _puntolar[_punto]);

  void _tamam() => Navigator.of(context).pop(_secilen);

  void _gez(int adim) {
    int yeni(int secili, int sayi) => (secili + adim).clamp(0, sayi - 1);
    setState(() {
      switch (_liste) {
        case 0:
          listedeGoster(_kaydirmalar[0], _ad = yeni(_ad, _adlar.length));
        case 1:
          _bicim = yeni(_bicim, _bicimler.length);
        case 2:
          listedeGoster(_kaydirmalar[2], _punto = yeni(_punto, _puntolar.length));
      }
    });
  }

  /// Üstte seçilen, altında hep açık liste.
  List<Widget> _secim(int no, String etiket, num x, num en, List<String> ogeler, int secili, ValueChanged<int> sec) => [
    dlgYazi(etiket, x, 3, en, 9),
    dlgKonum(
      x,
      13,
      en,
      12,
      Container(
        decoration: BoxDecoration(color: renkListeZemin, border: Border.fromBorderSide(win31Cizgi(renkKaraKenar))),
        padding: const EdgeInsets.all(3.0 * goruntuKatsayisi),
        child: Text(ogeler[secili], style: win31YaziStili, strutStyle: win31Satir, maxLines: 1, softWrap: false),
      ),
    ),
    dlgKonum(
      x,
      25,
      en,
      42,
      Win31Liste(
        key: Key('font$no'),
        genislik: dlu(en),
        yukseklik: dlu(42),
        ogeSayisi: ogeler.length,
        ogeOlustur: (i) => ogeler[i],
        seciliIndeks: secili,
        onSecildi: (i) => setState(() {
          _liste = no;
          sec(i);
        }),
        kaydirmaKontrolcusu: _kaydirmalar[no],
      ),
    ),
  ];

  @override
  Widget build(BuildContext context) => EnterIsler(
    onEnter: _tamam,
    child: CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowDown): () => _gez(1),
        const SingleActivator(LogicalKeyboardKey.arrowUp): () => _gez(-1),
      },
      child: Focus(
        autofocus: true,
        child: Stack(
          children: [
            ..._secim(0, 'Font ismi:', 6, 94, _adlar, _ad, (i) => _ad = i),
            ..._secim(1, 'Font Biçimi:', 108, 64, [for (final b in _bicimler) b.$1], _bicim, (i) => _bicim = i),
            ..._secim(2, 'Punto:', 179, 32, [for (final p in _puntolar) '$p'], _punto, (i) => _punto = i),
            dlgKonum(179, 76, 32, 20, YaziliDugme(yazi: 'Tamam', stil: win31YaziStili, onBasildi: _tamam)),
            dlgKonum(
              179,
              102,
              32,
              20,
              YaziliDugme(yazi: 'İptal', stil: win31YaziStili, onBasildi: () => Navigator.of(context).pop()),
            ),
            dlgCerceve('Örnek', 6, 72, 160, 49),
            dlgKonum(
              12,
              84,
              149,
              34,
              ClipRect(
                child: Center(
                  child: Text(
                    'MoonStar',
                    softWrap: false,
                    style: fontStili(
                      ad: _secilen.ad,
                      kalin: _secilen.kalin,
                      italik: _secilen.italik,
                      punto: _secilen.punto,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
