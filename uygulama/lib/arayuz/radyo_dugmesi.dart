/// DLG kaynaklarındaki RadioBtn: 7200/7201 resmi, yazısı ve odaktayken yazının
/// çevresindeki noktalı çerçeve. Ölçüler referans/windows98/oyun-kelimeleri.png.
library;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'noktali_cerceve.dart';
import 'win31.dart';

const double _k = 1.0 * goruntuKatsayisi;

/// Kontrolün kutusu 24 piksel (12 DLU) yüksek.
class RadyoDugmesi extends StatelessWidget {
  const RadyoDugmesi({
    super.key,
    required this.yazi,
    required this.secili,
    required this.odak,
    required this.onSecildi,
    required this.onOkTusu,
  });

  final String yazi;
  final bool secili;
  final FocusNode odak;
  final VoidCallback onSecildi;

  /// Ok tuşu gruptaki komşu seçeneğe geçirir: -1 önceki, 1 sonraki.
  final ValueChanged<int> onOkTusu;

  KeyEventResult _tus(FocusNode _, KeyEvent olay) {
    if (olay is KeyUpEvent) return KeyEventResult.ignored;
    final tus = olay.logicalKey;
    if (tus == LogicalKeyboardKey.arrowUp || tus == LogicalKeyboardKey.arrowLeft) {
      onOkTusu(-1);
    } else if (tus == LogicalKeyboardKey.arrowDown || tus == LogicalKeyboardKey.arrowRight) {
      onOkTusu(1);
    } else if (tus == LogicalKeyboardKey.space) {
      onSecildi();
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      focusNode: odak,
      onKeyEvent: _tus,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          odak.requestFocus();
          onSecildi();
        },
        child: ListenableBuilder(
          listenable: odak,
          builder: (context, _) => Stack(
            children: [
              Positioned(
                left: 0,
                top: 4 * _k,
                child: Image.asset(
                  'assets/bitmap/${secili ? 7201 : 7200}.png',
                  scale: 1 / goruntuKatsayisi,
                  filterQuality: FilterQuality.none,
                  gaplessPlayback: true,
                ),
              ),
              Positioned(
                left: 18 * _k,
                top: 0,
                child: CustomPaint(
                  painter: odak.hasFocus ? const NoktaliCerceve() : null,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(2 * _k, 2 * _k, 2 * _k, 3 * _k),
                    child: Text(yazi, style: win31YaziStili, strutStyle: win31Satir, maxLines: 1, softWrap: false),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
