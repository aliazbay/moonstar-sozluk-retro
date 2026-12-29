/// Bir pencerenin üstünde açılan, kapanana kadar onu bekleten orijinal iletişim
/// penceresi. Çerçeve ve başlık ölçüleri referans/windows98 görüntüsünün
/// piksellerinden (orijinal programın çalıştığı Windows çizer, programın
/// kendisi değil).
library;

import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'win31.dart';

const double _k = 1.0 * goruntuKatsayisi;

/// İçeriğin sol üst köşesinin, pencerenin dış köşesine uzaklığı.
const iletisimIcKose = Offset(3, 22);

/// İçeriğin çevresindeki çerçeveyle birlikte pencere boyutu, orijinal piksel.
Size iletisimDisBoyutu(Size ic) => Size(ic.width + 6, ic.height + 25);

/// [konum]'da (dış köşe, orijinal piksel) açar, kapanana kadar bekletir.
/// [altBoyut] verilirse o boyuttaki (ortalanmış, gerekirse küçülmüş) pencerenin
/// içinde, verilmezse bütün pencerenin içinde.
Future<T?> win31IletisimAc<T>(
  BuildContext context, {
  required String baslik,
  required Size icBoyut,
  Size? altBoyut,
  required Offset konum,
  required WidgetBuilder icerik,
}) => Navigator.of(context).push(
  PageRouteBuilder<T>(
    opaque: false,
    transitionDuration: Duration.zero,
    reverseTransitionDuration: Duration.zero,
    pageBuilder: (context, _, _) {
      final kutu = Win31IletisimKutusu(
        baslik: baslik,
        icBoyut: icBoyut,
        konum: konum,
        onKapat: () => Navigator.of(context).pop(),
        odakAl: true,
        child: Builder(builder: icerik),
      );
      if (altBoyut == null) return kutu;
      return Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: SizedBox.fromSize(size: altBoyut * _k, child: kutu),
        ),
      );
    },
  ),
);

/// Bulunduğu alanda [konum]'da duran, başlığından tutulup taşınabilen iletişim
/// penceresi. Alandan taşmaz; sığmıyorsa küçülür. Alanın geri kalanına
/// dokunuşlar altındakine geçer.
class Win31IletisimKutusu extends StatefulWidget {
  const Win31IletisimKutusu({
    super.key,
    required this.baslik,
    required this.icBoyut,
    required this.konum,
    required this.onKapat,
    this.odakAl = false,
    required this.child,
  });

  final String baslik;
  final Size icBoyut;
  final Offset konum;
  final VoidCallback onKapat;

  /// İçerikte odaklanan bir şey yoksa odağı pencere alır; yoksa tuşlar gelmez.
  final bool odakAl;
  final Widget child;

  @override
  State<Win31IletisimKutusu> createState() => _Win31IletisimKutusuState();
}

class _Win31IletisimKutusuState extends State<Win31IletisimKutusu> {
  late Offset _yer = widget.konum * _k;
  final _odak = FocusNode(skipTraversal: true);

  @override
  void initState() {
    super.initState();
    if (!widget.odakAl) return;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      // İçerikteki autofocus kareden sonraki microtask'ta uygulanır.
      await null;
      if (mounted && _odak.enclosingScope?.focusedChild == null) _odak.requestFocus();
    });
  }

  @override
  void dispose() {
    _odak.dispose();
    super.dispose();
  }

  /// İçerik Enter ya da Esc'i kendi işlemezse pencere kapanır.
  KeyEventResult _tus(FocusNode _, KeyEvent olay) {
    if (olay is! KeyDownEvent ||
        olay.logicalKey != LogicalKeyboardKey.escape && olay.logicalKey != LogicalKeyboardKey.enter) {
      return KeyEventResult.ignored;
    }
    widget.onKapat();
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, alan) {
      final dis = iletisimDisBoyutu(widget.icBoyut) * _k;
      final oran = min(1.0, min(alan.maxWidth / dis.width, alan.maxHeight / dis.height));
      final boyut = dis * oran;
      Offset icinde(Offset yer) =>
          Offset(yer.dx.clamp(0, alan.maxWidth - boyut.width), yer.dy.clamp(0, alan.maxHeight - boyut.height));
      final yer = icinde(_yer);
      return Stack(
        children: [
          Positioned(
            left: yer.dx,
            top: yer.dy,
            width: boyut.width,
            height: boyut.height,
            child: FittedBox(
              child: SizedBox.fromSize(
                size: dis,
                // Flutter'ın metin kutusu bir Material içinde olmak zorunda.
                child: Material(
                  type: MaterialType.transparency,
                  textStyle: win31YaziStili,
                  child: Focus(
                    focusNode: _odak,
                    canRequestFocus: widget.odakAl,
                    onKeyEvent: _tus,
                    child: _cerceve((fark) => setState(() => _yer = icinde(yer + fark * oran))),
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    },
  );

  Widget _cerceve(ValueChanged<Offset> tasi) => CustomPaint(
    painter: const _CerceveCizici(),
    child: Stack(
      children: [
        Positioned(
          left: 3 * _k,
          top: 3 * _k,
          right: 3 * _k,
          height: 18 * _k,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onPanUpdate: (d) => tasi(d.delta),
            child: Padding(
              padding: const EdgeInsets.only(left: 2 * _k),
              child: Text(
                widget.baslik,
                maxLines: 1,
                softWrap: false,
                style: win31YaziStili.copyWith(color: renkSeciliYazi, fontSize: 11.5 * _k, height: 18 / 11.5),
              ),
            ),
          ),
        ),
        Positioned(
          right: 5 * _k,
          top: 5 * _k,
          width: 16 * _k,
          height: 14 * _k,
          child: GestureDetector(
            key: const Key('iletisimKapat'),
            onTap: widget.onKapat,
            child: const CustomPaint(painter: _CarpiCizici()),
          ),
        ),
        Positioned(
          left: iletisimIcKose.dx * _k,
          top: iletisimIcKose.dy * _k,
          right: 3 * _k,
          bottom: 3 * _k,
          child: widget.child,
        ),
      ],
    ),
  );
}

void _kutu(Canvas canvas, double x, double y, double en, double boy, Color renk) => canvas.drawRect(
  Rect.fromLTWH(x * _k, y * _k, en * _k, boy * _k),
  Paint()
    ..color = renk
    ..isAntiAlias = false,
);

/// Dıştan içe: siyah/gri gölge, beyaz ışık, gri gövde, lacivert başlık.
class _CerceveCizici extends CustomPainter {
  const _CerceveCizici();

  @override
  void paint(Canvas canvas, Size size) {
    final en = size.width / _k, boy = size.height / _k;
    _kutu(canvas, 0, 0, en, boy, renkKaraKenar);
    _kutu(canvas, 0, 0, en - 1, boy - 1, renkZemin);
    _kutu(canvas, 1, 1, en - 2, boy - 2, renkKoyuKenar);
    _kutu(canvas, 1, 1, en - 3, boy - 3, renkAcikKenar);
    _kutu(canvas, 2, 2, en - 4, boy - 4, renkZemin);
    _kutu(canvas, 3, 3, en - 6, 18, renkSecili);
  }

  @override
  bool shouldRepaint(_CerceveCizici eski) => false;
}

class _CarpiCizici extends CustomPainter {
  const _CarpiCizici();

  @override
  void paint(Canvas canvas, Size size) {
    _kutu(canvas, 0, 0, 16, 14, renkKaraKenar);
    _kutu(canvas, 0, 0, 15, 13, renkAcikKenar);
    _kutu(canvas, 1, 1, 14, 12, renkKoyuKenar);
    _kutu(canvas, 1, 1, 13, 11, renkZemin);
    for (var i = 0; i < 7; i++) {
      _kutu(canvas, 4.0 + i, 3.0 + i, 2, 1, renkKaraKenar);
      _kutu(canvas, 10.0 - i, 3.0 + i, 2, 1, renkKaraKenar);
    }
  }

  @override
  bool shouldRepaint(_CarpiCizici eski) => false;
}
