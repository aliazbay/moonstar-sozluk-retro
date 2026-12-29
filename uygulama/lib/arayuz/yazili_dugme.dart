/// Resmi olmayan, yalnız yazılı düğme. Orijinal programda yok; bu sürümün
/// eklediği düğme için. Kenarları orijinal düğme resimlerinin (1501 normal,
/// 3501 basılı) kenar pikselleriyle aynı.
library;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'noktali_cerceve.dart';
import 'win31.dart';

const double _k = 1.0 * goruntuKatsayisi;

class YaziliDugme extends StatefulWidget {
  const YaziliDugme({super.key, required this.yazi, required this.stil, required this.onBasildi});

  final String yazi;
  final TextStyle stil;
  final VoidCallback onBasildi;

  @override
  State<YaziliDugme> createState() => _YaziliDugmeState();
}

class _YaziliDugmeState extends State<YaziliDugme> {
  final _odak = FocusNode();
  bool _basiliMi = false;
  bool _odakliMi = false;

  @override
  void dispose() {
    _odak.dispose();
    super.dispose();
  }

  KeyEventResult _tus(FocusNode _, KeyEvent olay) {
    final tus = olay.logicalKey;
    if (olay is! KeyDownEvent || (tus != LogicalKeyboardKey.enter && tus != LogicalKeyboardKey.space)) {
      return KeyEventResult.ignored;
    }
    widget.onBasildi();
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      focusNode: _odak,
      onFocusChange: (odakli) => setState(() => _odakliMi = odakli),
      onKeyEvent: _tus,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) {
          _odak.requestFocus();
          setState(() => _basiliMi = true);
        },
        onTapCancel: () => setState(() => _basiliMi = false),
        onTapUp: (_) => setState(() => _basiliMi = false),
        onTap: widget.onBasildi,
        child: CustomPaint(
          painter: _KenarCizici(basili: _basiliMi),
          child: Center(
            child: CustomPaint(
              foregroundPainter: _odakliMi ? const NoktaliCerceve() : null,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2 * _k, vertical: _k),
                child: Text(widget.yazi, style: widget.stil, textAlign: TextAlign.center, softWrap: false),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _KenarCizici extends CustomPainter {
  const _KenarCizici({required this.basili});

  final bool basili;

  @override
  void paint(Canvas canvas, Size size) {
    final en = size.width / _k, boy = size.height / _k;
    void kutu(double x, double y, double w, double h, Color renk) => canvas.drawRect(
      Rect.fromLTWH(x * _k, y * _k, w * _k, h * _k),
      Paint()
        ..color = renk
        ..isAntiAlias = false,
    );

    kutu(0, 0, en, boy, renkKaraKenar);
    kutu(1, 1, en - 2, boy - 2, renkZemin);
    if (basili) {
      kutu(1, 1, en - 2, 1, renkKoyuKenar);
      kutu(1, 1, 1, boy - 2, renkKoyuKenar);
      return;
    }
    for (var i = 1.0; i <= 2; i++) {
      kutu(1, i, en - 2 - i, 1, renkAcikKenar);
      kutu(i, 1, 1, boy - 2 - i, renkAcikKenar);
      kutu(1 + i, boy - 1 - i, en - 2 - i, 1, renkKoyuKenar);
      kutu(en - 1 - i, 1 + i, 1, boy - 2 - i, renkKoyuKenar);
    }
  }

  @override
  bool shouldRepaint(_KenarCizici eski) => eski.basili != basili;
}
