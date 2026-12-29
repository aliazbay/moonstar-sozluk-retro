/// Windows 3.x dikey kaydırma çubuğu: üstte ve altta ok düğmeleri, arada sabit
/// boyutlu kare tutamak. Çubuğu orijinalde program değil Windows çiziyor;
/// referans görüntülerdeki hâli Windows XP'ye ait.
library;

import 'dart:math';

import 'package:flutter/widgets.dart';

import 'win31.dart';

/// Windows 3.x'in standart kaydırma çubuğu genişliği, orijinal piksel.
const double kaydirmaCubuguGenisligi = 17.0 * goruntuKatsayisi;

class Win31KaydirmaCubugu extends StatelessWidget {
  const Win31KaydirmaCubugu({
    super.key,
    required this.kontrolcu,
    required this.icerikYuksekligi,
    required this.gorunurYukseklik,
    required this.satirYuksekligi,
  });

  final ScrollController kontrolcu;
  final double icerikYuksekligi;
  final double gorunurYukseklik;
  final double satirYuksekligi;

  /// Kaydıracak bir şey yokken sıfır; tutamak üstte durur.
  double get _enBuyukKayma => max(0, icerikYuksekligi - gorunurYukseklik);
  double get _yol => gorunurYukseklik - 3 * kaydirmaCubuguGenisligi;

  void _git(double konum) {
    if (kontrolcu.hasClients) kontrolcu.jumpTo(konum.clamp(0.0, _enBuyukKayma));
  }

  void _kaydir(double fark) {
    if (kontrolcu.hasClients) _git(kontrolcu.offset + fark);
  }

  @override
  Widget build(BuildContext context) {
    const kare = kaydirmaCubuguGenisligi;
    final sayfa = gorunurYukseklik - satirYuksekligi;
    return Container(
      width: kare,
      height: gorunurYukseklik,
      color: renkZemin,
      child: AnimatedBuilder(
        animation: kontrolcu,
        builder: (context, _) {
          final kayma = kontrolcu.hasClients ? kontrolcu.offset.clamp(0.0, _enBuyukKayma) : 0.0;
          final tutamakUstu = kare + (_enBuyukKayma == 0 ? 0 : _yol * kayma / _enBuyukKayma);
          return Stack(
            children: [
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (d) => _kaydir(d.localPosition.dy < tutamakUstu ? -sayfa : sayfa),
                ),
              ),
              Positioned(top: 0, child: _OkDugmesi(yukari: true, basildi: () => _kaydir(-satirYuksekligi))),
              Positioned(bottom: 0, child: _OkDugmesi(yukari: false, basildi: () => _kaydir(satirYuksekligi))),
              Positioned(
                top: tutamakUstu,
                child: GestureDetector(
                  onVerticalDragUpdate: (d) => _kaydir(d.delta.dy * _enBuyukKayma / _yol),
                  child: const Win31KabartmaKare(),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _OkDugmesi extends StatelessWidget {
  const _OkDugmesi({required this.yukari, required this.basildi});

  final bool yukari;
  final VoidCallback basildi;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => basildi(),
      child: Win31KabartmaKare(child: CustomPaint(painter: OkCizici(yukari))),
    );
  }
}

class Win31KabartmaKare extends StatelessWidget {
  const Win31KabartmaKare({super.key, this.child});

  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: kaydirmaCubuguGenisligi,
      height: kaydirmaCubuguGenisligi,
      decoration: BoxDecoration(color: renkZemin, border: Border.fromBorderSide(win31Cizgi(renkKaraKenar))),
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
            top: win31Cizgi(renkAcikKenar),
            left: win31Cizgi(renkAcikKenar),
            right: win31Cizgi(renkKoyuKenar),
            bottom: win31Cizgi(renkKoyuKenar),
          ),
        ),
        child: SizedBox.expand(child: child),
      ),
    );
  }
}

/// 7 piksel tabanlı, basamaklı (yumuşatmasız) ok.
class OkCizici extends CustomPainter {
  const OkCizici(this.yukari);

  final bool yukari;

  @override
  void paint(Canvas canvas, Size size) {
    final p = goruntuKatsayisi.toDouble();
    final kalem = Paint()
      ..color = renkKaraKenar
      ..isAntiAlias = false;
    final ortaX = (size.width / p).floor() ~/ 2;
    final ust = ((size.height / p).floor() - 4) ~/ 2;
    for (var i = 0; i < 4; i++) {
      final yari = yukari ? i : 3 - i;
      canvas.drawRect(Rect.fromLTWH((ortaX - yari) * p, (ust + i) * p, (2 * yari + 1) * p, p), kalem);
    }
  }

  @override
  bool shouldRepaint(covariant OkCizici eski) => eski.yukari != yukari;
}
