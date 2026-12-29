/// Karakter Listesi (DLG 2206).
library;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../arayuz/dlg.dart';
import '../../arayuz/win31.dart';
import '../../arayuz/win31_iletisim.dart';
import '../../dil/dil_tablolari.dart';

const karakterListesiBoyutu = Size(170 * dluPiksel, 178 * dluPiksel);

Future<void> karakterListesiAc(BuildContext context, {int ilkKod = 32, ValueChanged<int>? degisti}) =>
    win31IletisimAc<void>(
      context,
      baslik: 'Karakter Listesi',
      icBoyut: karakterListesiBoyutu,
      konum: const Offset(103, 48),
      icerik: (context) => KarakterListesi(ilkKod: ilkKod, degisti: degisti, kapat: () => Navigator.of(context).pop()),
    );

const double _hucre = 20;

/// Metne karakter eklemez; klavye düzenlenirken tuşun karakterini seçtirir.
/// Orijinalde İptal yok: nasıl kapatılırsa kapatılsın son seçilen geçerlidir.
class KarakterListesi extends StatefulWidget {
  const KarakterListesi({super.key, this.ilkKod = 32, this.degisti, required this.kapat});

  final int ilkKod;
  final ValueChanged<int>? degisti;
  final VoidCallback kapat;

  @override
  State<KarakterListesi> createState() => _KarakterListesiState();
}

class _KarakterListesiState extends State<KarakterListesi> {
  late int _secili = widget.ilkKod - 32;
  Duration? _sonBasis;

  void _sec(int i) {
    if (i < 0 || i >= karakterListesi.length || i == _secili) return;
    setState(() => _secili = i);
    widget.degisti?.call(i + 32);
  }

  /// Seçili karaktere çift tıklamak kapatır.
  void _basildi(PointerDownEvent olay) {
    if (olay.buttons != kPrimaryButton) return;
    const h = _hucre * goruntuKatsayisi;
    final sutun = olay.localPosition.dx ~/ h, i = 16 * (olay.localPosition.dy ~/ h) + sutun;
    if (sutun > 15) return;
    final sonBasis = _sonBasis;
    _sonBasis = olay.timeStamp;
    if (i != _secili) return _sec(i);
    if (sonBasis != null && olay.timeStamp - sonBasis < kDoubleTapTimeout) widget.kapat();
  }

  @override
  Widget build(BuildContext context) {
    const k = goruntuKatsayisi;
    final kod = _secili + 32;
    return Focus(
      autofocus: true,
      onKeyEvent: (_, olay) {
        if (olay is KeyUpEvent) return KeyEventResult.ignored;
        final adim = switch (olay.logicalKey) {
          LogicalKeyboardKey.arrowRight => 1,
          LogicalKeyboardKey.arrowLeft => -1,
          LogicalKeyboardKey.arrowDown => 16,
          LogicalKeyboardKey.arrowUp => -16,
          _ => 0,
        };
        if (adim == 0) return KeyEventResult.ignored;
        _sec(_secili + adim);
        return KeyEventResult.handled;
      },
      child: Stack(
        children: [
          dlgCerceve('', 2, -7, 166, 154),
          Positioned(
            left: 10.0 * k,
            top: 10.0 * k,
            width: (16 * _hucre + 1) * k,
            height: (14 * _hucre + 1) * k,
            child: Listener(
              key: const Key('karakterler'),
              behavior: HitTestBehavior.opaque,
              onPointerDown: _basildi,
              child: CustomPaint(painter: _KarakterCizici(_secili)),
            ),
          ),
          dlgDugme(501, 120, 152, onBasildi: widget.kapat),
          dlgYazi('ASCII', 20, 154, 50, 8),
          dlgYazi('HEX', 20, 164, 50, 8),
          dlgYazi('=', 40, 154, 50, 8),
          dlgYazi('=', 40, 164, 50, 8),
          dlgYazi('$kod', 44, 154, 16, 8, key: const Key('ascii'), hiza: TextAlign.right),
          dlgYazi(kod.toRadixString(16).toUpperCase(), 44, 164, 16, 8, key: const Key('hex'), hiza: TextAlign.right),
        ],
      ),
    );
  }
}

class _KarakterCizici extends CustomPainter {
  const _KarakterCizici(this.secili);

  final int secili;

  @override
  void paint(Canvas canvas, Size size) {
    const k = 1.0 * goruntuKatsayisi, h = _hucre * k;
    void kutu(double x, double y, double en, double boy, Color renk) => canvas.drawRect(
      Rect.fromLTWH(x, y, en, boy),
      Paint()
        ..color = renk
        ..isAntiAlias = false,
    );
    for (var i = 0; i <= 16; i++) {
      kutu(i * h, 0, k, size.height, renkKaraKenar);
    }
    for (var i = 0; i <= 14; i++) {
      kutu(0, i * h, size.width, k, renkKaraKenar);
    }
    kutu(secili % 16 * h + k, secili ~/ 16 * h + k, h - k, h - k, renkKoyuKenar);
    for (var i = 0; i < karakterListesi.length; i++) {
      if (karakterListesi[i] == ' ') continue;
      final harf = TextPainter(
        text: TextSpan(
          text: karakterListesi[i],
          style: win31YaziStili.copyWith(color: i == secili ? renkAcikKenar : renkYazi),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      harf.paint(canvas, Offset(i % 16 * h + (h + k - harf.width) / 2, i ~/ 16 * h + (h + k - harf.height) / 2));
      harf.dispose();
    }
  }

  @override
  bool shouldRepaint(_KarakterCizici eski) => eski.secili != secili;
}
