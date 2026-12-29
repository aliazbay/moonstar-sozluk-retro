/// DLG kaynaklarındaki "Rect3d" kontrolünün karşılığı: çökük 3B çerçeve ve
/// varsa üstünde başlığı. Ölçüler referans/ana-pencere.jpg (orijinal boyutta)
/// ve ingilizce-turkce.jpg üzerinden alındı.
library;

import 'package:flutter/widgets.dart';

import 'win31.dart';

/// Başlığın sol boşluğu ve çerçeve çizgisinin üstten uzaklığı, orijinal piksel.
const double _baslikSolu = 7;
const double _cizgiUstu = 18;

/// Çökük çerçevenin kendisi: sol ve üst iki piksel koyu, sağ ve alt bir piksel
/// beyaz.
class CokukCerceve extends StatelessWidget {
  const CokukCerceve({super.key});

  @override
  Widget build(BuildContext context) => const CustomPaint(painter: _CokukCerceveCizici(), size: Size.infinite);
}

class _CokukCerceveCizici extends CustomPainter {
  const _CokukCerceveCizici();

  @override
  void paint(Canvas canvas, Size size) {
    final p = goruntuKatsayisi.toDouble();
    final koyu = Paint()
      ..color = renkKoyuKenar
      ..isAntiAlias = false;
    final acik = Paint()
      ..color = renkAcikKenar
      ..isAntiAlias = false;
    canvas
      ..drawRect(Rect.fromLTWH(0, 0, size.width, 2 * p), koyu)
      ..drawRect(Rect.fromLTWH(0, 0, 2 * p, size.height), koyu)
      ..drawRect(Rect.fromLTWH(size.width - p, 0, p, size.height), acik)
      ..drawRect(Rect.fromLTWH(0, size.height - p, size.width, p), acik);
  }

  @override
  bool shouldRepaint(covariant _CokukCerceveCizici eski) => false;
}

class UcBoyutluCerceve extends StatelessWidget {
  const UcBoyutluCerceve({super.key, required this.baslik, required this.genislik, required this.yukseklik});

  final String baslik;
  final double genislik;
  final double yukseklik;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: genislik,
      height: yukseklik,
      child: Stack(
        children: [
          const Positioned(left: 0, right: 0, top: _cizgiUstu * goruntuKatsayisi, bottom: 0, child: CokukCerceve()),
          Positioned(
            left: _baslikSolu * goruntuKatsayisi,
            top: 0,
            child: Text(baslik, style: win31YaziStili, strutStyle: win31Satir, maxLines: 1, softWrap: false),
          ),
        ],
      ),
    );
  }
}
