/// Klavye Seçimi (DLG 2204) ve Edit düğmesinin açtığı tuş gösterme penceresi
/// (DLG 2205). Ana pencereden ayrı pencerelerde, editörden editörün içinde
/// açılırlar.
library;

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../arayuz/dlg.dart';
import '../arayuz/onay_kutusu.dart';
import '../arayuz/win31.dart';
import '../arayuz/win31_iletisim.dart';
import '../arayuz/win31_liste.dart';
import '../denetim/pencereler/karakter_listesi.dart';
import '../dil/dil_tablolari.dart';
import 'klavye.dart';

const klavyeSecimiBoyutu = Size(132 * dluPiksel, 130 * dluPiksel);
const klavyeTuslariBoyutu = Size(300 * dluPiksel, 125 * dluPiksel);

/// Editörün "Klavye Seçimi" menüsü.
Future<void> klavyeSecimiAc(BuildContext context) => win31IletisimAc<void>(
  context,
  baslik: 'Klavye Seçimi',
  icBoyut: klavyeSecimiBoyutu,
  konum: const Offset(180, 90),
  icerik: (context) => KlavyeSecimi(
    kapat: () => Navigator.of(context).pop(),
    tuslariAc: (baslik) => win31IletisimAc<void>(
      context,
      baslik: baslik,
      icBoyut: klavyeTuslariBoyutu,
      konum: const Offset(17, 104),
      icerik: (context) => KlavyeTuslari(
        kapat: () => Navigator.of(context).pop(),
        karakterSor: (kod) async {
          var secilen = kod;
          await karakterListesiAc(context, ilkKod: kod, degisti: (k) => secilen = k);
          return secilen;
        },
      ),
    ),
  ),
);

class KlavyeSecimi extends StatefulWidget {
  const KlavyeSecimi({super.key, required this.kapat, required this.tuslariAc});

  final VoidCallback kapat;

  /// Başlığı düzenin adı olan tuş gösterme penceresini açar, kapanınca biter.
  final Future<void> Function(String baslik) tuslariAc;

  @override
  State<KlavyeSecimi> createState() => _KlavyeSecimiState();
}

class _KlavyeSecimiState extends State<KlavyeSecimi> {
  final _klavye = Klavye.ortak;
  late final _secili = [_klavye.birinci, _klavye.ikinci];
  final _odaklar = [FocusNode(), FocusNode()];
  final _kaydirmalar = [ScrollController(), ScrollController()];

  @override
  void initState() {
    super.initState();
    _klavye.addListener(_yenile);
  }

  /// Kayıtlı seçim pencere açıldıktan sonra okunabilir.
  void _yenile() => setState(() {
    _secili[0] = _klavye.birinci;
    _secili[1] = _klavye.ikinci;
  });

  @override
  void dispose() {
    _klavye.removeListener(_yenile);
    for (final o in _odaklar) {
      o.dispose();
    }
    for (final k in _kaydirmalar) {
      k.dispose();
    }
    super.dispose();
  }

  void _sakla() => _klavye.sec(_secili[0], _secili[1]);

  void _tamam() {
    _sakla();
    widget.kapat();
  }

  /// Orijinaldeki gibi seçimi de saklar; sonradan İptal'e basmak geri almaz.
  void _edit() {
    _sakla();
    widget.tuslariAc(_klavye.duzenler[_secili[0]].ad);
  }

  void _sec(int liste, int i) {
    if (i >= 0 && i < _klavye.duzenler.length) setState(() => _secili[liste] = i);
  }

  Widget _liste(int no, num y) => dlgKonum(
    10,
    y,
    70,
    30,
    Focus(
      focusNode: _odaklar[no],
      onKeyEvent: (_, olay) {
        final yon = switch (olay.logicalKey) {
          LogicalKeyboardKey.arrowDown => 1,
          LogicalKeyboardKey.arrowUp => -1,
          _ => 0,
        };
        if (olay is KeyUpEvent || yon == 0) return KeyEventResult.ignored;
        _sec(no, _secili[no] + yon);
        return KeyEventResult.handled;
      },
      child: Win31Liste(
        key: Key('klavye${no + 1}'),
        genislik: dlu(70),
        yukseklik: dlu(30),
        ogeSayisi: _klavye.duzenler.length,
        ogeOlustur: (i) => _klavye.duzenler[i].ad,
        seciliIndeks: _secili[no],
        onSecildi: (i) {
          _odaklar[no].requestFocus();
          _sec(no, i);
        },
        kaydirmaKontrolcusu: _kaydirmalar[no],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => EnterIsler(
    onEnter: _tamam,
    child: Stack(
      children: [
        dlgCerceve('1.Klavye', 6, 4, 78, 41),
        _liste(0, 17),
        dlgCerceve('2.Klavye', 6, 47, 78, 41),
        _liste(1, 60),
        dlgCerceve('Dikkat', 6, 90, 120, 34),
        dlgYazi('Klavyeler arasında geçiş', 25, 102, 90, 10),
        dlgYazi('CTRL+F1 tuşu ile yapılır', 25, 112, 90, 10),
        dlgDugme(506, 94, 12, ilkOdak: true, onBasildi: _edit),
        dlgDugme(501, 94, 42, onBasildi: _tamam),
        dlgDugme(2, 94, 72, onBasildi: widget.kapat),
      ],
    ),
  );
}

/// Düğme sıraları: soldaki tuşun x ve y'si (DLU), tuş sayısı.
const _siralar = [(10, 10, 13), (40, 30, 12), (50, 50, 12), (40, 70, 11)];

/// 1. klavyenin tuşları. Tuşa basınca karakteri Karakter Listesi'nden değişir.
class KlavyeTuslari extends StatefulWidget {
  const KlavyeTuslari({super.key, required this.kapat, required this.karakterSor});

  final VoidCallback kapat;

  /// Karakter Listesi'ni [kod] seçili açar, seçileni verir.
  final Future<int> Function(int kod) karakterSor;

  @override
  State<KlavyeTuslari> createState() => _KlavyeTuslariState();
}

class _KlavyeTuslariState extends State<KlavyeTuslari> {
  final _klavye = Klavye.ortak;

  /// Karakteri seçilmekte olan tuş basılı durur.
  int? _basili;

  Future<void> _bas(int tus) async {
    if (_basili != null) return;
    final duzen = _klavye.duzenler[_klavye.birinci], durum = _klavye.gosterilen;
    setState(() => _basili = tus);
    final eski = karakterListesi.indexOf(duzen.karakter(tus, durum)) + 32;
    final yeni = await widget.karakterSor(eski);
    if (yeni != eski) _klavye.ata(duzen, tus, durum, karakterListesi[yeni - 32]);
    if (mounted) setState(() => _basili = null);
  }

  List<Widget> _tuslar(KlavyeDuzeni duzen) {
    var no = 0;
    return [
      for (final (x, y, sayi) in _siralar)
        for (var i = 0; i < sayi; i++) _tus(no++, x + 20 * i, y, duzen),
    ];
  }

  Widget _tus(int no, int x, int y, KlavyeDuzeni duzen) => dlgKonum(
    x,
    y,
    20,
    20,
    Listener(
      key: Key('tus$no'),
      behavior: HitTestBehavior.opaque,
      onPointerDown: (_) => _bas(no),
      child: CustomPaint(painter: _TusCizici(duzen.karakter(no, _klavye.gosterilen), basili: _basili == no)),
    ),
  );

  Widget _onay(String yazi, num x, num en, bool secili, TusDurumu Function(bool) degisen) => dlgKonum(
    x,
    100,
    en,
    12,
    OnayKutusu(key: Key(yazi), yazi: yazi, secili: secili, onDegisti: (s) => _klavye.goster(degisen(s))),
  );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _klavye,
    builder: (context, _) {
      final d = _klavye.gosterilen;
      return EnterIsler(
        onEnter: widget.kapat,
        child: Stack(
          children: [
            ..._tuslar(_klavye.duzenler[_klavye.birinci]),
            dlgDugme(501, 212, 97, ilkOdak: true, onBasildi: widget.kapat),
            _onay('CapsLock', 40, 48, d.capsLock, (s) => (shift: d.shift, capsLock: s, alt: d.alt)),
            _onay('Shift', 89, 32, d.shift, (s) => (shift: s, capsLock: d.capsLock, alt: d.alt)),
            _onay('Alt', 122, 43, d.alt, (s) => (shift: d.shift, capsLock: d.capsLock, alt: s)),
          ],
        ),
      );
    },
  );
}

/// KbdButton (2. kesim 0x1c6d): 40x40 piksel, 5 piksellik pahlı kenar. Gölgenin
/// rengi 505050; program 256 renkte çalıştığı için siyah-gri desen görünür
/// (referans/windows98/klavye-q-hepsi.png). Sağ ve alt çizgisi kutudan taşar.
class _TusCizici extends CustomPainter {
  const _TusCizici(this.karakter, {required this.basili});

  final String karakter;
  final bool basili;

  static const _boy = 40, _pah = 5;

  static bool _siyah(int x, int y) => y.isEven ? x.isEven : x % 4 == (y % 4 == 3 ? 3 : 1);

  /// Yalnız pahlı kenar; orta sonra boyanır.
  static Path _kenar(bool Function(int x, int y) uygun) {
    final yol = Path();
    const k = 1.0 * goruntuKatsayisi;
    for (var y = 0; y < _boy; y++) {
      for (var x = 0; x < _boy; x++) {
        if (x >= _pah && x < _boy - _pah && y >= _pah && y < _boy - _pah) continue;
        if (uygun(x, y)) yol.addRect(Rect.fromLTWH(x * k, y * k, k, k));
      }
    }
    return yol;
  }

  static final _isikli = _kenar((x, y) => x + y < _boy);
  static final _golgeli = _kenar((x, y) => x + y > _boy);
  static final _isikliDesen = _kenar((x, y) => x + y < _boy && _siyah(x, y));
  static final _golgeliDesen = _kenar((x, y) => x + y > _boy && _siyah(x, y));
  static final _cizgi = _kenar((x, y) => x == 0 || y == 0 || x + y == _boy);

  @override
  void paint(Canvas canvas, Size size) {
    const k = 1.0 * goruntuKatsayisi;
    Paint boya(Color renk) => Paint()
      ..color = renk
      ..isAntiAlias = false;
    canvas
      ..drawPath(basili ? _golgeli : _isikli, boya(renkZemin))
      ..drawPath(basili ? _isikli : _golgeli, boya(renkKoyuKenar))
      ..drawPath(basili ? _isikliDesen : _golgeliDesen, boya(renkKaraKenar))
      ..drawPath(_cizgi, boya(renkAcikKenar))
      ..drawRect(const Rect.fromLTWH(5 * k, 5 * k, 30 * k, 30 * k), boya(renkAcikKenar))
      ..drawRect(const Rect.fromLTWH(6 * k, 6 * k, 28 * k, 28 * k), boya(renkKoyuKenar));
    final yazi = TextPainter(
      text: TextSpan(
        text: karakter,
        style: win31YaziStili.copyWith(color: renkSeciliYazi),
      ),
      strutStyle: win31Satir,
      textDirection: TextDirection.ltr,
    )..layout();
    yazi.paint(canvas, Offset(20 * k - yazi.width / 2, 13 * k));
    yazi.dispose();
  }

  @override
  bool shouldRepaint(_TusCizici eski) => eski.karakter != karakter || eski.basili != basili;
}
